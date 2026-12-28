# Development log

## Cloudflare Pages production deployment

- Created the free `medical-business-leads` Pages project and deployed the connected Flutter release to `https://medical-business-leads.pages.dev/`.
- Cloudflare recorded the deployment as production on branch `main`. The browser loaded the employee sign-in screen at the stable HTTPS URL.
- Confirmed that an anonymous request to the live Supabase visitors API returned HTTP 401 and no visitor rows.
- Added static security response headers and documented the release command. The existing Supabase employee authorization, database, and private Storage remain in use.

## Exhibition dashboard and lead management

- Added Home, Leads, Export, and Settings navigation. Home shows shared visitor totals, Dubai-time daily registrations, high-priority leads, and pending follow-ups with direct filter links.
- Added persistent lead priority (low, normal, high) and follow-up status (none, pending, completed) to registration, editing, details, and lead filtering.
- Added browser CSV download with spreadsheet-formula escaping and administrator-only shared exhibition settings.
- Tested the additive migration locally and applied it to the live Supabase project with user approval. Verified the two new visitor columns, WHX Dubai 2027 setting, RLS enabled, and both settings policies.
- Flutter analysis passed, all 17 tests passed, and the connected web release compiled successfully.

## Deployment preparation

- User confirmed the live visitor registration, History, card preview, editing, permissions and mobile checks.
- Verified the app's edit controls against record ownership and the administrator role. The database retains its existing authorization policies.
- Initialized the local Git repository and added a GitHub Actions workflow for Flutter analysis, tests and connected web-release artifacts.
- Preserved the existing Supabase frontend configuration in ignored `config/supabase.local.json` and restored the example file to placeholders for source control.
- Flutter analysis and all 15 automated tests passed. The new widget tests check owner and colleague edit access, direct edit navigation and administrator-only delete controls.
- Compiled the production Flutter Web release in `build/web` and verified that it contains the configured Supabase project URL and publishable key. Publishing is pending the GitHub repository and hosting destination.

## Visiting card History download

- Confirmed in the hosted Supabase project that the affected visitor has a matching Storage object and the bucket is private. The current live SELECT policy also permits employee-authorized signed links.
- Updated card download to use the explicit authenticated Storage endpoint, with a 60-second signed link fallback when a direct request is rejected or unavailable. Image errors now distinguish an expired employee session from unavailable access without exposing raw service details.
- Flutter analysis and all 13 tests passed, including direct authenticated download and signed-link fallback. Verification of the rendered card in the employee's running browser is pending a configured app restart.

## Shared database setup

- Updated the unapplied migration after permission approval. Authorized employees can add records and open shared History and linked cards. Employees can edit their own records. Administrators can edit or delete any record.
- Added database-managed employee and administrator roles, a private 10 MiB card bucket, and Storage policies for authenticated downloads, uploads, and removal of unlinked files. The migration creates no visitor or employee records.
- Executed the migration locally with PostgreSQL stand-ins for Supabase Auth, Storage, and Storage operation context. Checked cross-employee reading, denied cross-employee edits and deletions, server-set ownership, rejected anonymous and unauthorized requests, admin and owner card replacement, cleanup of unlinked files, and blocked signed-link creation. Hosted behavior awaits verification.
- Documented SQL Editor setup and verification and proposed tenant-restricted Microsoft Entra OAuth with a Supabase PKCE session. Flutter files and the existing UI stayed unchanged during the database setup.

## Phase 3 follow-up

- Recorded a clean baseline from `flutter analyze --no-pub` before the follow-up changes.
- Removed the visitor app's email/password form after the user requested a login-free UI. Connected mode still requires an existing employee session and verifies the employee allowlist before loading visitor routes.
- Added a History refresh action and mapped the server's `created_by` field to the existing visitor model. The current SQL migration still uses owner-only access while the shared permission model awaits confirmation.
- Follow-up verification passed Flutter analysis, all ten widget tests, and a connected Flutter Web build with placeholder configuration. Mocked employee tests cover access with no sign-in form, rejected accounts, sign-out, and a fresh History request on refresh. Live Supabase verification remains pending.
- In-memory demo entries are confined to the original running demo session. They are not inserted into the connected database.

## December 15, 2026 — Phase 3

- Added Supabase email/password sign-in and sign-out. The app checks employee access before loading visitor screens. Demo mode remains available through an explicit build option.
- Added the visitors migration, employee allowlist and private visiting-card bucket. Each employee can access their own rows and cards. PostgreSQL records creation and update timestamps.
- Added the Supabase visitor repository and made the existing screens use the same repository interface in demo and connected modes. Record edits and deletion use the server's exact update timestamp to detect stale changes. Retried saves reuse their visit and card identifiers.
- Cards are downloaded with the employee's authenticated session. Replacements upload a new object, change the visitor's path, and then remove the old object. PostgreSQL policies prevent deletion while a card remains referenced.
- Executed the migration in a local PostgreSQL runtime with stand-ins for Supabase Auth and Storage schemas. Checked anonymous, authenticated non-employee, employee-owner and second-employee access, account revocation, card replacement and deletion ordering.
- Flutter analysis passed and all ten widget tests passed, including approved and unapproved employee sign-in and sign-out against mock endpoints. Flutter Web compiled in demo mode and in connected mode with placeholder configuration.
- Hosted verification is pending project creation, migration application and test employee provisioning.

## December 11, 2026 — Phase 1 and Phase 2

- Reused the existing Flutter project and web target. Flutter Doctor confirmed Flutter 3.44.4 stable, Dart 3.12.2, Chrome and Edge. Doctor also reported unaccepted Android SDK licenses and a missing Visual Studio native toolchain. Those targets are outside the web preview.
- Installed Flutter Riverpod, GoRouter, Image Picker, Country Picker and intl. The workspace's native Windows target triggered a plugin symlink error at the end of the initial resolution. The generated package metadata allowed web commands to run with `--no-pub`.
- Used the mockup's navy header, segmented navigation, outlined inputs and detail panels. Used one-column mobile registration and a card panel beside the form on wider viewports. Built the empty registration state because new visits start with an empty draft.
- Marked name, organization, country and visiting card as required, matching the reference. Designation, phone and email are optional. The mobile number validator checks international format when a number is supplied.
- Added five fictional demo visitors. The first sample card uses the supplied reference artwork. The other cards reflect their matching demo records.
- Used a shared Riverpod store for the demo. The tab shell retains the form draft and History filters across tab changes. The form clears after successful registration and the edit flow preserves the registration timestamp.
- Used browser image bytes for previews and decode checks before accepting a replacement. The app processes real file selections locally.

## Files

- Created `lib/app.dart`, `lib/core/router/app_router.dart`, `lib/core/theme/app_theme.dart`, and `lib/core/widgets/app_layout.dart`.
- Created `lib/features/dashboard/presentation/screens/dashboard_screen.dart`.
- Created the visitors feature, including `data/demo_visitors.dart`, `domain/entities/visitor.dart`, the Riverpod provider, the three primary screen files and four reusable widgets.
- Created `assets/cards/`, `assets/fonts/`, and `web/flutter_bootstrap.js`.
- Updated `lib/main.dart`, both pubspec files, `web/index.html`, `web/manifest.json`, the web icons and favicon, `test/widget_test.dart`, and `README.md`.
- Flutter refreshed native plugin registrants during dependency setup.

## Verification

- `flutter analyze --no-pub` passed.
- `dart pub get` resolved the frontend dependencies.
- `flutter test --no-pub` passed all eight widget tests. Coverage includes all three screens at 320, 600, 820, 1024 and 1440 logical pixels, required-field feedback, draft retention, search, combined country and date filters, full-screen preview, editing, and deletion.
- `flutter build web --no-pub` produced the release app in `build/web`. The compiler's WebAssembly dry run also succeeded.
- Chrome rendered all three primary screens at 390, 820 and 1440 CSS pixels. The browser run checked registration, searchable country selection, gallery upload and removal, the camera file chooser and image replacement, phone search, country filtering, full-screen preview, editing, and canceling and confirming deletion. The browser run reported no application or console errors. Camera hardware and physical iOS or Android devices were outside this run.
- Compared the rendered mobile screens with the reference. The navy header, tab placement, outlined fields, avatars and stacked details follow it. The Add Visitor capture shows a new draft, and the live count and timestamps reflect the demo records.
