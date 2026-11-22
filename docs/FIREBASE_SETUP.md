  Firebase Setup & Run Guide (Spark Free Plan)

The KJV Bible App defaults to **Live Firebase Mode** (`BACKEND=firebase`) on the **Spark Free Plan** (`$0/month`), while keeping an offline/dev **Mock Mode** (`BACKEND=mock`, OTP `'123456'`) toggleable for fast single-emulator testing.

---

## 1. Provisioned Cloud Resources (`kjv-bible-app-vitech`)

- **Firebase Project:** `kjv-bible-app-vitech` (Project Number `1001729803691`, Display Name `"KJV Bible App"`)
- **Android App:** `com.example.bible_app` (`1:1001729803691:android:3288abe900f83526c3beee`) configured via [android/app/google-services.json](../android/app/google-services.json) and [lib/firebase_options.dart](../lib/firebase_options.dart)
- **Cloud Firestore:** `(default)` Native / Standard Edition (`nam5`), governed by [firestore.rules](../firestore.rules) and [firestore.indexes.json](../firestore.indexes.json)
- **Firebase Auth:** Email/Password provider enabled via [firebase.json](../firebase.json)

### Security & Privacy Isolation (`firestore.rules`)
- `users/{uid}` — Private owner-only document containing PII (`email`, `phone`).
- `public_profiles/{uid}` — Authenticated-readable directory with **no PII** (`uid`, `displayName`, `bio`).
- `users/{uid}/notes/{noteId}` — Strictly owner-only synced study notes with structured `VerseAnchor` maps.
- `shared_note_packs/{code}` — Exact-code `get` allowed for signed-in users; `list` queries restricted to `ownerId == auth.uid || isPublic == true` (Rule 5).

---

## 2. Running in Live Firebase Mode vs. Mock Dev Mode

### Live Firebase Mode (Default)
```powershell
flutter run
```
- **Registration:** Creates user with Email + Password and sends a Firebase Email Verification Link. After clicking the link in your inbox, tap **I've Verified — Continue** to migrate guest notes and sync to Firestore.
- **Password Reset:** Sends a Firebase Password Reset Link email.
- **Note on SMS OTP:** Live SMS OTP requires Firebase Blaze billing and is intentionally disabled in live Spark mode.

### Offline / Emulator Dev Mock Mode (`OTP: 123456`)
```powershell
flutter run --dart-define=BACKEND=mock
```
- Uses `MockAuthRepository` (both Email OTP and SMS OTP with code `'123456'`) and local persistent Drift mock cloud tables (`MockCloudNotes`, `MockSharedPacks`, `MockProfiles`) with zero network dependency.

---

## 3. Re-deploying Firestore Rules & Indexes

```powershell
npx -y firebase-tools@latest deploy --only firestore --project kjv-bible-app-vitech
```
