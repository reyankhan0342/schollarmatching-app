# ScholarMatch Flutter: Integrated Project Delivery

This is the **complete source project**, adapted from the user-provided Flutter ZIP, not a set of standalone snippets. The original Android/iOS project files, dependencies, authorization flow, profiles, AI matches, Gmail screens and outreach flows are retained.

## Implemented changes in this package

- ScholarMatch maroon-themed Material 3 design, light/dark palette, consistent spacing, polished cards and fade/slide animations.
- Animated splash, three-page onboarding and first-run marker using secure storage.
- Login/register/email OTP and existing authenticated dashboard are preserved.
- Dashboard navigation: Home, Explore, AI Matches, Outreach, Profile.
- Student profile setup, CV upload, proposals, education, AI consent and profile administration retained.
- AI university matches use existing Laravel `GET /ai/top-matches` and `GET /ai/all-matches` endpoints.
- **New integrated flow**: Tap matched university -> Laravel university profile -> automatically matched researchers (student research field and proposal) -> researcher profile.
- Explore university list opens that same Laravel flow for signed-in students.
- Locally saved universities/researchers with account-scoped secure storage; a Saved Shortlist entry is accessible in the Profile tab.
- Removed temporary research-proposal payload logging from the Dio client.
- AI email drafting, Gmail connect, outreach and sending screens retained from the original Flutter project.

## Install on Windows

1. Back up your existing `C:\Users\DELL\Documents\scholar_match_app` folder, then extract this project into a separate folder or replace the old source with this copy.
2. In Git Bash, make sure `php` uses PHP 8.4 if working on Laravel: `unalias php 2>/dev/null` and check `php -v`.
3. **Apply the two included Laravel compatibility files** from `backend_companion/` to the Laravel backend **after making backups**:
   - `backend_companion/app/Http/Controllers/Api/V1/UniversityDiscoveryController.php` -> `scholar_match_api/app/Http/Controllers/Api/V1/UniversityDiscoveryController.php`
   - `backend_companion/routes/api.php` -> `scholar_match_api/routes/api.php`

   The new code accepts both local numeric university IDs (e.g. `6`) and OpenAlex IDs (e.g. `I24943067`) for university details. This is necessary because the AI matching endpoint currently returns OpenAlex IDs while the existing Laravel details endpoint used numeric IDs. **The researcher list route remains numeric**; Flutter uses the local ID returned by the details endpoint.
4. Verify backend: `php -l routes/api.php`, `php artisan optimize:clear`, `php artisan route:list --path=api/v1/universities`.
5. Verify Laravel responds with an authenticated `GET /api/v1/universities/I24943067` and then `GET /api/v1/universities/6/researchers`.
6. `cd ~/Documents/scholar_match_app`
7. `flutter pub get`
8. `dart format lib`
9. `flutter analyze`
10. If using the physical TECNO phone, start Laravel on port 8001, then `adb -s 111503745P003339 reverse tcp:8001 tcp:8001`.
11. `flutter run -d 111503745P003339 --dart-define=SCHOLARMATCH_API_BASE_URL=http://127.0.0.1:8001`

## Functional verification checklist

- Splash -> onboarding on a new installation -> login / registration -> OTP -> dashboard.
- Enter/update student profile + research proposal; grant AI matching consent.
- Home / Matches: load relevant ranked universities.
- Tap Fudan University -> profile -> matched researchers -> detail (name, research topics, ORCID and affiliations).
- Save a university or researcher -> Profile -> Saved universities & researchers -> reopen item.
- Check existing outreach/Gmail screens with real configured backend credentials, never dummy credentials.

## Important limitations / pending items

- **Flutter SDK was not installed in this authoring environment**. Source files were inspected and assembled but have **not been compiled or run on your TECNO device here**. Execute `flutter analyze` locally and share any errors for correction.
- Saved shortlist is **device-local secure storage**, not synced between devices or written to MySQL. A future Laravel Saved Items API/migrations can replace the device-local store.
- Existing AI/Gmail/outreach screens depend on backend credentials and permissions. Those end-to-end actions have not been verified here.
- The Explore tab still retrieves the general China-only catalog from OpenAlex; the authenticated details/researcher screens use Laravel APIs.
- Research scores refer to research similarity, not acceptance rates. OpenAlex affiliations do not prove present university employment, current supervision or verified email addresses.
- No Firebase integration was added; Laravel/MySQL remains the backend system.

## Files changed

`lib/app.dart`, `lib/core/theme/app_colors.dart`, `lib/core/theme/app_spacing.dart`, `lib/core/theme/app_theme.dart`, `lib/core/network/api_client.dart`, `lib/features/dashboard/views/dashboard_screen.dart`, `lib/features/ai/views/ai_matches_screen.dart`, `lib/features/discovery/views/university_search_screen.dart`, plus new folders `lib/features/onboarding/`, `lib/features/matched_university/`, `lib/shared/widgets/scholar_cards.dart` and `backend_companion/`.
