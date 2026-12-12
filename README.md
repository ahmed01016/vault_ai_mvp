# Vault AI — Offline-first MVP starter

This is a Flutter source starter for Android and iOS. It is not a signed/installable app yet.

## What is included
- Local password generator using `Random.secure()`
- Local password strength heuristics (not a trained AI model)
- AES-256-GCM encryption service
- Secure-storage key bootstrap
- Minimal dashboard and local encrypted vault file

## Build requirements
Install Flutter SDK and Xcode (for iOS builds) or Android Studio (for Android builds).
Run:
```bash
flutter create .
flutter pub get
flutter run
```

## Security status — important
This is a development starter, NOT audited and NOT ready for real credentials.
Before real use, implement:
- Master-password-based key derivation (Argon2id or an audited equivalent), key wrapping and recovery design.
- Authentication gate before vault decryption; biometric authentication must protect access to a key, not replace the master secret.
- Atomic writes, schema/version migration, secure backup/export and recovery.
- Clipboard clearing, screenshot/app-switcher privacy, memory handling, brute-force throttling.
- iOS Keychain and Android Keystore configuration review.
- Independent security review and platform testing.

The local heuristic analyser does not send passwords anywhere. Online AI must never receive plaintext passwords, usernames, vault keys, or decrypted vault data.

## Web build
`flutter create . --platforms=web` once, then:
```bash
flutter build web --release --base-href /vault_ai_mvp/
```
The built app is hosted on GitHub Pages from the `gh-pages` branch:
https://ahmed01016.github.io/vault_ai_mvp/

The vault payload is the same AES-256-GCM envelope on every platform; only the
storage backend differs (a file via `path_provider` on mobile, `localStorage` on
web, selected by a conditional import in `lib/services/vault_storage_factory.dart`).
