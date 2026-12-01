# Release process

## 1. Keystore durability (do this once — highest priority)

The Play Store ties updates to the **upload key** in
`android/app/upload-keystore.jks`. If that file is lost you cannot ship
updates to existing installs (you would have to request a key reset from
Google). It currently exists only on this machine, so back it up now:

1. **Password manager / secrets manager** (1Password, Bitwarden, Dashlane,
   or a proper secret store such as AWS Secrets Manager / GCP Secret Manager
   if you have one): store the `.jks` file as an attachment plus the
   `storePassword`, `keyPassword` and `keyAlias` values from
   `android/key.properties`.
2. **Encrypted off-machine copy**: e.g. an encrypted archive in a private
   cloud drive — never a plain file in Drive/Dropbox/email.
3. **Record the fingerprint** so you can verify any future copy is the real
   key:

   ```sh
   keytool -list -v -keystore android/app/upload-keystore.jks -alias upload
   ```

   Save the SHA-1/SHA-256 lines somewhere safe (a password note is fine).

### Play App Signing (recommended)

When creating the app in Google Play Console, enroll in **Play App Signing**:
you upload the current key once and Google manages the app-signing key.
From then on losing the upload key is recoverable — Play Console lets you
request a new upload key. Store the new upload key it issues in the same
secure backup locations as above.

### CI

If you later add CI (recommended), inject the keystore as a secret, not as a
repo file:

- `KEYSTORE_BASE64` → decoded to `android/app/upload-keystore.jks`
- `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD` → written to
  `android/key.properties` at build time

Both files are gitignored and must stay that way.

## 2. Build a release

```sh
scripts/build_release.sh          # analyze + test + obfuscated AAB
scripts/build_release.sh --apk    # additionally build an APK
```

What the script enforces/does:

- `flutter analyze` and `flutter test` must pass before packaging.
- Builds with `--obfuscate --split-debug-info=build/symbols/<version>` so the
  shipped Dart code is stripped of symbols (archive that folder — it is what
  makes Crashlytics traces readable).
- Gradle uses R8 `minifyEnabled` + `shrinkResources`
  (`android/app/build.gradle.kts`) so resources and unused classes are
  removed from the artifact.
- The build **fails** if `android/key.properties` /
  `upload-keystore.jks` is missing — a debug-signed release can never be
  produced by accident. For a deliberate local smoke test without the
  keystore:

  ```sh
  ALLOW_DEBUG_SIGNING=true flutter build apk --release
  # or: touch android/allow-debug-signing   (gitignored, persistent)
  ```

## 3. Upload

1. Play Console → your app → **Testing → Internal testing** → create a
   release → upload `build/app/outputs/bundle/release/app-release.aab`.
2. Verify the upload key fingerprint matches what you recorded in step 1
   (Play Console shows it under **Setup → App integrity**).
3. Promote to production only after a smoke test on a real device.

## 4. Crashlytics symbols

Keep `build/symbols/<version>` with the release records. Upload when needed:

```sh
firebase crashlytics:symbols:upload --app=<Firebase app id> build/symbols/<version>
```
