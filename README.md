# ScholarMatch Flutter app — integrated MVVM source

This source was updated from `scholar_match_app(2).zip` and the uploaded Laravel source. Existing themed dashboard, university profiles, researcher discovery and custom widgets are preserved.

## What is connected

- **Laravel Sanctum email OTP authentication**: registration, email/password login, pending challenge, 6-digit verification, resend cooldown, auto-restore, logout. No bearer token is saved before OTP is verified.
- **Student profile**: personal details, research interests/goals, complete overview (`/my-profile`), academic education, work experience, research proposals, projects, certifications, publications, private degree/transcript/proposal documents and PDF CV.
- **Account**: name/email update, password change, profile reset and confirmed account deletion.
- **Public discovery**: OpenAlex Chinese universities and affiliated researchers, Wikipedia/Wikimedia enrichment from linked sources, honest topic/keyword match sorting. OpenAlex authors are not verified professors or email addresses.
- **Outreach**: student-owned draft list and tracking, Gmail OAuth connect/status/disconnect, explicit Gmail API sending with optional PDF CV, manual replied marking; optional AI-generated email BODY drafts with explicit consent. Gmail and AI need separate provider configuration (see backend README).

## Project layout

`lib/core`: Dio API client, host configuration, secure Sanctum storage, shared colors/theme.

`lib/features/auth`: models, repository, viewmodel, sign-in/register/OTP view.

`lib/features/profile`: schema-backed models, Laravel repository, profile viewmodel and personal/research/CV/account/overview/collection views.

`lib/features/discovery`: OpenAlex repositories, models, viewmodels and existing university/researcher views.

`lib/features/outreach`: message model, Gmail/outreach repository, viewmodel and composer screen.

`lib/features/dashboard`, `lib/shared/widgets`: themed dashboard and reusable components.

## Running on Windows

1. Install current Flutter SDK and Android Studio; in app directory run `flutter pub get`, `flutter doctor`.
2. Apply Laravel source updates, preserve your private `.env`, run database migration, configure mail and run Laravel. See Laravel README.
3. Android **emulator** (backend runs on PC): `flutter run --dart-define=SCHOLARMATCH_API_BASE_URL=http://10.0.2.2:8000`
4. **Physical phone** on same Wi-Fi as development PC: run Laravel with `php artisan serve --host=0.0.0.0 --port=8000`, allow Windows Firewall access only on trusted private network, then `flutter run --dart-define=SCHOLARMATCH_API_BASE_URL=http://YOUR_PC_LAN_IP:8000`
5. For a public/release app use a **stable HTTPS** origin: `flutter build apk --release --dart-define=SCHOLARMATCH_API_BASE_URL=https://api.yourdomain.com`.

The `--dart-define` value must be **origin only**, not `/api/v1`. Android HTTP cleartext is enabled in **debug only**. Release builds require HTTPS. The uploaded expiring `trycloudflare.com` URL has been removed from the default.

## Validation

Execute `flutter analyze` and `flutter test` on a development system with Flutter installed. Source changes have been checked for import references and paired with Laravel routes; these checks do not replace a real Flutter build or device test.

The Gmail OAuth callback is a web URL hosted by Laravel. The phone opens an external Google consent page; when authorization completes, the user returns to the Outreach page and taps refresh to see the connection status. No Google refresh token is stored on the phone.

## Known limitations / not claimed as completed

- Gmail OAuth requires creating a Google Cloud project, enabling Gmail API, adding a consent screen/test users and configuring three OAuth values on Laravel. Until set, Connect Gmail returns HTTP 503. Gmail SMTP used for OTP is **not** authorization to send as students.
- AI draft generation requires `OPENAI_API_KEY` and API billing. Until set, drafting returns HTTP 503. AI output is editable and should be checked for errors; it never auto-sends.
- The original OpenAlex matching is **keyword-based**, not learned AI matching or an admission probability. Professor email addresses and supervisor availability must be verified manually.
- No automatic email read receipts are claimed. Reply status is manually marked by the student.
- Outreach currently lists the latest page (20 messages); full pagination, sent record deletion confirmation, resend reconciliation and production admin roles need further work.
- The original Android project uses development signing for release; configure a production keystore before publishing.
- Flutter/Dart SDK was not available in the authoring runtime, so `flutter analyze`, `flutter test`, native compilation and real-device network tests **have not been run** here.

Never commit `.env` or Google/OpenAI secrets. For production, rotate exposed app keys, use HTTPS, configure backups and verify all provider permissions.
