# APL Vault — Firebase Realtime Database

## One-time Firebase setup (dedicated APL Vault project)
1. Create/choose a dedicated Firebase project. Create a Realtime Database in Locked Mode (Singapore / asia-southeast1 if desired).
2. Register a Web app and enable Authentication → Sign-in method → Email/Password. Keep other providers off unless needed.
3. From a local checkout of this branch, run `cd Dashboard` and `firebase deploy --only database --project YOUR_PROJECT_ID` using an authenticated Firebase CLI. This applies database.rules.json. Do not deploy these rules to a shared database.
4. Set the UID bindings at /private/sender and /private/reader. The optional local helper below creates the dedicated Auth users and binds their UIDs with administrator credentials. Or create sender@apl.invalid and reader@apl.invalid with separate random 64-character lowercase hexadecimal passwords in the console, and bind each UID manually. Do not share or commit passwords.
5. Set the private hosting environment variables FIREBASE_URL, FIREBASE_WEB_KEY, APL_READ (reader password), APL_WRITE (sender password). The URL must be an HTTPS Firebase Realtime Database origin, not a REST path. Do not put real configuration or secrets in shared code.

### Optional local provisioning helper
Requires Node 22+, Firebase Admin SDK and Application Default Credentials with permissions to manage Firebase Auth and write the dedicated database. After authenticating through `gcloud auth application-default login`, run `npm install --no-save --no-package-lock firebase-admin` inside Dashboard. Set FIREBASE_PROJECT_ID, FIREBASE_URL and FIREBASE_WEB_KEY in your local process environment and run `node provision.mjs`. The helper creates the two users, binds their UIDs, and writes `.env.local` (ignored by Git). It never prints passwords or overwrites existing accounts or bindings. Transfer values directly into the private host's secret settings; do not share the file. If interrupted, inspect the dedicated accounts and bindings in the console before retrying. The helper does not deploy database rules or enable Email/Password.

## Pairing and sync
Open the private dashboard → เชื่อมสคริปต์ → copy the pairing bundle → paste into APL Settings → APL Vault and press Enter. This contains the sender password plus Firebase configuration and is stored locally by the game script; no source edit is needed. Treat the bundle as a password. Old 64-character-only keys must be replaced by a new bundle. Enter OFF to clear the local pairing; rotate sender credentials to revoke all paired clients. A paired client can report values for any player, so inventory is self-reported.

Five-minute reports, ten-minute offline cutoff. History uses 2016 rotating five-minute slots per account. Older inactive records remain stored but are hidden after seven days. Only the most recent 12 samples are displayed.

## Deployment gate
The worker requires a private hosting gateway that authenticates the owner, strips any client-supplied `oai-authenticated-user-id` header, and injects a trusted identity. Do not deploy this worker directly to a public endpoint or rely on a browser-provided identity header. Until that gateway and Firebase credentials are verified, keep the branch separate from main. Never commit secrets or pairing bundles.

Verify unauthenticated requests to /, /api/data and /api/pair are denied; verify a non-owner is denied by the gateway. With a paired test account, verify a timestamped inventory write, a subsequent five-minute update, history, and the ten-minute offline indicator. Test rejected credentials and ensure manual entries cannot overwrite cloud-managed values. Dashboard keeps live values in memory; manually entered values are stored locally.

Run `node --test worker.test.mjs` for mocked worker regressions; this does not exercise real Firebase or Roblox.
