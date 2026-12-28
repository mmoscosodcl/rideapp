import test from "node:test";
import assert from "node:assert/strict";
import {
  classifyAuditOperation,
  evaluateBudgetAlert,
  sanitizePublicLocation,
  shouldSyncPublicScore,
} from "../lib/logic.js";

test("sanitizePublicLocation enforces exact, cityOnly, and stripped tiers", () => {
  const raw = {
    lat: -33.44889,
    lng: -70.66927,
    addressText: "Santiago, Región Metropolitana, Chile",
    privacy: "exact",
  };

  const exact = sanitizePublicLocation(raw);
  assert.deepEqual(exact, {
    lat: -33.44889,
    lng: -70.66927,
    city: "Santiago, Región Metropolitana, Chile",
  });

  const cityOnly = sanitizePublicLocation({ ...raw, privacy: "cityOnly" });
  assert.deepEqual(cityOnly, {
    lat: -33.45,
    lng: -70.67,
    city: "Santiago",
  });

  const stripped = sanitizePublicLocation({ ...raw, privacy: "stripped" });
  assert.equal(stripped, null);
});

test("classifyAuditOperation distinguishes CREATE, UPDATE, and SOFT_DELETE", () => {
  assert.equal(classifyAuditOperation(null, null), null);
  assert.equal(classifyAuditOperation(null, { id: "1", isDeleted: false }), "CREATE");
  assert.equal(
    classifyAuditOperation({ isDeleted: false, version: 1 }, { isDeleted: false, version: 2 }),
    "UPDATE"
  );
  assert.equal(
    classifyAuditOperation({ isDeleted: false, version: 1 }, { isDeleted: true, version: 2 }),
    "SOFT_DELETE"
  );
});

test("evaluateBudgetAlert flags NONE, WARNING (>=85%), and EXCEEDED (>=100%)", () => {
  assert.equal(evaluateBudgetAlert(50, 100, 0.85), "NONE");
  assert.equal(evaluateBudgetAlert(90, 100, 0.85), "WARNING");
  assert.equal(evaluateBudgetAlert(110, 100, 0.85), "EXCEEDED");
});

test("shouldSyncPublicScore only publishes non-deleted public scores", () => {
  assert.equal(shouldSyncPublicScore({ visibility: "public", isDeleted: false }), true);
  assert.equal(shouldSyncPublicScore({ visibility: "public", isDeleted: true }), false);
  assert.equal(shouldSyncPublicScore({ visibility: "group", isDeleted: false }), false);
  assert.equal(shouldSyncPublicScore(null), false);
});
