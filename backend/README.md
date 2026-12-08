# Vitafolio Authentication Backend (Node.js + Fastify + PostgreSQL)

## Tech Stack (Option A)
- **API Framework:** Node.js + TypeScript + Fastify (`helmet`, `cors`, `rate-limit`)
- **Database & ORM:** PostgreSQL 16 + Drizzle ORM
- **Password Hashing:** Argon2id (`argon2`)
- **Tokens:** Short-lived HS256 Access JWT (`jose`) + SHA-256 hashed Opaque Refresh Tokens with rotation & reuse revocation
- **Google Sign-In Verification:** `google-auth-library` (`verifyIdToken`)
- **Email Delivery:** Nodemailer SMTP (Mailpit in local dev) or Resend HTTPS API (`RESEND_API_KEY`)

## Local Setup

1. Start PostgreSQL and Mailpit:
   ```bash
   ./scripts/dev-infra.sh
   ```
   - PostgreSQL runs on `localhost:5432`
   - Mailpit SMTP runs on `localhost:1025`, Web UI at `http://localhost:8025`

2. Install dependencies and push the database schema:
   ```bash
   npm install
   npx drizzle-kit push
   ```

3. Configure `.env` (copy from `.env.example` if needed) and run the API:
   ```bash
   npm run dev
   ```

4. Run integration tests and typecheck:
   ```bash
   npm run typecheck
   npm test
   ```

## Google OAuth Pre-Requirements

1. Open Google Cloud Console → **APIs & Services → OAuth consent screen** and configure your app.
2. Create **OAuth 2.0 Client IDs**:
   - **Web application**: Copy its Client ID into `GOOGLE_CLIENT_IDS` in `backend/.env` and pass it to Flutter via `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`.
   - **Android**: Use package name from `android/app/build.gradle.kts` + debug/release SHA-1 (`cd android && ./gradlew signingReport`). Add the Android Client ID to `GOOGLE_CLIENT_IDS` too.
   - **iOS**: Use Bundle ID from `ios/Runner.xcodeproj`. Add the iOS Client ID to `GOOGLE_CLIENT_IDS` and add the reversed client ID URL scheme to `ios/Runner/Info.plist`.
3. Run Flutter with defines:
   ```bash
   flutter run \
     --dart-define=API_BASE_URL=http://10.0.2.2:3000 \
     --dart-define=GOOGLE_SERVER_CLIENT_ID=YOUR_WEB_CLIENT_ID.apps.googleusercontent.com
   ```
