# rideapp

Cross-platform Flutter application built with **Clean Architecture**, **BLoC**, **GoRouter**, **i18n (`en` / `es`)**, **Hive Offline Sync Queue**, and **Firebase** (`rideapp-mmoscoso`).

## Firebase Backend

| Setting | Value |
| --- | --- |
| **Firebase Project** | `rideapp` (`rideapp-mmoscoso`) |
| **Authentication Providers** | Email/Password, Google Sign-In, Anonymous |
| **Database** | Cloud Firestore — `(default)` Standard edition (`us-central1`, offline persistence enabled) |
| **Security Rules & Indexes** | [`firestore.rules`](firestore.rules) & [`firestore.indexes.json`](firestore.indexes.json) (multi-tenant workspace RBAC, server-verified single-use invites, PII separation `users/{uid}` vs `public_profiles/{uid}`, validated `notes`/`budgets`/`expenses`/`settlements`/`scores`/`categories`/`notifications`, custom score categories + 3 scoring modes, optimistic locking `version`, zero hard deletes on operational collections, `notes` reminder `COLLECTION_GROUP` index, default-deny) |
| **Cloud Functions (2nd Gen)** | [`functions/`](functions/) — TypeScript Node 20 suite (7 Blueprint Section 7 triggers in `us-central1`, Spark-safe locally compiled & tested; deployable in 1 command if upgraded to Blaze) |

## Demo Account (Public Sandbox)

You can sign in directly with the shared non-personal sandbox account to explore the pre-populated **`Andes Roadtrip`** workspace (notes, budgets, multi-currency split expenses, settlements, Score Everything reviews, Attention Center alerts, and Audit Trail):

| Field | Value |
| --- | --- |
| **Email** | `rider.demo@rideapp.test` |
| **Password** | `RideApp2026` |

> **Security Notice:** This is a dedicated, disposable sandbox account containing zero personal data — never publish personal or admin credentials in a public repository.

## Architecture (Clean Architecture + Feature-First)

```text
lib/
├── core/
│   ├── constants/         # Shared constants (supported locales, currencies, Hive boxes)
│   ├── errors/            # Domain failure classes
│   ├── l10n/              # Typed ARB localization (app_en.arb, app_es.arb)
│   ├── presentation/      # 5-tab Material 3 AppShell
│   ├── router/            # GoRouter declarative routes & AuthBloc redirect guards
│   ├── services/          # Sprint 3: Hive PendingJob FIFO SyncQueueService & SyncQueueBloc
│   └── theme/             # Material 3 light/dark themes
├── features/
│   ├── auth/              # Sprint 1: AuthBloc, LocaleCubit, AuthScreen, ProfileScreen
│   ├── workspaces/        # Sprint 2: WorkspacesBloc, RBAC, QR Invites, Active Presence, SocialCubit
│   ├── notes/             # Sprint 3: NotesBloc, Reorderable Checklists, Bilingual Voice-to-Text, Portability
│   ├── budgets/           # Sprint 4: BudgetsBloc, Multi-Currency Splits, Debt Simplifier, Settlements
│   ├── media_gps/         # Sprint 5: MediaGpsBloc, Geohash, 3-Tier Privacy Redaction, Local Dual Media
│   ├── scores/            # Sprint 6 & 8: Score Everything (Built-in + Custom Categories, Weighted Rubric, 5-Point Likert, Like/Dislike, Branded PNG/Markdown Sharing, /s/:id)
│   └── attention_center/  # Sprint 7: NotificationsBloc, Deep-Link Resolver, Workspace Audit Trail Viewer
├── firebase_options.dart
└── main.dart
functions/                 # Sprint 7: 2nd Gen TypeScript Cloud Functions (us-central1, Spark-safe)
```

## Running Locally & Testing

Generate your local Firebase platform configs (`lib/firebase_options.dart`, `android/app/google-services.json`, and iOS/macOS plists — intentionally gitignored):

```bash
flutterfire configure --project=rideapp-mmoscoso --platforms=android,ios,web,windows,macos
```

Then install dependencies, generate localizations, test, and run:

```bash
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
flutter run
```

Deploy Firestore rules/indexes, Auth config, or (on Blaze) Cloud Functions via Firebase CLI:

```bash
npx -y firebase-tools@latest deploy --only firestore:rules,firestore:indexes
npx -y firebase-tools@latest deploy --only auth
# Optional (requires Blaze plan): deploy the 7 pre-built 2nd Gen Cloud Functions
npx -y firebase-tools@latest deploy --only functions
```

Run Cloud Functions TypeScript build & unit tests locally (100% Spark-free):

```bash
cd functions && npm install && npm test
```

## Sprint Progress & Happy-Path Screenshots

### Sprint 8 — "Score Everything": Custom User Categories, 5-Point Likert & Like / Dislike
- **Universal Categories (Built-in + User-Created):**
  - Built-in categories (`Place`, `Food`, `Drink`, `Product`, `Book`, `Other`) merged dynamically with **custom user-created workspace categories** persisted in `workspaces/{wsId}/categories/{categoryId}` (`type: 'score'`, custom icon, accent color, and preferred `defaultScoringMode`).
  - Category filter bar (`All` + built-in + custom categories) added to `ScoresListScreen` across Workspace and Public feeds, with 100% backward compatibility for legacy Sprint 6 `Place` documents.
- **3 Flexible Rating Styles (`ScoringMode`):**
  - **Multi-Point Weighted Rubric (`rubric`):** Default for `Place` (`1.0–10.0` weighted criteria + `+ Add Criterion` + optional GPS photo).
  - **5-Point Likert Scale (`likert`):** Default for `Food`, `Drink`, `Product`, `Book`, and `Other` (`1 Poor` → `5 Excellent`, normalized onto `2.0–10.0` with `★★★★★` star display).
  - **Like / Dislike (`binary`):** Fast `👍 Liked` / `👎 Disliked` verdict selectable on any built-in or custom category.
  - Adaptive `BrandedScoreCardWidget`, `PublicScoreShareScreen`, `ScoreMarkdownExporter`, `syncPublicScore` Cloud Function, and custom-category-safe `firestore.rules` (deployed live).
- **Verification:** `flutter analyze` (0 issues), `flutter test` (**86/86 passed**), `cd functions && npm test` (**tsc 0 errors, 4/4 passed**), `firebase deploy --only firestore:rules` released live, and every alternative verified live on `Pixel_10`.

| 1. Place + Weighted Rubric | 2. Built-in (`Drink`) + 5-Point Likert | 3. Create Custom Category (`Podcast`) | 4. Custom Category + Like / Dislike |
| :---: | :---: | :---: | :---: |
| <img src="docs/sprint-08/01_happy_path_place_rubric.png" alt="Place Weighted Rubric" width="200" /> | <img src="docs/sprint-08/02_happy_path_likert.png" alt="Drink 5-Point Likert" width="200" /> | <img src="docs/sprint-08/03_happy_path_custom_category.png" alt="Create Custom Category" width="200" /> | <img src="docs/sprint-08/04_happy_path_like_dislike.png" alt="Custom Category Like Dislike" width="200" /> |

| 5. Unified 3-Mode Feed & Category Filters | 6. Branded Card — 5-Point Likert (`Drink`) | 7. Branded Card — Like / Dislike (`Podcast`) |
| :---: | :---: | :---: |
| <img src="docs/sprint-08/05_scores_feed_all_modes.png" alt="Unified 3-Mode Feed" width="220" /> | <img src="docs/sprint-08/06_branded_card_likert.png" alt="Branded Likert Card" width="220" /> | <img src="docs/sprint-08/07_branded_card_like_dislike.png" alt="Branded Like Dislike Card" width="220" /> |

---

### Sprint 7 (Final Sprint) — Attention Center, Workspace Audit Trail & Cloud Functions 2nd Gen (Spark-Safe)
- **Flutter Attention Center & Deep-Link Router (`lib/features/attention_center/`):**
  - `NotificationsBloc` + `FirebaseAttentionCenterRepository` (`users/{uid}/notifications/{notificationId}` live stream, single/bulk mark-as-read, live unread `Badge` on the Workspaces AppBar bell icon, and Spark-safe **Sync Workspace Alerts** projecting real workspace budget threshold alerts, recorded settlements, note reminders, and social follower updates into Firestore).
  - `NotificationRouteResolver` mapping every notification type (`NOTE_REMINDER`, `BUDGET_ALERT`, `SETTLEMENT_RECORDED`, `WORKSPACE_INVITE`, `NEW_FOLLOWER`) to its exact GoRouter destination (`/workspaces/:wsId/notes/:noteId`, `/budgets`, `/workspaces/:wsId/join`, `/community`).
  - `AuditTrailScreen` (`/workspaces/:wsId/audit`, Owner/Admin Settings entry) reading server-written `audit_logs` and seamlessly synthesizing embedded audit metadata across `notes`, `budgets`, `expenses`, `settlements`, and `scores` (including `SOFT_DELETE` tombstones and version numbers) while on Spark.
- **2nd Gen TypeScript Cloud Functions Suite (`functions/`):**
  - All 7 Blueprint Section 7 functions implemented and tested locally in `us-central1`: `syncPublicScore`, `auditWorkspaceChanges`, `onFollowingWrite`, `dispatchNoteReminders` (`every 1 minutes`), `onWorkspaceInviteCreated`, `onSettlementCreated`, and `onNewFollowerNotification`, backed by pure unit-tested helpers in `functions/src/logic.ts`.
- **Android & Firestore Infrastructure:**
  - Added `rideapp_attention_channel` default FCM notification channel metadata to `AndroidManifest.xml`, deployed the `notes` `COLLECTION_GROUP` composite reminder index (`firestore.indexes.json`), and deployed hardened `users/{uid}/notifications` rules (`firestore.rules`) live to `rideapp-mmoscoso`.
- **Verification:** `flutter analyze` (0 issues), `flutter test` (**78/78 passed**), `cd functions && npm test` (**tsc 0 errors, 4/4 passed**), `firebase deploy --only firestore:rules,firestore:indexes` released live, `Pixel_10` end-to-end happy path verified.

| 1. Attention Center Inbox (`5 unread`, Live Sync) | 2. 1-Tap Deep Link (`Budget Exceeded → /budgets`) | 3. Workspace Audit Trail (`CREATE` & `SOFT_DELETE`) |
| :---: | :---: | :---: |
| <img src="docs/sprint-07/01_attention_center_inbox.png" alt="Attention Center Inbox" width="220" /> | <img src="docs/sprint-07/02_notification_deep_link.png" alt="Notification Deep Link to Budgets" width="220" /> | <img src="docs/sprint-07/03_audit_trail_log.png" alt="Workspace Audit Trail" width="220" /> |

---

### Sprint 6 — Scores, Custom Weighted Rubrics & Branded Hybrid Sharing
- Pure domain scoring & export engines (`lib/features/scores/domain/`):
  - `WeightedScoreCalculator`: computes `1.0–10.0` weighted overall scores across custom per-category weights (`0.5x–3.0x`) with clamping and 0.1-precision rounding.
  - `ScoreMarkdownExporter`: generates clean messaging-ready Markdown respecting 3-tier GPS privacy redaction and visibility scope (`private`, `group`, `public`).
- Firestore Data Layer, BLoC & Hybrid Sharing UI (`lib/features/scores/`):
  - `FirebaseScoresRepository` (`workspaces/{wsId}/scores/{scoreId}` + `public_scores/{scoreId}` read stream) and `ScoresBloc`.
  - `CreateScoreScreen` (integrating Sprint 5's `MediaCapturePreviewSheet` for GPS-watermarked photos, custom weighted sliders, and visibility controls), `ScoresListScreen` (Workspace vs. Public Feed tabs), `BrandedScoreCardWidget` + `BrandedScoreShareSheet` (rasterized PNG sharing via `share_plus` + Markdown copy), and `PublicScoreShareScreen` mapped to `/s/:scoreId` (accessible without login).
- **Verification:** `flutter analyze` (0 issues), `flutter test` (**73/73 passed**), optimized Blueprint Section 3 `isValidScore` + 7-key `isValidScoreLocation` rules deployed live (staying well within Firestore's 1,000-expression limit), `Pixel_10` Android emulator happy path verified end-to-end.

| 1. Create Score (`9.4/10`, GPS Photo, `Public`) | 2. Scores Feed (Live Firestore Sync) | 3. Branded Share Card (`PNG` / `Markdown`) | 4. Public Landing Page (`/s/:scoreId`) |
| :---: | :---: | :---: | :---: |
| <img src="docs/sprint-06/01_create_score.png" alt="Create Weighted Score" width="200" /> | <img src="docs/sprint-06/02_scores_feed.png" alt="Scores Feed" width="200" /> | <img src="docs/sprint-06/03_branded_share_card.png" alt="Branded Score Share Card" width="200" /> | <img src="docs/sprint-06/04_public_score_landing.png" alt="Public Score Landing Page" width="200" /> |

---

### Sprint 5 — Camera, GPS, 3-Tier Privacy Redaction & Dual Media Pipeline (`media_gps`)
- Pure domain spatial engines (`lib/features/media_gps/domain/`):
  - `GeohashEncoder`: Base32 Geohash encoder/decoder (`precision: 7` exact / `precision: 4` city-only).
  - `GpsPrivacyRedactor`: 3-tier redaction (`exact`, `cityOnly` rounding to 2 decimals ~1.1 km + dropping altitude/accuracy + stripping street address, `stripped` removing all geographic fields).
- Dual Media Pipeline (`lib/features/media_gps/data/` & `presentation/`):
  - `DeviceLocationRepository` (`geolocator` + `geocoding` with `REVERSE_GEOCODE` Hive sync queue fallback), `DeviceCameraRepository` (`image_picker` + sample photo loader), and pluggable `MediaStorageRepository` bound to Spark-free `LocalMediaStorageRepository` (`<appDocs>/rideapp_media/{id}_clean.jpg`, `{id}_watermarked.png`, `manifest.json`).
  - `MediaGpsBloc`, `WatermarkedPhotoFrame` (`RepaintBoundary` PNG rasterizer stamping GPS coords, address, UTC timestamp, privacy badge & `rideapp` brand), and reusable `MediaCapturePreviewSheet` (`/media-gps`).
- **Verification:** `flutter analyze` (0 issues), `flutter test` (**62/62 passed**), mocked Santiago GPS fix (`adb emu geo fix -70.66927 -33.44889 570`) + local clean/watermarked dual files verified on `Pixel_10`.

| 1. Exact Location (`-33.44889, -70.66927`, `#66j9xyu`, Street) | 2. City Only (`-33.45, -70.67`, `#66j9`, Street Redacted) | 3. No Location Data (All Spatial Fields Redacted) |
| :---: | :---: | :---: |
| <img src="docs/sprint-05/01_media_capture_gps_exact.png" alt="Exact GPS Watermark" width="220" /> | <img src="docs/sprint-05/02_privacy_city_only.png" alt="City Only Privacy Redaction" width="220" /> | <img src="docs/sprint-05/03_privacy_stripped.png" alt="Stripped Location Privacy" width="220" /> |

---

### Sprint 4 — Monthly Budgets, Multi-Currency Split Expenses, Debt Simplification & Settlements
- Pure domain financial engines (`lib/features/budgets/domain/services/`):
  - `SplitCalculator`: cent-safe deterministic rounding & validation across `EQUAL`, `EXACT`, `PERCENTAGE`, and `SHARES` split modes.
  - `CurrencyConverter`: multi-currency conversion (`USD`, `CLP`, `EUR`, `ARS`, `MXN`, `BRL`) with offline fallback rates + `RESOLVE_FX` Hive sync queue integration.
  - `DebtSimplifier`: net balance ledger + bipartite greedy debt simplification (`compute()` isolate-ready) reducing multi-member debt cycles to minimum transfers.
- Workspace-scoped Firestore repositories & `BudgetsBloc` (`workspaces/{wsId}/budgets`, `expenses`, `settlements`, `categories`) with `BudgetsLedgerScreen` (Budgets, Expenses, Balances tabs), `AddExpenseScreen`, `SetBudgetDialog`, and append-only `SettleUpDialog`.
- Deep-link intent filter (`rideapp://app`) added to `AndroidManifest.xml` (verified end-to-end by accepting a real QR invite for `camila.trails` into `Andes Roadtrip`).
- **Verification:** `flutter analyze` (0 issues), `flutter test` (**52/52 passed**), hardened Sprint 4 `isValidBudget`/`isValidExpense`/`isValidSettlement` rules deployed live, `Pixel_10` Android emulator happy path verified.

| 1. Monthly Budgets & Threshold Alerts (`≥85%` & `≥100%`) | 2. Multi-Currency `PERCENTAGE` Split (`CLP → USD`) | 3. Simplified Debts ("Who Owes Whom") | 4. Recorded Settlement & Zeroed Balances |
| :---: | :---: | :---: | :---: |
| <img src="docs/sprint-04/01_budgets_overview.png" alt="Monthly Budgets & Threshold Alerts" width="200" /> | <img src="docs/sprint-04/02_add_expense_split.png" alt="Multi-Currency Percentage Split Expense" width="200" /> | <img src="docs/sprint-04/03_simplified_debts.png" alt="Simplified Debts" width="200" /> | <img src="docs/sprint-04/04_settlement_recorded.png" alt="Recorded Settlement" width="200" /> |

---

### Sprint 3 — Notes, Reorderable Checklists, Voice-to-Text (`en`/`es`) & Hive Offline Sync Queue
- Persistent Hive FIFO offline sync queue (`PendingJob` + `SyncQueueService` + `SyncQueueBloc`) listening to `connectivity_plus` for automatic online draining with retry eviction.
- Workspace-scoped Notes (`workspaces/{wsId}/notes/{noteId}`): Markdown text notes & reorderable checklists, pinning, 7-color tinting, tags, search, archive toggle, temporal reminders (`reminderAt`), audit-safe soft delete, and atomic cross-workspace note migration (`Move to Workspace`).
- On-device bilingual (`en_US` / `es_ES`) Voice-to-Text via `speech_to_text` (`DeviceVoiceInputService`) with immediate transient buffer purging and zero retained audio files.
- **Verification:** `flutter analyze` (0 issues), `flutter test` (**36/36 passed**), hardened Sprint 3 `isValidNote` rules deployed live, `Pixel_10` Android emulator happy path verified.

| 1. Checklist Editor (`Pin`, `Mic`, `#gear`) | 2. Notes List (`Pinned`, `Synced`, Live Toggle) | 3. Live Tag Filter (`#gear`) | 4. Cross-Workspace Portability |
| :---: | :---: | :---: | :---: |
| <img src="docs/sprint-03/01_notes_editor_checklist.png" alt="Checklist Note Editor" width="200" /> | <img src="docs/sprint-03/02_notes_list_pinned.png" alt="Notes List Pinned" width="200" /> | <img src="docs/sprint-03/03_notes_tag_filter.png" alt="Notes Tag Filter" width="200" /> | <img src="docs/sprint-03/04_note_move_workspace.png" alt="Move Note to Workspace" width="200" /> |

---

### Sprint 2 — Workspaces, RBAC, QR Invites, Active Presence & Social Graph
- Multi-tenant Workspaces (`personal`, `family`, `group`) with automatic default `Personal` workspace bootstrap, atomic `WriteBatch` creation (workspace + owner member + default categories), and audit-safe soft-delete (`isDeleted: true`, `version + 1`).
- Role-Based Access Control (`owner`, `admin`, `editor`, `viewer`), live active editor presence (`activeEditors` map heartbeat), dynamic invite QR codes (`qr_flutter`) + `/workspaces/:wsId/join` deep-link route, and asymmetrical Social Graph (`public_profiles`, `following`/`followers`).
- **Verification:** `flutter analyze` (0 issues), `flutter test` (26/26 passed), live Android emulator (`Pixel_10`) happy path verified.

| 1. Workspaces & Presence | 2. Create Workspace | 3. Members & RBAC |
| :---: | :---: | :---: |
| <img src="docs/sprint-02/01_workspace_selector.png" alt="Workspaces Selector" width="220" /> | <img src="docs/sprint-02/02_workspace_create_dialog.png" alt="Create Workspace Dialog" width="220" /> | <img src="docs/sprint-02/03_workspace_members_rbac.png" alt="Workspace Members RBAC" width="220" /> |

| 4. Dynamic Invite QR Code | 5. Social Graph (Live Follow) |
| :---: | :---: |
| <img src="docs/sprint-02/04_invite_qr_code.png" alt="Invite QR Code" width="220" /> | <img src="docs/sprint-02/05_social_following.png" alt="Social Community Following" width="220" /> |

---

### Sprint 1 — Core Foundation, BLoC, GoRouter, Auth & Localization (`en`/`es`)
- Clean Architecture refactor replacing legacy prototype screens with the 5-tab Blueprint shell (`Workspaces`, `Notes`, `Budgets`, `Scores`, `Profile`).
- `AuthBloc` + `FirebaseAuthRepository` + `LocaleCubit` (Hive + Firestore `users/{uid}.preferences` sync).
- **Verification:** `flutter analyze` (0 issues), `flutter test` (12/12 passed), live Android emulator (`Pixel_10`) happy path verified.

| 1. Auth Screen (`EN`) | 2. Blueprint Shell (`/workspaces`) | 3. Profile (`EN` + Firestore Sync) | 4. Preferences (`ES` Saved to Firestore) |
| :---: | :---: | :---: | :---: |
| <img src="docs/sprint-01/01_auth_en.png" alt="Auth Screen EN" width="200" /> | <img src="docs/sprint-01/02_signed_in_shell.png" alt="Workspaces Shell" width="200" /> | <img src="docs/sprint-01/03_profile_preferences_en.png" alt="Profile EN" width="200" /> | <img src="docs/sprint-01/04_profile_preferences_es.png" alt="Preferences ES" width="200" /> |

### Initial Firebase Bootstrap Verification (`docs/`)

| Auth Screen | Create Account | Signed-In Home | Firestore Profile | Sign In |
| :---: | :---: | :---: | :---: | :---: |
| <img src="docs/01_auth_sign_in.png" alt="Auth Screen" width="165" /> | <img src="docs/02_auth_register.png" alt="Create Account" width="165" /> | <img src="docs/03_home_signed_in.png" alt="Home Screen" width="165" /> | <img src="docs/04_profile_firestore.png" alt="Firestore Profile" width="165" /> | <img src="docs/05_auth_sign_in_happy_path.png" alt="Sign In Happy Path" width="165" /> |

## App Structure Mindmap

```mermaid
mindmap
  root((rideapp))
    A[Profile]
      A1[Personal information]
      A2[App's settings]
    B[Home]
      B1[KPI]
      B2[Relevant activities]
      B3[News]
      B4[Friends]
    C[Route]
      B1[My Routes]
      B2[Shared]
      B3[Public Routes]
```

## Diagrama de Entidad Relación

```mermaid
erDiagram
    DRIVER ||--o{ ROUTE : places
    DRIVER {
        string name
        string driverNumber
        string email
    }
    ROUTE ||--|{ ITEM : contains
    ROUTE {
        int routeNumber
        string name
    }
    ITEM {
        string code
        int quantity
        int score
    }
    TYPE ||--|{ ROUTE : define
    TYPE {
        int typeNumber
        type name
    }
```
