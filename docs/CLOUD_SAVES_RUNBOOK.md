# Cloud saves runbook (Firebase Spark, private two-player pilot)

## What is deployed

One same-origin Firebase Hosting site serves the single-threaded Godot export at
`/play/` (with `/` redirecting there). A bundled browser bridge uses Firebase
Authentication's passwordless **email link** provider and Cloud Firestore.
There is no Node server, Cloud Function, Cloud Run service, custom email
server, or billing account in the intended setup. The export is 31 MiB WASM
plus a 4 MiB PCK, both below Hosting's 2 GB file limit, and under its 10 GB
monthly transfer allowance for two players.

Spark limits that matter:

- Authentication sends **5 sign-in emails/day per project**. The game has a
  60-second resend guard and shows the quota error, but the daily limit is
  project-wide. Keep the URL among the pilot players.
- Firestore includes 1 GiB storage, 50,000 document reads/day and 20,000
  writes/day. A cloud save document is two JSON payload copies; each payload is
  capped at 384 KiB by both client and rules, leaving room under the 1 MiB
  document limit.
- Hosting includes 10 GB storage and 10 GB/month transfer. Excess transfer can
  disable the site for the month on Spark; there is no paid overage.
- Backups/PITR are not included. The slot keeps its immediately previous good
  snapshot, and **Export save file** remains the portable backup.

Cloud saves are enabled only by the `Web Standalone` / `Web Standalone Test`
Godot feature (`hh_standalone_cloud`). The ordinary `Web` and native builds
remain local-only and itch.io can keep using the static guest export. The
browser bridge is initialized only from the build-time public Firebase settings
in `/play/cloud/runtime-config.js`; production settings never include emulator
hosts. A production build with missing settings fails in
`tools/build_firebase.mjs`.

## Local checks (safe, no provider project)

Prerequisites: Godot 4.8 plus its export templates, Node.js, Java 17+ for the
Firebase emulators (CLI 14.x is pinned for local Java 17; CI may use newer),
and `npm ci`.

```sh
npm ci
godot --headless --import
npm run export:cloud:test          # Web Standalone Test -> build/web-cloud-test
npm run test:firebase              # rules, transactions, auth bridge, build
npm run test:e2e:cloud             # full browser flow with emulators
HH_HEADLESS=1 ./tests/run_all.sh
```

`test:firebase` starts the Auth, Firestore and Hosting emulators under the
demo project `demo-hollow-hotel`, uses synthetic addresses, captures email link
codes from the Auth emulator, and never contacts production. It covers:

- `tests/firebase/rules.test.mjs`: only verified, enrolled UID can `get` or
  write its own slot; list/delete/re-enrollment are denied; envelope schema,
  server timestamp, previous copy, revision increment and payload cap.
- `tests/firebase/cloud.test.mjs`: missing vs present slot, first write,
  stale-write conflict without partial overwrite, concurrent initial writers,
  idempotent write-ID retry, recovery as a newer revision, payload limits.
- `tests/firebase/auth.test.mjs`: email link sent, link opened in a fresh
  browser context, URL scrubbed, wrong/invalid link feedback, account binding,
  revoked pilot denial, sign-out, no email/code logging.
- `tests/firebase/build.test.mjs`: emulator vs production config isolation and
  bundled output. Also `tests/e2e/no_debug.mjs` verifies a normal/standalone
  production export never exposes `window.__hh` for `?e2e=1`.

Browser engines: `HH_BROWSER=firefox` and `HH_BROWSER=webkit` select others.
On this development machine WebKit could not launch because its host
dependency `libicu74` is absent; CI or a Mac with browser/system libraries
should run it. Chromium and Firefox passed the full cloud flow locally.

Local manual run (optional):

```sh
HH_FIREBASE_EMULATOR=1 node tools/build_firebase.mjs \
  --web-root build/web-cloud-test --out build/firebase-emulator
npx firebase emulators:start --config .firebase-emulator.json --project demo-hollow-hotel \
  --only auth,firestore,hosting
# open http://127.0.0.1:5000/play/?e2e=1
```

Use a synthetic pilot account and `tools/firebase_pilot.mjs` with emulator
environment variables (`FIREBASE_AUTH_EMULATOR_HOST=127.0.0.1:9099`,
`FIRESTORE_EMULATOR_HOST=127.0.0.1:8080`) to enroll it.

## Provisioning and deploy (requires explicit authorization)

Do not create a Firebase project, enable a billing account, change DNS, send
live mail or deploy without Tim's approval. Spark should remain billing-free;
email link, Hosting and Firestore are available on the free plan.

1. Create a Firebase project on Spark (no Blaze upgrade). Add a Web app in
   Firebase console; copy its public web config (`apiKey`, `authDomain`,
   `projectId`, `appId`, optional `storageBucket`, `messagingSenderId`). These
   are public app identifiers, not admin credentials.
2. Authentication → Sign-in method: enable **Email/Password** (required by
   Firebase for email-link auth) and **Email link (passwordless sign-in)**.
   Keep `web.app` as an authorized domain. Configure the sender name/address;
   Firebase's default auth sender is used unless a custom domain is configured.
   Confirm the sender can deliver to both players' addresses; no third-party
   SMTP or Resend account is needed for Spark's built-in email service.
3. Create the Cloud Firestore database in a region near the players. Deploy
   security rules and the field-index overrides **before** Hosting:
   `npx firebase deploy --only firestore:rules,firestore:indexes --project <id>`.
   `firestore.indexes.json` excludes the large `payload`/`previous.payload`
   fields from indexing. Default-deny rules mean a missing rules deployment
   produces no cloud access, not an open database.
4. Configure the Godot cloud export locally (never commit these values):
   `godot --headless --export-release "Web Standalone" build/web-cloud/index.html`.
   Set the build environment's public `FIREBASE_API_KEY`,
   `FIREBASE_PROJECT_ID`, `FIREBASE_AUTH_DOMAIN`, `FIREBASE_APP_ID` (optional
   `FIREBASE_STORAGE_BUCKET`, `FIREBASE_MESSAGING_SENDER_ID`) and run
   `npm run build:cloud:site`. Verify `build/firebase-public/play/cloud/runtime-config.js`
   has no `emulator` block, `127.0.0.1`, `9099` or `8080`; inspect the build log
   for the "production config" line. Confirm `tests/e2e/no_debug.mjs` against
   the exported production build as above.
5. Deploy Hosting:
   `npx firebase deploy --only hosting --project <id>`.
   Firebase supplies the `web.app` HTTPS origin and CDN; no Cloudflare account
   or custom domain is required. If a custom domain is added later, update the
   Authentication authorized domain first and keep the callback path `/play/callback.html`.
6. Enroll the two players' emails with the trusted operator tool (Admin SDK).
   Authenticate locally with Application Default Credentials (`gcloud auth
   application-default login`) or a service-account path in
   `GOOGLE_APPLICATION_CREDENTIALS`; never put that file in the repo or web app:
   ```sh
   node tools/firebase_pilot.mjs enroll person@example.com --project <id>
   node tools/firebase_pilot.mjs status person@example.com --project <id>
   ```
   Enrollment creates an unverified Auth user and `pilotAccess/{uid}` with
   `{enabled:true}`. The player still proves email ownership by opening the
   link. `pilotAccess/{uid}` is never client-readable; the client discovers
   access only by trying its own `cloudSaves/{uid}` document under rules.
   Disabling access (`revoke`) denies further reads/writes even with an existing
   Firebase session. Removing a player (`delete`) deletes their cloud save,
   access marker and Auth user for a support/deletion request.
7. Run one synthetic hosted smoke account: send the link in a fresh browser
   context, complete it, upload a fixture or game save, sign out, clear site
   data, sign in again, press Continue and compare day/location/cash/flags.
   Also confirm a non-enrolled UID gets the "not enrolled" state, and check the
   Firebase console usage against Spark quotas. Only then invite real players.

Firestore and Auth data are separate from provider project ownership: deleting
the Firebase project deletes all pilot data. Keep a copy of the rollback plan
(Hosting previous release, rules previous file revision) and player JSON
exports if a provider trial must be removed.

## Data model and rules

Firestore paths:

| Path | Shape |
|---|---|
| `pilotAccess/{uid}` | `{enabled: bool}`; operator/Admin SDK only. Client reads, writes and lists are denied. |
| `cloudSaves/{uid}` | `format: 1`, `revision: int >= 1`, `writeId: UUID`, `payload: UTF-8 JSON string` (game snapshot, current `Balance.SAVE_VERSION`), `updatedAt: timestamp`, `previous: null` at revision 1 or `{revision, payload, updatedAt}` of the prior snapshot. |

- Rules require `request.auth.uid == uid`, `email_verified == true`, an enabled
  `pilotAccess/{uid}`, exact keys/types, server timestamp, payload ≤ 393,216
  UTF-8 bytes, revision 1 on create, exact +1 on update, different write ID,
  and an exact copy of the old current snapshot in `previous`. Client list and
  delete are denied. The API never accepts an admin credential.
- Firestore transactions read the current doc first and are retried by the SDK
  if another writer changes it. The callback is side-effect-free: repeat the
  same `writeId` and payload returns the committed revision, same ID with a
  different payload is rejected, a mismatched base revision throws a typed
  conflict. The document write replaces current and previous atomically; there
  is no client delete/recreate path.
- `payload` is text to Firestore and is validated/migrated by Godot's
  `SaveManager.parse` and `GameState.validate`. An unreadable current payload
  is blocked, never treated as an empty slot; if the previous copy validates,
  Cloud Saves offers **Restore previous cloud save**, which writes a newer
  revision. The game remains free to export a JSON backup at any time.
- The browser bridge implements `getDocFromServer`/`runTransaction` with
  `memoryLocalCache` (no Firestore offline write queue). Its own account cache
  is IndexedDB `hh-cloud-v1` under a Web Lock per UID. Pending checkpoints are
  written there before upload and retried with the same UUID/snapshot; the UI
  distinguishes **Synced to cloud**, **Saved on this device · waiting to sync**
  and **Not saved on this device · waiting to sync** when storage/locks are
  unavailable. The cache is read only after a verified cloud slot lookup; a
  fresh offline load cannot expose another account's cached progress.

## Player flow and recovery

- Guest play and JSON **Import Save File** / **Export save file** are unchanged.
  A signed-out JSON import is written only to the guest device store.
- Sign in with a passwordless email link. On an empty account, the Cloud Saves
  panel offers **Upload this device's save** when a valid guest save exists. If
  both a guest save and a cloud save exist, the panel shows both days and lets
  the player choose; the guest file is not deleted. A signed-in import offers
  **Replace cloud save** after showing the imported day and the cloud day.
- **Continue** on a fresh browser resolves the account slot before entering
  the hotel. If two devices edit, the losing writer enters a conflict state; the
  panel shows both days. **Use cloud save** re-reads the server so a second
  device update while the dialog is open asks again. **Keep this device's
  save** writes against the newer revision; a further competing update asks
  again. Choosing the cloud copy in a running room returns to the title, never
  hot-swaps the live map.
- **Sign out** warns if a device-only update is waiting; pending progress is
  tied to the original UID and is not uploaded to a different signed-in account.
- To delete a player's cloud data, run `tools/firebase_pilot.mjs delete <email>
  --project <id>` as the operator. Ask the player to export JSON first if they
  want a copy. The operator should confirm the UID in `status` and never paste
  email addresses or cloud payloads into logs or tickets.

## Release acceptance checklist

- [ ] `npm run test:firebase` passes on a fresh checkout (local emulators).
- [ ] `HH_HEADLESS=1 ./tests/run_all.sh` passes (rules 3739+, assets, maps).
- [ ] `npm run test:e2e:cloud` passes in Chromium and Firefox; WebKit/Safari
      passes in CI or on a Mac with `libicu74`/GStreamer dependencies.
- [ ] Ordinary `Web` and `Web Standalone` production builds fail
      `tests/e2e/no_debug.mjs`'s assertion if they expose `window.__hh`; the
      script passes against both.
- [ ] Hosted synthetic account completes email sign-in, explicit upload,
      fresh-storage Continue, conflict, signed-in import confirm/cancel,
      offline pending and clean sign-out.
- [ ] Production build has no emulator settings, rules are deployed, sender
      address/link domain deliver to both players, and the Spark usage screen
      shows no Blaze charge.
- [ ] Player data deletion and JSON export paths are explained in the pilot
      invitation; no real player save or address was used in tests.
