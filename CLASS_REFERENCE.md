# ScholarMatch Flutter MVVM class reference

This directory contains the updated student app source. Start with [`README.md`](README.md) for local configuration and important limitations.

## Architecture

- `lib/core/network/api_config.dart`: API origin for emulator, physical device, and HTTPS deployment.
- `lib/core/network/api_client.dart`: Dio API calls, Sanctum auth headers, errors, secure file transfer.
- `lib/core/storage/token_store.dart`: Encrypted local storage for authenticated access token.
- `lib/core/theme/`: Existing colors, spacing and Flutter theme.
- `lib/shared/widgets/`: Existing reusable UI widgets.
- `lib/features/auth/models/`: Authenticated student and one-time email challenge.
- `lib/features/auth/repositories/auth_repository.dart`: Register, login, verify/resend OTP, restore and logout.
- `lib/features/auth/viewmodels/auth_viewmodel.dart`: Authentication state and actions.
- `lib/features/auth/views/auth_screen.dart`: Registration, credentials and Gmail verification UI.
- `lib/features/profile/models/profile_schemas.dart`: Server-aligned form fields for education, work, proposals, projects, certifications and publications.
- `lib/features/profile/repositories/profile_repository.dart`: Authenticated profile CRUD and private document transfers.
- `lib/features/profile/viewmodels/profile_viewmodel.dart`: Profile state.
- `lib/features/profile/views/`: Account, CV, personal/research profile, all collections, aggregate profile.
- `lib/features/discovery/`: Existing OpenAlex university and researcher discovery, with user research-interest integration.
- `lib/features/outreach/models/`: Student-owned professor outreach draft model.
- `lib/features/outreach/repositories/`: Gmail connection, drafts, sending, manually marked replies, opt-in AI email drafting.
- `lib/features/outreach/viewmodels/`: Async outreach state and API error handling.
- `lib/features/outreach/views/`: New/edit drafts, CV attachment, Gmail consent, send confirmation, tracking.
- `lib/features/dashboard/`: Existing custom dashboard layout with new working feature routes.

## Checkpoints

- [ ] `flutter pub get`
- [ ] `flutter analyze`
- [ ] `flutter test`
- [ ] Run authenticated login/OTP, profile CRUD, CV upload/download and dashboard navigation against local Laravel API.
- [ ] Configure Google OAuth and use a stable public HTTPS callback before testing real student Gmail sending.
- [ ] Configure optional OpenAI API key only if you want AI-written email drafts.

The APK and third-party OAuth flows have **not** been compiled or end-to-end tested by this source authoring environment.
