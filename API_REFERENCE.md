# ScholarMatch API Reference (aligned to uploaded Laravel source)

All routes in this file are relative to `/api/v1` unless otherwise stated. JSON responses have `{ "success": true, "message": "...", "data": ... }`. Authenticated routes require `Authorization: Bearer <Sanctum token>`.

## Authentication (public)

- `GET /health` – API health.
- `POST /auth/register` – body `name,email,password,password_confirmation`; returns `data.challenge_id,email_masked,expires_in` after emailing code, NO token.
- `POST /auth/login` – body `email,password`; returns OTP challenge ID, NO token.
- `POST /auth/verify-otp` – body `challenge_id,otp` where `otp` is six-character string; returns `data.access_token,data.user` on success.
- `POST /auth/resend-otp` – body `challenge_id`; returns new challenge metadata, subject to 60-second cooldown.
- `GET /auth/me` – authenticated user. `POST /auth/logout` – revoke current token.

OTP expires in five minutes, is limited to five attempts, and protected by send throttling. Password reset by email is not implemented.

## Student and research profiles (authenticated)

- `GET,PUT /profile` – `data.profile`, with phone, DOB, gender, nationality, location, address and bio.
- `GET,PUT /research-profile` – `data.research_profile`, including `research_interests` arrays, research title, summary and goals.
- `GET /my-profile` – all student resources and aggregate summary.
- `GET,POST /educations`; `GET,PUT,DELETE /educations/{id}`.
- `POST /educations/{id}/documents/{type}` and `GET /.../download`, `DELETE /...`; `{type}` is `degree` or `transcript`. Multipart form field: `file`.
- `GET,POST /work-experiences`; `GET,PUT,DELETE /work-experiences/{id}`.
- `GET,POST /research-proposals`; `GET,PUT,DELETE /research-proposals/{id}`. Document at `/research-proposals/{id}/document` with POST/DELETE and `/download` with GET.
- `GET,POST /projects`; `GET,PUT,DELETE /projects/{id}`.
- `GET,POST /certifications`; `GET,PUT,DELETE /certifications/{id}`.
- `GET,POST /publications`; `GET,PUT,DELETE /publications/{id}`.
- `GET,POST,DELETE /cv` and `GET /cv/download`: PDFs up to 2 MB.
- `PUT /account` with name/email (changing email requires current password); `PUT /account/password`; `DELETE /account` with exact confirmation. `DELETE /profile` / `DELETE /research-profile` with confirmation `RESET`.

All owned IDs are checked by the server. Collection envelopes use keys `educations`, `experiences`, `proposals`, `projects`, `certifications`, `publications`; single records use singular keys. **Do not use `/student/profile` routes; the uploaded Laravel project does not define them.**

## Gmail and outreach

- `GET /gmail/status` – `data.connected,email`.
- `POST /gmail/connect` – `data.authorization_url` for Google OAuth web application, authenticated.
- `GET /gmail/callback` – public browser callback using expiring one-time OAuth `state`.
- `DELETE /gmail/disconnect` – remove student's Gmail connection.
- `GET /outreach` – `data.messages` Laravel paginator.
- `POST /outreach` – body `professor_email,subject,body` and optional `professor_name,university_name,attach_cv`.
- `PUT,DELETE /outreach/{id}` – update/delete a user-owned draft/record.
- `POST /outreach/{id}/send` – explicit send with connected Gmail API and optional uploaded CV.
- `POST /outreach/{id}/mark-replied` – manually update the student record, NOT a read receipt.
- `POST /ai/email-draft` – optional server-side OpenAI draft; requires user consent and configured API key.

These endpoints require configuration of Google OAuth and/or OpenAI credentials on Laravel, not in Flutter.

## Public discovery

University and author discovery comes **directly from OpenAlex** (`api.openalex.org`) in the existing Flutter source. Wikipedia/Wikimedia are optional media enrichment. OpenAlex indexing does not prove current faculty employment or a verified email address. Topic matching is keyword-based, not guaranteed AI accuracy.
