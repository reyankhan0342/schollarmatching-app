SCHOLARMATCH FLUTTER/LARAVEL PROFESSOR MATCH INTEGRATION

Apply to Flutter PROJECT ROOT (not the lib folder):
  unzip -o /c/Users/DELL/Downloads/scholarmatch_flutter_integration.zip -d .

Files: 4 newly added files under lib/features/professor_matching/
and replacement lib/features/dashboard/views/dashboard_screen.dart.

Expected backend routes (already established for matching):
  GET /api/v1/universities (numeric Laravel university IDs)
  GET /api/v1/research-proposals
  POST /api/v1/universities/{id}/matching-professors
  JSON body {"proposal_id": <number>}

The app uses the existing authenticated ApiClient and TokenStore. No API keys
are embedded in Flutter. The AI request uses a 240-second receive timeout.
Existing OpenAlex Explore tab is retained, but AI Finder gets Laravel numeric IDs
and never sends an OpenAlex ID to the matching endpoint.

Run for Android emulator:
  flutter pub get
  dart format lib/features/professor_matching lib/features/dashboard/views/dashboard_screen.dart
  flutter analyze
  flutter run -d emulator-5554 --dart-define=SCHOLARMATCH_API_BASE_URL=http://10.0.2.2:8001

For physical Android device with adb reverse active, use
--dart-define=SCHOLARMATCH_API_BASE_URL=http://127.0.0.1:8001

Verify GET universities route, payload structure and pagination if list doesn't load;
there is no backend source in the user-provided lib.zip.

NOTE: Existing endpoint is structured JSON professor discovery; full conversational
chat, follow-up history and token streaming require a backend chat endpoint.
This ZIP does not implement or claim a working multi-turn ChatGPT chat.
