export type GpsPrivacyTier = "exact" | "cityOnly" | "stripped";
export type AuditOperationType = "CREATE" | "UPDATE" | "SOFT_DELETE";
export type BudgetAlertTier = "NONE" | "WARNING" | "EXCEEDED";

export interface RawScoreLocation {
  lat?: number | null;
  lng?: number | null;
  accuracy?: number | null;
  altitude?: number | null;
  geohash?: string | null;
  addressText?: string | null;
  privacy?: GpsPrivacyTier | string | null;
}

export interface SanitizedPublicLocation {
  lat: number | null;
  lng: number | null;
  city: string | null;
}

/**
 * Enforces Blueprint Section 2.E & Section 7 privacy sanitization before
 * projecting a workspace score into root `public_scores/{scoreId}`.
 */
export function sanitizePublicLocation(
  location?: RawScoreLocation | null
): SanitizedPublicLocation | null {
  if (!location) return null;
  const privacy = (location.privacy || "stripped") as string;

  if (privacy === "exact") {
    return {
      lat: typeof location.lat === "number" ? location.lat : null,
      lng: typeof location.lng === "number" ? location.lng : null,
      city: location.addressText || null,
    };
  }

  if (privacy === "cityOnly") {
    const roundedLat =
      typeof location.lat === "number" ? Number(location.lat.toFixed(2)) : null;
    const roundedLng =
      typeof location.lng === "number" ? Number(location.lng.toFixed(2)) : null;
    const cityOnly = location.addressText
      ? location.addressText.split(",").map((s) => s.trim()).filter(Boolean)[0] || null
      : null;
    return {
      lat: roundedLat,
      lng: roundedLng,
      city: cityOnly,
    };
  }

  return null;
}

/**
 * Classifies a Firestore document write into Blueprint's immutable audit operations.
 */
export function classifyAuditOperation(
  before: Record<string, unknown> | null,
  after: Record<string, unknown> | null
): AuditOperationType | null {
  if (!before && !after) return null;
  if (!before && after) return "CREATE";
  if (before && after && after.isDeleted === true && before.isDeleted !== true) {
    return "SOFT_DELETE";
  }
  return "UPDATE";
}

/**
 * Evaluates monthly spend against a budget's cap and alert threshold (e.g. 0.85).
 */
export function evaluateBudgetAlert(
  spentAmount: number,
  monthlyCap: number,
  alertThresholdPercentage = 0.85
): BudgetAlertTier {
  if (monthlyCap <= 0 || spentAmount <= 0) return "NONE";
  const ratio = spentAmount / monthlyCap;
  if (ratio >= 1.0) return "EXCEEDED";
  if (ratio >= alertThresholdPercentage) return "WARNING";
  return "NONE";
}

export function shouldSyncPublicScore(
  after: Record<string, unknown> | null
): boolean {
  if (!after) return false;
  return after.isDeleted !== true && after.visibility === "public";
}
