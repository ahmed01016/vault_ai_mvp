# Vault AI

Offline-first password manager built with Flutter. Runs as a web app (and compiles
for Android/iOS from the same code). No server, no account, no network calls: the
vault is a single encrypted envelope stored in the browser's `localStorage`
(a file in the app support directory on mobile).

Live web build: https://ahmed01016.github.io/vault_ai_mvp/

## Security design

- **Master password only.** The password is never stored, hashed or sent anywhere.
- **Key derivation:** PBKDF2-HMAC-SHA256, 300,000 iterations, 16-byte random salt
  per vault. On the web the KDF runs through the browser's WebCrypto
  (`BrowserPbkdf2` from `package:cryptography`); on mobile the same parameters run
  through the pure-Dart implementation. Same parameters, same key.
- **Encryption:** AES-256-GCM (`package:cryptography`).
- **Two keys.** The master password derives a key-encryption key (KEK). The KEK
  wraps a random 32-byte data key (DEK); the entries are encrypted under the DEK.
  Each blob uses its own nonce and a distinct AAD string
  (`vault-ai:verifier:v2`, `vault-ai:dek:v2`, `vault-ai:data:v2`) so the blobs
  cannot be swapped for one another.
- **Stored on disk:** salt, iteration count, a verifier blob (a fixed string
  encrypted under the KEK, used to tell a wrong password from a corrupt file),
  the wrapped DEK, and the encrypted payload. No password, no key.
- **Changing the master password** generates a new salt, a new KEK and a **new
  data key**, then re-encrypts the whole vault. It is not a hash swap.
- **Migration from v1.** The previous build stored an AES-GCM blob with a data key
  kept by `flutter_secure_storage` and had no master password. On first run the
  app detects that vault, reads the old data key, and wraps it under the new
  master key, so existing entries survive. The old key and blob are deleted after
  the migration.
- **Auto-lock** after 2 minutes idle, immediately when the tab is hidden, and a
  manual lock button. Locking clears the data key and entries from memory and
  closes any open sub-screen.
- **Clipboard** copies clear after 30 seconds.
- **Backups** are the same encrypted envelope: a file the user can store anywhere
  and restore later with the master password. Restore can replace or merge.

Not audited. Do not use it as the only copy of a critical password.

## Screens

1. Splash.
2. Create master password (first run only) with a strength meter and confirmation.
3. Unlock on every cold start, with an honest note that biometrics are not
   available in the browser.
4. Dashboard: security score, account/weak/last-check tiles, quick tools, recents.
5. Vault: search, category chips, account rows with site icons, add/edit/delete.
6. Account form: name, username, password (reveal + generate), website, category,
   notes.
7. Generator: length slider, character-set toggles, passphrase mode, copy with
   auto-clear.
8. Security assistant: local weak/reused analysis with a score gauge.
9. Settings: change master password, backup and restore, theme, language
   (Arabic/English with full RTL), lock.
10. Backup screen: encrypted export and restore (replace or merge).

## Development

```bash
flutter pub get
flutter run -d chrome
flutter build web --release --base-href /vault_ai_mvp/
```

The web bundle is published from the `gh-pages` branch.

## Layout

```
lib/
  main.dart              app root, lifecycle locking, route cleanup on lock
  app/theme.dart         dark/light palette, glass cards, gradients
  app/l10n.dart          Arabic + English strings
  app/session.dart       vault state: lock/unlock, entries, settings, idle timer
  crypto/vault_crypto.dart  PBKDF2 + AES-GCM envelope
  models/                password entry model
  services/              storage, repository, generator, analyzer, backups
  screens/               splash, setup, unlock, shell, home, vault, form,
                         generator, security, settings, backup, change password
  widgets/               shared UI pieces
```
