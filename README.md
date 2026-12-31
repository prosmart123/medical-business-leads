# Medical Business Leads

Medical Business Leads is Hydralite's visitor registration app for exhibitions and business meetings. The app supports an explicit demo mode and a Supabase-backed employee mode.

## Requirements

- Flutter 3.44.4 stable with Dart 3.12.2 or a compatible newer SDK
- Chrome or Edge for local web development
- Internet access on first dependency resolution

## Run the preview

From the existing project root:

```powershell
flutter doctor
dart pub get
flutter run -d chrome --no-pub --dart-define=DEMO_MODE=true
```

The commands use Dart to resolve packages and Flutter to run the web target. This works on Windows when Flutter's native plugin setup requires symlink permissions. If Windows Developer Mode is enabled, `flutter pub get` can also resolve packages and set up native plugin links.

```powershell
flutter analyze --no-pub
flutter test --no-pub
flutter build web --no-pub --dart-define=DEMO_MODE=true
```

The release site is generated in `build/web`. Serve that folder with an HTTP server for local review. Use an HTTPS static host for a shared review and open its URL from the mobile or desktop browser. The app uses hash-based routes, so ordinary static hosting works without route rewrites.

## Using the preview

- **Add Visitor** collects name, organization, designation, international phone, email, country and an optional card photo. Name, organization and country are required. Enter a phone number with its leading `+` and country code if you provide one. Click Camera or Gallery / Upload again to replace a card.
- **History** shows the total count, newest records first. Search by name, organization or phone digits, and combine a country filter with an inclusive date range.
- **Visitor Details** shows the original registration timestamp, contact fields and a zoomable card image. Use the header actions to edit or delete a record.

The mobile form scrolls in one column. From 600 logical pixels, the card picker sits beside the form. From 1024 logical pixels, the main content has desktop spacing and a centered width limit. Wide history rows align contact information in columns.

## Technology and folders

Flutter Web provides the UI with Material 3 and bundled Roboto. Riverpod owns the shared visitor state and GoRouter defines the primary tabs, details route and edit route. Image Picker reads local photos as bytes, Country Picker supplies searchable country data and intl formats dates.

```text
lib/
├── main.dart and app.dart
├── core/
│   ├── router/        App routes and tab navigation
│   ├── theme/         Material 3 theme and design tokens
│   └── widgets/       Shared layout, surface and notices
└── features/
    ├── dashboard/presentation/screens/
    └── visitors/
        ├── data/     Fictional seed records
        ├── domain/entities/
        └── presentation/
            ├── providers/
            ├── screens/
            └── widgets/
assets/               Sample cards and bundled Roboto
test/                 Flutter widget tests
web/                  Web entry point, metadata and app icons
```

The form owns its controllers and draft. Its Add and Edit callers handle submission outcomes. History and Details read the same Riverpod state, so an edit appears in both places and preserves the original registration date.

## Set up shared Supabase data

The exhibition dashboard uses the additional [dashboard migration](supabase/migrations/20261228000100_exhibition_dashboard.sql). Run it once if setting up a new project after the initial migration. It adds priority and follow-up status to existing visitors and an administrator-editable exhibition name.

Run the [optional visiting cards migration](supabase/migrations/20261228000200_optional_visiting_cards.sql) in the SQL Editor before deploying the manual-entry feature. It allows a null card path while retaining the existing checks for attached cards.

Phase 1 adds optional front and back card photos, browser-side automatic cropping and OCR image enhancement, and duplicate alerts based on normalized mobile, email or name and organization. Run the [two-sided card migration](supabase/migrations/20261231000100_card_sides.sql) before deploying this version. Both images use the private visiting-cards bucket. Cropping requires a clear rectangular edge against a contrasting background; when uncertain, the original image is retained.

The Home dashboard shows shared visitor totals, Dubai-time daily registrations, high-priority leads, and pending follow-ups. The Leads screen supports these filters alongside search and country filters. Export downloads contact details and lead status as CSV. Settings allows administrators to update the shared exhibition name.

Run the [complete migration](supabase/migrations/20261215000100_employee_visitors.sql) once in a fresh project. It creates the shared visitor table, employee role allowlist, private card bucket, and access policies in one transaction. It creates no sample records or employee accounts.

### Run and verify the migration

1. Open the project in the [Supabase Dashboard](https://supabase.com/dashboard) and select **SQL Editor → New query**.
2. From the workspace root, copy the complete script to the clipboard.

   ```powershell
   Get-Content -Raw -LiteralPath '.\supabase\migrations\20261215000100_employee_visitors.sql' | Set-Clipboard
   ```

3. Paste it into the query and click **Run**. Wait for a successful result. If it reports an error, retain the exact message. The migration runs in a transaction.
4. In **Table Editor**, select the **public** schema and open **visitors**. Confirm RLS is enabled and check the columns below.
5. In **Storage → Files**, open **visiting-cards**. Confirm the bucket is private, has a 10 MiB per-file limit, and accepts JPEG, PNG, WebP, and GIF.
6. Open a new SQL Editor query. Run each of the queries below to verify the schema, bucket, RLS, and policies. The SQL Editor uses project administrator privileges. Employee access is verified separately using signed-in users and the APIs.

   ```sql
   select column_name, data_type, is_nullable
   from information_schema.columns
   where table_schema = 'public' and table_name = 'visitors'
   order by ordinal_position;

   select id, public, file_size_limit, allowed_mime_types
   from storage.buckets
   where id = 'visiting-cards';

   select n.nspname as schema_name, c.relname as table_name,
          c.relrowsecurity as rls_enabled
   from pg_class c
   join pg_namespace n on n.oid = c.relnamespace
   where (n.nspname, c.relname) in (
     ('public', 'visitors'), ('private', 'employees'), ('storage', 'objects')
   );

   select schemaname, tablename, policyname, cmd, roles
   from pg_policies
   where (schemaname = 'public' and tablename = 'visitors')
      or (schemaname = 'storage' and tablename = 'objects'
          and policyname in (
            'Employees read linked cards and authorized drafts',
            'Employees upload cards for their visitors',
            'Authorized cleanup of unlinked cards'
          ))
   order by schemaname, tablename, cmd;
   ```

Expect 11 visitor columns, `public = false` and `file_size_limit = 10485760` on the bucket, RLS enabled on all three tables, four visitor policies, and three card policies. The private employee allowlist has no policies granting client access.

## Company authentication

The connected app currently uses the employee email and password screen, followed by the Supabase employee allowlist check. Administrators can provision those accounts in the Supabase Dashboard. The proposed company single sign-on flow below can be configured if Hydralite adopts Microsoft Entra ID.

If Hydralite uses Microsoft 365, use **single-tenant Microsoft Entra ID through Supabase Auth**. An employee opens the app, their browser goes to the Microsoft-hosted authorization screen, and Supabase redirects them to the app's allowlisted callback. Flutter exchanges the authorization code using PKCE, waits for a Supabase session, and checks employee access before showing Add Visitor or History. This flow requires no credentials form in the visitor UI. The Entra tenant and OAuth callback will be configured during live integration. [Supabase Microsoft sign-in](https://supabase.com/docs/guides/auth/social-sign-in/auth-azure) · [Supabase redirect URL setup](https://supabase.com/docs/guides/auth/redirect-urls)

A project's administrator adds the verified Supabase user UUID from **Authentication → Users** to the private allowlist. Configure the company provider and allowlist only after confirming the database setup. Anonymous sign-ins should be disabled. Keep provider secrets in Supabase Auth settings. Flutter uses the project URL and publishable key. [Supabase API keys](https://supabase.com/docs/guides/getting-started/api-keys)

```sql
-- Run separately once the employee's identity is verified in Authentication.
-- Use 'admin' only for employees authorized to edit or delete everyone's records.
insert into private.employees (user_id, role)
values ('REPLACE-WITH-SUPABASE-AUTH-USER-UUID'::uuid, 'employee');
```

Every authorized employee can add visitors and read shared records and linked card photos. Employees can edit their own records, and administrators can edit or delete any record. The database supplies `created_by` from the current user. The app checks the administrator role to display the relevant edit and delete controls. Cards use authenticated downloads and can fall back to 60-second signed URLs when necessary. Removing the employee's allowlist row revokes their data access and preserves their records. [Supabase Storage permissions](https://supabase.com/docs/guides/storage/security/permissions)

After the migration succeeds, confirm the three RLS checks and private bucket. Live testing can then cover two regular employees, an administrator, and a signed-in account outside the allowlist. The local demo remains available for UI review.

## GitHub and web release

**Production app:** [https://medical-business-leads.pages.dev/](https://medical-business-leads.pages.dev/)

The connected Flutter release is hosted on Cloudflare Pages using its free static hosting option. To publish a later release from this workspace, rebuild using the local Supabase configuration and upload to the existing production project:

```powershell
flutter build web --release --no-pub --dart-define-from-file=config/supabase.local.json
npx wrangler pages deploy build/web --project-name medical-business-leads --branch main
```

The free Supabase backend can pause after a week of low activity. Before an exhibition, check that the project is active in Supabase and test employee sign-in and visitor-card access. Internet access is required during registration.

Create a private GitHub repository named `medical-business-leads` and leave its initial files empty. Connect this local repository using its actual GitHub URL.

```powershell
git remote add origin https://github.com/YOUR-ACCOUNT/medical-business-leads.git
git push -u origin main
```

Under the repository's **Settings → Secrets and variables → Actions → Variables**, set `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` using the public project configuration. The Flutter workflow runs analysis and tests on pushes and pull requests. On a configured main branch, the workflow creates the connected release artifact `medical-business-leads-web` for HTTPS static hosting. Keep the Supabase database password and secret keys in the server-side dashboard.

To create a local release using the same project configuration:

```powershell
flutter build web --release --no-pub --dart-define-from-file=config/supabase.local.json
```

When the hosting URL is available, add its HTTPS address to **Authentication → URL Configuration** in Supabase as the Site URL and any required redirect URL. Verify sign-in, shared History, image access, and sign-out on a mobile browser at that URL.

## Known limitations

- Demo mode restores the five sample records on reload. Demo entries are temporary and are absent from the connected database.
- Camera launches through the browser's file capture support. The chooser and camera behavior vary by device and browser. Gallery / Upload provides the file selection path.
- The production hosting URL and the corresponding production-browser checks are pending.
- If a Storage outage interrupts card cleanup after a successful record change, an unreferenced card may remain in the private bucket and require cleanup.

See [DEVELOPMENT_LOG.md](DEVELOPMENT_LOG.md) for changes and verification.
