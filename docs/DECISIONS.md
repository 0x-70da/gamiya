# Decisions log

Short, ADR-style notes for non-obvious choices. Newest entries at the top.

## MVP 6 session — Email confirmation deep-link UX (pre-slice fix)

- **Decision:** sign-up passes `emailRedirectTo: com.gamiya.app://auth/confirm`;
  the dev project's Auth `uri_allow_list` now includes that URL (Management
  API `PATCH /config/auth`, verified by re-reading config); the app handles
  the link via `app_links` + `auth.getSessionFromUrl`, falling back to the
  login screen with an "expired link" notice. Registration shows a
  check-your-email panel whenever sign-up succeeds without a session.
- **Why:** the dev project has `mailer_autoconfirm = false` and an empty
  allowlist with `site_url = http://localhost:3000`, so confirmation links
  landed on a browser error page and the app gave no feedback after
  registering. Accounts created before this change hold older links pointing
  at localhost; they need a fresh confirmation email (re-register).
- **Scope note:** this auth fix was explicitly requested alongside MVP 6 and
  is shipped as the first slice of the MVP 6 branch; everything after it is
  MVP 6 scope only.

## MVP 6 — Transparency & sharing plan

- **Slices:** contract (below + BACKEND.md) → migration (three invoker RPCs)
  + pgTAP → hosted Vitest (pagination stability, ledger totals, permissions)
  → mobile transparency feature (feed with keyset pagination, statement,
  share text/PDF, organizer CSV/PDF export) + widget/unit tests → release.
- **Decisions:** feed/statement/export are `security invoker` RPCs (RLS +
  explicit membership/organizer checks) rather than security-definer views;
  keyset cursor is the `(created_at, id)` pair. PDF export embeds the Tajawal
  font with English labels (the `pdf` package cannot shape joining Arabic
  letters, so Arabic names may appear disconnected there); the shared text
  summary and CSV are fully localized. Skills: supabase + Postgres
  best-practices for the RPCs, Flutter/Dart skills for the feed screens and
  export builders.
- **Review fixes:** single deep-link exchanger (SDK detection disabled,
  PKCE-code-only links, manual handler dedupes), CSV formula-injection
  guard, feed page-error retention with generation guard, cursor
  both-or-neither validation, ledger ordering tie-breaker.

## MVP 7 — Production hardening decisions

- **Production project:** `Gamiya` (`bgiyzcwxoyphyjiwxeul`, eu-central-1)
  created via MCP on the user's organization; all migrations applied from
  files via CLI `db push --linked`; `send-push` and `delete-account`
  deployed; Vault holds dispatch URL/secret; Firebase service-account JSON
  set as the Edge secret on both projects. Dev remains the test project.
- **Crash reporting:** Sentry project `gamiya` in org `fci-i6` (EU region),
  created via the Sentry MCP. The app wires `sentry_flutter` only when the
  `SENTRY_DSN` dart-define is non-empty (traces sampled at 0.2, no PII); a
  Sentry init failure falls back to launching without reporting. Release
  builds read the DSN from the `SENTRY_DSN` repo variable.
- **Updates:** release workflow uploads the APK + `version.json` to the
  public `app-releases` Storage bucket (when the
  `SUPABASE_SERVICE_ROLE_KEY` repo secret is set); the app checks the
  manifest on launch and offers a one-tap download. Play builds can switch
  to Play in-app updates later.
- **Backups:** weekly `pg_dump` GitHub workflow to an AES-256 encrypted
  private artifact (35-day retention) using `PRODUCTION_SUPABASE_DB_URL`
  and `BACKUP_ENCRYPTION_PASSPHRASE`; PITR is paid-only. Restore targets a
  fresh project only (see BACKEND.md).
- **Failure handling:** notification delivery retries with backoff
  (15m/1h/6h/24h, max 5 attempts) via hourly redispatch. After the budget
  is exhausted the row stays `failed` — push is best-effort, but the row
  remains in the in-app center. Missing FCM configuration retries hourly
  without consuming attempts. Leaked-password protection is Pro-only
  (accepted advisor finding on free plans).
- **Rename:** user-visible name is now جمعيتي / “My Gamiya”; the Android
  package id (`com.gamiya.app`) is unchanged so updates install in place.
- **Review fixes (post-review hardening):** last-known cache keys are
  namespaced per user and cleared on sign-out (no cross-account leak);
  the update dialog only trusts manifest-host HTTPS URLs under the public
  releases path, shows once per build after sign-in, and snoozes on
  decline; invite codes survive the login redirect and links are deduped;
  password reset gained its completion screen (`/reset-password` on the
  recovery session); `delete-account` is POST-only, checks every cleanup
  write, revokes sessions after banning, and blocks organizers of draft
  gamiyas too (no orphans); `redispatch_notifications` also drains
  pre-retry-column `failed` rows (follow-up migration
  `20261215193857_mvp7_redispatch_stranded`, applied to dev + prod);
  generated TS types regenerated from dev.

## MVP 5 — Notifications & reminders plan

- **Skills/tools:** `find-skills` located Flutter FCM candidates; installed
  `flutter-firebase-messaging` (@ariaramin, low installs — treated as guidance
  only, cross-checked against the installed `firebase_messaging` API) for its
  coordinator/parser/router split, contextual permission rule, top-level
  `@pragma('vm:entry-point')` background handler, and "FCM is a delivery hint,
  not state" principle. Supabase + Postgres best-practices skills for tables,
  RLS, triggers and cron; Dart/Flutter MCP for analysis/tests.
- **Slices:** contract (this entry + BACKEND.md) → migration (tables, RPCs,
  triggers, `enqueue_due_reminders`, pg_cron) + pgTAP → `send-push` Edge
  Function + Deno tests + dry-run deploy/Vitest → mobile coordinator,
  notification center and preferences → release workflow Firebase config →
  gates/PR/CI/merge/tag.
- **Ambiguities resolved:** notification rows are the durable record and FCM
  only a copy; delivery uses a guarded `pg_net` dispatch trigger (no-op
  unless `app.supabase_url`/`app.service_role_key` settings exist) with the
  Dashboard Database Webhook as the documented alternative — exactly one
  mechanism. Mute toggle stores `muted_until = now + 30 days`. The release
  `google-services.json` step is soft-fail (warning, push disabled) when the
  secret is unset so builds never break on a missing manual step. The prompt's
  `docs/releases/mvp-3.md` reference is the known copy-forward typo; this
  MVP's notes are `mvp-5.md`.
- **Manual steps (never faked):** create the Firebase project + Android app
  `com.gamiya.app`; set GitHub secret `GOOGLE_SERVICES_JSON_BASE64`; set Edge
  Function secret `FIREBASE_SERVICE_ACCOUNT_JSON` on the dev project.

## MVP 5 — Pinned firebase_messaging 16.x token APIs

- **Decision:** `firebase_messaging` is pinned to `^16.5.0` (with
  `firebase_core` `^4.13.0`) instead of the newest 17.x.
- **Why:** firebase_messaging 17 deprecates `getToken()`/`onTokenRefresh` in
  favor of `register()`/`onRegistered`, which emit a Firebase Installation ID
  (FID) for direct-send — not the registration token our `send-push` Edge
  Function targets via FCM HTTP v1 `message.token`. The 16.x token APIs are
  current there and match the installed-skill guidance. Revisit when the
  delivery path migrates to FID direct-send.
- **Graceful degradation:** the Google Services Gradle plugin is applied only
  when `android/app/google-services.json` exists (written from the
  `GOOGLE_SERVICES_JSON_BASE64` secret in CI/release when set), and Firebase
  init failure leaves push disabled with the in-app center still working.

## MVP 4 — Rejected claims preserve an audit trail

- **Decision:** rejecting a claimed contribution returns its status to `pending`
  and records `rejected_at` plus the reason. A subsequent member claim clears
  those rejection fields. Confirmation remains terminal and immutable.
- **Why:** the planned state machine explicitly returns rejected claims to
  pending, while retaining the reason makes the correction understandable to
  the member and preserves the audit context.
- **Skills and tools:** use the Supabase and Supabase Postgres best-practices
  skills for the hosted migration, RLS, RPCs, locking and database tests; Flutter
  architecture, widget-test and integration-test skills plus Dart unit-test and
  analyzer skills for app work. Verify the `ezform` dev project through Supabase
  MCP, apply only committed migration files, run transactional pgTAP through MCP,
  inspect advisors and regenerate hosted database types. Context7 is used for
  current Supabase Realtime and Flutter SDK APIs.
- **Ambiguity resolved:** MVP 4 release notes will be named `mvp-4.md` to match
  the release workflow and the MVP being shipped; the prompt's reference to
  `mvp-3.md` is a copy-forward typo.

## MVP 4 — Contribution actions are locked to active rounds; advisors checked

- **Decision:** `claim_contribution`, `confirm_contribution`, and
  `reject_contribution` accept changes only while the target round is `active`
  (`CONTRIBUTION_ROUND_NOT_ACTIVE` otherwise). Confirming an already-confirmed
  contribution stays a no-op for idempotency, and confirmation remains the only
  path that completes a round, activates the next one, or completes the gamiya.
- **Why:** without the guard a member could claim a future round early and an
  organizer could confirm it, advancing the schedule out of order.
- **Verification:** migrations `20261211100000_mvp4_contributions` and
  `20261211120000_mvp4_contribution_confirmer_index` applied to the verified dev
  project (`ezform`, `ngecpgbmaxpvousrlxjm`); transactional pgTAP
  `004_mvp4_contributions.test.sql` passes 14 assertions and the hosted Vitest
  flow in `tests/mvp4.test.ts` passes. Security advisors show only the
  pre-existing intentional findings (public `ping`, authenticated-only
  SECURITY DEFINER RPCs, leaked-password protection disabled by project
  setting); performance advisors flagged the new `confirmed_by` foreign key,
  which the follow-up index migration fixes (the new indexes report as
  initially "unused", which is expected).

## MVP 4 — Mobile providers use Riverpod generators; widget tests disable retry

- **Decision:** contribution providers are generator-style (`@riverpod`) like
  the gamiya providers, and the round-detail widget tests construct their
  `ProviderScope` with `retry: (_, _) => null`.
- **Why:** `StreamProviderFamily` is not exported by `flutter_riverpod`'s main
  entry point in Riverpod 3, and Riverpod 3's automatic retry-with-backoff
  keeps a failing stream in a loading state in tests, hiding the error state
  the screen must render. Disabling retry is test-only; app behavior is
  unchanged.

## MVP 3 — Start, payout order & schedule (backend verified)

- **Device verification:** not executed (environment limitation, stated per
  AGENTS.md §8). The CI debug APK is 167 MB, over BrowserStack's documented
  50 MB upload limit, and its Mobile Device Control MCP cannot transfer files
  from the remote Codespace. On 2026-12-10 a slim 20 MB arm64 release APK
  (v0.3.0+3) was built locally and uploaded successfully to BrowserStack App
  Live, but every enabled real Android device tried over ~9 minutes (Pixel
  8/8 Pro/7 Pro/7/6, Galaxy S24/S24 Ultra/S23/S22/A34, Vivo Y100; Android
  12-14) returned "currently busy", so no session started and
  install/launch/screenshots were not verified. Seeding namespaced test
  accounts on the dev Supabase project was also blocked that evening by its
  email-send rate limit. The repository still has no BrowserStack App
  Automate runner, so automated device e2e was not executed either. Retry
  the exploratory pass (Arabic/RTL first, then English) when a device is
  available; the uploaded APK remains in App Live. A wasmdroid.dev
  (Android 17 in a browser tab) attempt the same evening also could not
  start: its Cloudflare human check rejected this browser/network
  ("Verification failed"), including during owner takeover.

- **Vertical slices:** (1) document tables/RPCs/error codes; (2) migration with
  RLS, RPCs and transactional pgTAP; (3) hosted Vitest authorization/flow tests;
  (4) Flutter data/domain/controller; (5) schedule, reorder and start/reveal UI;
  (6) widget and integration flow tests; (7) release notes and CI/device review.
- **Manual order:** `payout_position` stays nullable until the organizer saves a
  complete ordering. The reorder screen starts in membership join order
  (`joined_at`, then `user_id`); its RPC requires the submitted UUIDs to be an
  exact permutation of current members and persists positions `1..N`. Starting
  manually requires that saved contiguous order, so a concurrent join/leave
  between save and start is rejected and the organizer can refresh and retry.
- **Random draw:** store the 32-byte database-generated seed and an algorithm
  identifier. Derive each member's rank from SHA-256 of the seed bytes followed
  by the UTF-8 bytes of the canonical UUID string; sort by digest then UUID.
  Store the complete resulting UUID order in `draw_records` for independent
  verification. This makes the PLAN's `sha256(seed || user_id)` encoding
  explicit and deterministic.
- **Schedule dates:** round 1 is due on `start_date`; later weekly/biweekly
  rounds add 7/14 calendar days, and monthly dates are calculated independently
  as `start_date + (round_index - 1) * interval '1 month'`. Dates remain SQL
  `date` values, so Cairo DST never shifts a due date.
- **Initial display:** schedule and draw results are visible to all current
  members through member-scoped SELECT RLS. Contributions are created as
  `pending` records for every member/round, but MVP 3 adds no payment actions.
- **Skills/tools:** use Supabase and Postgres best-practice skills for schema,
  authorization, RPC and tests; Flutter architecture, unit/widget/integration
  testing and Dart analysis skills for the client; Supabase MCP for the verified
  hosted dev project and advisors/types, Dart MCP for mobile verification, and
  BrowserStack MCP for the requested device pass. No dependency or secret is
  expected to be added.
- **Dev database verification:** applied migrations
  `mvp3_start_payout_schedule` and `mvp3_scoped_test_cleanup` through Supabase
  MCP. After each apply, hosted migration history matched the local files, public
  types were regenerated, and security/performance advisors were checked.
  Security output includes the pre-existing `ping()` exposure, expected
  authenticated-only security-definer mutation RPC notices, and the project's
  existing leaked-password warning. Performance reports unused indexes on empty
  MVP 3 tables; these include foreign-key lookup indexes retained for correctness
  and expected schedule access paths. No new anonymous execution grant was
  introduced.
- **Hosted test cleanup:** Vitest uses its test-owned UUIDs and removes its own
  contributions, rounds and draw record before deleting the test gamiya and its
  Auth users. The narrowly granted `service_role` SELECT/DELETE access on the
  three MVP 3 child tables is used only by the hosted test helper. The mobile
  integration flow cannot carry this secret; its successfully started test
  gamiya and normal sign-up users remain in dev for manual cleanup.

## MVP 2 — Gamiya creation and membership (implementation verified)

- **Dev project identity:** the user confirmed that active Supabase project
  `ezform` (`ngecpgbmaxpvousrlxjm`) is the Gamiya dev project. The available
  Supabase MCP and CLI expose no project-rename operation, so work targets this
  verified project ref; the user may rename the display name in Supabase later.
- **New project bootstrap:** the hosted project has no public tables or migration
  history. Apply the already-committed MVP 0 and MVP 1 migrations in filename
  order before the MVP 2 migration, and verify migration history after each one.
  This is forward-only schema setup; do not reset the project.
- **Audit and membership capacity:** MVP 2 creates `activity_events` because the
  PLAN invariant requires every business state change to be audited in the same
  transaction. `max_members` counts the organizer as one member, matching the
  domain definition of a group of N members.
- **Invite codes:** use a 32-character uppercase alphabet without easily confused
  characters and eight uniformly selected characters (40 bits from secure random
  bytes). Codes are reusable until expiration, revocation, cancellation, or group
  capacity; `join_gamiya` serializes capacity checks with a row lock.
- **Injectable time stays server-side:** private, unexposed helper functions take
  `p_now timestamptz default now()` for deterministic expiry/revocation tests.
  Public RPCs pass the database clock internally instead of accepting a caller
  clock, which would let a client backdate an invite join.
- **Profile visibility uses one SELECT policy:** Supabase's advisor flagged
  overlapping self-profile and co-member policies. A follow-up migration combines
  both predicates into the existing authenticated SELECT policy; foreign-key
  indexes remain even while new and unused because they support required lookup
  and delete paths.
- **Hosted test cleanup:** test users are created through the Auth admin API to
  avoid external email delivery and rate limits. A narrow `service_role` DELETE
  grant on `gamiyas` lets tests remove only their recorded gamiya IDs; cascading
  foreign keys clean up the associated test rows before the helper deletes its
  own Auth users.
- **Device-flow cleanup:** the client-side integration flow signs up both actors
  through normal Auth because the service-role key must never be in the app. It
  leaves the test member and cancels the draft after verifying Realtime. Auth
  users remain in the dev project; removing Auth users requires an admin context.

## Chore R — CI, releases, and hosted backend tooling

### Backend tooling without Docker

- **Migration source:** committed files in `supabase/migrations/` remain the schema
  source of truth. For the hosted dev project, apply a reviewed migration through
  the Supabase MCP `apply_migration` tool, then verify it appears in
  `list_migrations`, check security and performance with `get_advisors`, and
  regenerate `tests/types/database.ts` with `generate_typescript_types`. Never use
  `execute_sql` for ad-hoc DDL.
- **Database tests:** the SQL files in `supabase/tests/database/` are pgTAP scripts;
  each opens a transaction and rolls it back. In this Codespace, run them with
  Supabase MCP `execute_sql` against the confirmed dev project by wrapping the
  script in `begin; create extension if not exists pgtap with schema extensions;`
  and `rollback;` (remove the script's own outer `begin`/`rollback`). The
  extension installation is rolled back with the test. This is the verified
  path; do not run the Docker-backed `supabase test db` path here.
- **Vitest:** `pnpm exec vitest run --config tests/vitest.config.ts` targets the
  project in root `.env` using `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, and
  `SUPABASE_SERVICE_ROLE_KEY`. Tests create unique `@example.test` users and
  clean up only the user IDs they created. `scripts/check-backend.sh` does not use
  this hosted flow: it starts local Supabase, runs `supabase db reset`, then runs
  lint, pgTAP, type checks, and Vitest. Do not run that script in this no-Docker
  Codespace; it is a legacy local-stack gate.
- **CLI targeting:** `supabase db lint --remote`, `supabase test db --remote`,
  `supabase gen types typescript --remote --schema public`, and `supabase db push
--remote` target a linked/explicit remote project. These commands require the
  project link and database credentials to be verified first. The CLI commands
  without `--remote` target local Supabase. `scripts/gen-types.sh` currently uses
  the local target by default.
- **Project display name:** the Supabase MCP project listing contains active
  project `ezform` (`ngecpgbmaxpvousrlxjm`), which the user confirmed is Gamiya
  dev. The project display name is mistyped; neither the connected MCP nor the
  CLI exposes a rename operation. Continue targeting this verified project ref;
  the user can rename the display name manually in Supabase.
- **Verified MVP 2 run:** the committed foundation/profile/gamiya migrations
  were applied forward with `apply_migration`; `list_migrations` matched the
  repository. After each MVP 2 migration, security/performance advisors were
  checked and database types regenerated through MCP. The transactional pgTAP
  script returned 22 passing assertions. Hosted Vitest uses test-only Auth admin
  users, namespaced `@example.com` emails, scoped cleanup of recorded gamiya IDs,
  and then removes the created users. The local Docker/reset gate remains
  intentionally unused.

### Keep one Flutter version source and build APKs in Actions

- **Decision:** `.flutter-version` pins Flutter 3.50.2, matching the SDK used by
  the repository. CI and release workflows read that file. `pnpm check:mobile`
  stops after codegen, format, analyze, and tests; CI owns debug APK builds and
  the release workflow owns signed arm64 APKs.
- **Why:** the Codespace workspace filesystem is constrained, while GitHub-hosted
  runners have enough space for Gradle. Keeping APK builds out of the local mobile
  gate makes routine analysis and widget tests usable here.

### Use well-known major tags for GitHub Actions

- **Decision:** workflow dependencies use the action publishers' well-known major
  tags: `actions/checkout@v4`, `actions/setup-java@v4`,
  `actions/setup-node@v4`, `pnpm/action-setup@v4`,
  `subosito/flutter-action@v2`, `actions/upload-artifact@v4`,
  `denoland/setup-deno@v2`, and `softprops/action-gh-release@v2`.
- **Why:** Chore R permits full commit SHAs or well-known major versions. Major
  tags keep the workflow readable while limiting updates to compatible major
  releases; review action major upgrades as dependency changes.

### Load Android release signing only from ignored key.properties

- **Decision:** Gradle reads `apps/mobile/android/key.properties` when present and
  uses its release signing config. Without that file, release-mode builds use
  debug signing for local checks. The release workflow writes the ignored
  keystore and properties from GitHub secrets and fails with the missing setting
  names if any required secret or repository variable is empty.
- **Why:** signing material must never enter source control, and CI debug APKs do
  not need the production keystore.

### Dispatch retroactive releases from main

- **Decision:** tag-push releases build from the pushed tag ref. A manual release
  dispatch must run from `main`; its required `tag` input selects the existing
  release tag while the workflow uses the merged release configuration and
  matching `pubspec.yaml` version.
- **Why:** MVP 1's `mvp-1` tag predates the release pipeline. This permits its
  first signed APK to be published without moving the existing tag. Dispatches
  from any other branch fail before signing or publishing.

## MVP 1 — Auth & profile

### Keep production signing out of MVP 1

- **Decision:** the Android release build continues to use the debug keystore for
  local and BrowserStack checks. Production signing is configured with the
  release work in MVP 7.
- **Why:** MVP 1 verifies app behavior and does not prepare a store release. No
  keystore or signing secret is needed in this slice.

### Use BrowserStack for cloud UI checks when the Codespace emulator cannot boot

- **Decision:** run an ARM64 release APK through BrowserStack Mobile Device
  Control on the requested Pixel 8 and Galaxy S24, Android 14.
- **Why:** the Codespace's `gamiya_avd` did not boot after the required KVM
  permission repair. The BrowserStack runs checked Arabic login/registration
  rendering and required-field validation. They do not replace the written
  `integration_test` flow against local Supabase; that flow remains unexecuted
  until the local emulator is available.

### Bound Gradle memory for the Codespace build

- **Decision:** cap the Gradle daemon at a 2 GB heap, 768 MB metaspace, and 256 MB
  code cache; use one Gradle worker and cap the Kotlin daemon at a 512 MB heap.
- **Why:** the Codespace has 7.8 GiB total RAM and the previous 8 GB heap could
  exceed host memory during the Android debug build. The first debug builds with
  8 GB and then 3 GB heaps lost the Gradle daemon under memory pressure, and a
  2 GB heap with two workers failed while Flutter compiled the kernel. The gate
  stops stale Gradle daemons before analysis and after building to reduce peak
  memory. These changes do not skip or weaken checks.

### Keep Flutter analyzer progress visible in the mobile gate

- **Decision:** run `flutter analyze --fatal-infos --verbose` in the mobile gate.
- **Why:** quiet analyzer runs ended with the analysis server terminated before
  Flutter received its completion response. The verbose run returns the same
  diagnostics and exit status while keeping progress visible in the command log.

### Persist language on the profile and theme on the device

- **Decision:** `profiles.locale` stores the user's `ar`/`en` language preference
  in Supabase; theme mode is persisted locally with the existing
  `shared_preferences` dependency.
- **Why:** the product schema already defines `profiles.locale`, while no
  account-level theme field exists. Language should follow the user between
  devices; theme remains a device preference without adding an out-of-scope
  database column.

### Restrict profile writes with column privileges and self-row RLS

- **Decision:** clients may update only `display_name`, `phone`, and `locale`
  on their own `profiles` row. A database trigger creates rows from sign-up
  metadata and manages `updated_at`; clients have no insert/delete grant.
- **Why:** this matches the MVP requirement to let users manage their profile
  while preventing identity/timestamp reassignment and keeping profile creation
  atomic with Auth sign-up.

### Require display name in sign-up metadata

- **Decision:** the sign-up form requires a trimmed 1–80 character display name,
  and the Auth trigger rejects missing or invalid metadata with the stable code
  `PROFILE_DISPLAY_NAME_REQUIRED`.
- **Why:** profile creation must not yield a successful account with an empty
  name or a fabricated fallback. The server validates independently of the UI.

## MVP 0 — Foundations

### Android NDK lives on the large `/tmp` volume

- **Decision:** `scripts/ensure-android-ndk.sh` installs the NDK that Flutter
  requires (`28.2.13676358`) under `${TMPDIR:-/tmp}/gamiya-android-sdk` and exposes it
  as `<android-sdk>/ndk` (a symlink). `doctor` and the legacy local `e2e:mobile`
  script run it. `check:mobile` no longer provisions the NDK because it no longer
  builds an APK.
- **Why:** Flutter 3.50 forces NDK provisioning for every Android build
  (`FlutterPluginUtils.forceNdkDownload`). The Codespace root overlay has ~5 GB free
  after the base image and the emulator system images; `/tmp` is a separate 118 GB
  volume. The first APK build failed with `No space left on device` while extracting
  the NDK to the root filesystem. The script re-creates the symlink after a Codespace
  restart clears `/tmp`, and fails loudly if the Flutter SDK starts asking for a
  different NDK version.
- **Trade-off:** the NDK is not in the SDK's default location, so anything that
  bypasses `scripts/` (for example a bare `./gradlew`) must run
  `scripts/ensure-android-ndk.sh` first. Nothing in the app compiles native code, so
  the NDK is only needed because the Flutter Gradle plugin requires it.

### Gradle wrapper uses the `-bin` distribution and the Gradle user home lives on `/tmp`

- **Decision:** `gradle-wrapper.properties` points at `gradle-9.5.0-bin.zip` instead
  of `-all.zip`, and `.env` sets `GRADLE_USER_HOME=/tmp/gamiya-gradle-home`.
- **Why:** `-all` adds sources and documentation (~790 MB unpacked) that no build here
  uses, and a warm Gradle user home takes ~3.6 GB. Together with the NDK that filled
  the ~5 GB free on the root overlay and the build failed with `No space left on
device`. `/tmp` is a separate 118 GB volume. Build behaviour is identical; only the
  first build after a Codespace restart is slower because the caches are cold.

### Mobile quality baseline: `very_good_analysis` + riverpod_lint plugin

- **Decision:** `apps/mobile` includes `package:very_good_analysis` at its default
  strictness and enables `riverpod_lint` through the analyzer `plugins:` section
  (analysis-server plugin, v3). The gate runs `flutter analyze --fatal-infos`; there
  is no separate `custom_lint` step.
- **Why:** one analyzer pass enforces style, null-safety, and Riverpod rules. The
  riverpod_lint v3 plugin format replaces `custom_lint`, whose analyzer constraint is
  incompatible with the current Riverpod 3 generator.
- **One documented exception:** `public_member_api_docs` is disabled in
  `apps/mobile/analysis_options.yaml`. Gamiya is an app, not a published package, and
  requiring dartdoc on every widget would add noise without protecting a public API.
  This is a baseline choice made before the first green run, not a rule relaxed to
  make a failure pass.

### Generated Flutter files are regenerated by the gate

- **Decision:** `pnpm check:mobile` runs `flutter gen-l10n` and
  `dart run build_runner build` before formatting/analysis, then commits the generated
  l10n and `*.g.dart` outputs.
- **Why:** a clean checkout analyzes and builds without an extra manual step, while the
  gate still proves the committed output matches the ARB files and annotations.

### App wide error mapping

- **Decision:** every repository converts SDK exceptions through `mapException` in
  `lib/core/errors/app_error_mapper.dart` into a sealed `AppError`
  (`NetworkError`, `AuthError`, `ValidationError`, `NotFoundError`, `ServerError`,
  `UnexpectedError`). The UI renders `localizedMessage(l10n)` and never the raw
  exception.
- **Why:** prevents SDK types leaking into widgets and gives every screen the same
  loading/error/retry contract. Backend SNAKE_CASE codes are preserved in
  `AppError.code` so later MVPs can add per-code localized messages.

### Mobile configuration is fail-fast and compile-time only

- **Decision:** `AppConfig.fromEnvironment()` reads `SUPABASE_URL` and
  `SUPABASE_PUBLISHABLE_KEY` via `String.fromEnvironment`, validates the URL/key, and
  rejects a value that looks like a secret key (`sb_secret_…`). It is called before
  `runApp`, so a bad build crashes immediately with an actionable message.
- **Why:** the mobile app never receives the service-role key, and a missing
  `--dart-define` must not produce a half-working app that fails later on the first
  request.

### Repo layout and app identity

- **Decision:** the workspace root (the folder containing `PLAN.md`) is the monorepo
  root. The Flutter app lives in `apps/mobile`.
- **App/package identity:** Dart package `gamiya`, Android `applicationId` and
  `namespace` `com.gamiya.app`.
- **Platforms:** Android only. The generated Linux/Web targets were removed; the Dart
  code stays platform-neutral so iOS can be added later.
- **Why:** matches PLAN.md section 5 and avoids the template's `flutter_application_1`
  identity leaking into store/signing work.

### Supabase local configuration is `config.jsonc`

- **Decision:** use `supabase/config.jsonc` (the Supabase CLI 3.x default) instead of
  `config.toml` referenced in early planning notes.
- **Why:** `supabase init` on CLI 3.5.0 writes JSONC. Forcing the legacy format or the
  experimental stack adds risk; the CLI is the source of truth. Scripts read status
  through the CLI rather than parsing the config file.

### MVP 0 local Supabase stack (legacy local tooling)

- **Decision:** the checked-in `supabase/config.jsonc` and scripts describe an
  optional local stack with Studio, Storage, Edge runtime, Analytics/vector, and
  pooler disabled. The current Codespace workflow uses the hosted dev project and
  must not start this local stack.
- **Why:** local stack configuration and `ensure-supabase.sh` were created for MVP 0.
  Chore R records the hosted workflow above. `pnpm check:backend` is still the legacy
  local command and performs a local database reset; it is not the hosted-dev gate.

### `public.ping()` is a security-definer RPC with explicit grants

- **Decision:** `ping()` is `security definer`, `set search_path = ''`, and is the only
  function granted to `anon`.
- **Why:** it enforces the project RPC convention from day one while exposing no data.
  It is intentionally the single public RPC; business RPCs will be authenticated-only.

### Generated artifacts are committed

- **Decision:** commit `tests/types/database.ts` and Flutter generated files
  (`*.g.dart`, l10n output) so a clean checkout analyzes/tests without codegen.
- **Why:** the gates must be deterministic and fast; the typecheck compares generated
  Supabase types against the migrations and fails when stale. Flutter generated files
  are reproduced with `build_runner`/`gen-l10n` when models change.

### Deno step is conditional until the first Edge Function

- **Decision:** `pnpm check:backend` runs `deno lint/check/test` only when
  `supabase/functions/**/*.ts` exists; otherwise it prints why it is skipped.
- **Why:** MVP 0 has no Edge Functions. The step activates automatically with the first
  function and is not a permanently weakened check.

### Flutter Material package is `material_ui`

- **Decision:** import `package:material_ui/material_ui.dart` and use its
  `GlobalMaterialLocalizations.delegates`.
- **Why:** Flutter 3.50 split Material out of the framework into the standalone
  `material_ui` package (the template already uses it). Mixing the legacy
  `flutter_localizations` delegates with `material_ui` widgets can type-mismatch.

### Bundled font and fixed Arabic locale in MVP 0

- **Decision:** bundle Tajawal (Arabic + Latin) as an app asset and default the app to
  `Locale('ar')` with RTL. Persisting a user locale/theme choice is MVP 1.
- **Why:** Arabic-first is a product requirement; no runtime font downloads are allowed.

### Environment variables

- **Decision:** one root `.env` (gitignored) with `SUPABASE_URL`,
  `SUPABASE_PUBLISHABLE_KEY`, `SUPABASE_SERVICE_ROLE_KEY`, `SUPABASE_DB_URL` and
  `ANDROID_AVD_NAME`. The current CLI's names ("publishable key"/"secret key") are used.
- **Why:** the app receives only public values through `--dart-define`; the secret key
  is restricted to backend tests. `.env.example` documents every variable.

### Android flavors (prod/dev) and universal release builds

- **Decision:** two product flavors on the `env` dimension. `prod` keeps
  applicationId `com.gamiya.app`, label جمعيتي, deep-link scheme
  `com.gamiya.app`. `dev` adds the `.dev` applicationId suffix, label
  جمعيتي Dev, and scheme `com.gamiya.app.dev`, so dev and prod installs
  coexist on one phone. Run dev with
  `flutter run --flavor dev --dart-define=DEEP_LINK_SCHEME=com.gamiya.app.dev`
  plus the usual Supabase dart-defines pointing at the dev project.
  Release/CI builds use `--flavor prod` and no `--target-platform`, so the
  APK/AAB are universal (arm64-v8a + armeabi-v7a + x86_64).
- **Why:** arm64-only release builds do not open on 32-bit Android devices
  (armv8l userspace), which are common in the target market; and testing
  against the dev backend previously required uninstalling the production
  app because both shared one applicationId.
- **Firebase:** only the prod applicationId is registered, so CI writes
  `google-services.json` to `android/app/src/prod/` and the dev flavor's
  google-services processing is disabled; push stays off in dev until a
  `com.gamiya.app.dev` Firebase app is registered.
