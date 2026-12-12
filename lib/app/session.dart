import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthChangeEvent;

import '../models/password_entry.dart';
import '../services/app_settings.dart';
import '../services/cloud_sync.dart';
import '../services/backup_service.dart';
import '../services/kv_store.dart';
import '../services/kv_store_factory.dart';
import '../services/local_records.dart';
import '../services/security_analyzer.dart';
import '../services/vault_repository.dart';
import 'l10n.dart';

enum VaultStatus { booting, needsSetup, locked, unlocked }

enum LockReason { none, auto, manual }

enum RestoreMode { replace, merge }

enum SyncState { signedOut, pending, syncing, synced, failed }

class Session extends ChangeNotifier {
  Session({KeyValueStore? store})
      : _store = store ?? createKeyValueStore(),
        _backupSink = createBackupSink() {
    _repo = VaultRepository(_store);
  }

  final KeyValueStore _store;
  final BackupSink _backupSink;
  late final LocalRecords records = LocalRecords(_store);
  late final VaultRepository _repo;

  static const Duration idleLimit = Duration(minutes: 2);

  /// A network call that hangs must not leave the UI spinning: every cloud
  /// request gives up and reports a failure the screens can show.
  static const Duration netLimit = Duration(seconds: 25);

  AppSettings settings = AppSettings();
  VaultStatus status = VaultStatus.booting;
  VaultPresence presence = VaultPresence.none;
  UnlockedVault? _vault;
  LockReason lastLockReason = LockReason.none;
  String? lastError;
  bool busy = false;
  bool migrating = false;

  late final CloudSync cloud = CloudSync();
  SyncState syncState = SyncState.signedOut;
  DateTime? lastSyncedAt;
  String? syncError;
  bool remoteAvailable = false;
  String? authError;
  bool authAwaitingConfirmation = false;
  Timer? _pushTimer;

  Timer? _idleTimer;
  DateTime? _unlockedAt;

  List<PasswordEntry> get entries => _vault?.entries ?? const [];
  bool get isUnlocked => status == VaultStatus.unlocked;
  VaultHealth get health => VaultHealth.of(entries);
  int get iterations => _vault?.envelope.iterations ?? VaultEnvelopeDefaults.iterations;

  Future<void> boot() async {
    settings = await AppSettings.load(_store);
    unawaited(_bootCloud());
    await records.load();
    L10n.current.value = settings.lang;
    try {
      presence = await _repo.presence();
    } catch (_) {
      presence = VaultPresence.none;
    }
    // A vault from the previous build has no master password yet, so it needs
    // the setup screen (the migration runs when the password is created).
    migrating = presence == VaultPresence.legacy;
    status = presence == VaultPresence.current ? VaultStatus.locked : VaultStatus.needsSetup;
    notifyListeners();
  }

  Future<bool> createMaster(String password) async {
    busy = true;
    lastError = null;
    notifyListeners();
    try {
      _vault = await _repo.createVault(password);
      _touchSync();
      await records.addEvent('create');
      await records.touchDevice();
      status = VaultStatus.unlocked;
      presence = VaultPresence.current;
      migrating = false;
      lastLockReason = LockReason.none;
      _unlockedAt = DateTime.now();
      _startIdleTimer();
      busy = false;
      notifyListeners();
      return true;
    } catch (error) {
      busy = false;
      lastError = error is FormatException ? error.message : 'create';
      notifyListeners();
      return false;
    }
  }

  Future<bool> unlock(String password) async {
    busy = true;
    lastError = null;
    notifyListeners();
    try {
      _vault = await _repo.unlock(password);
      await records.addEvent('unlock');
      await records.touchDevice();
      status = VaultStatus.unlocked;
      lastLockReason = LockReason.none;
      _unlockedAt = DateTime.now();
      _startIdleTimer();
      busy = false;
      notifyListeners();
      return true;
    } catch (error) {
      busy = false;
      lastError = error is FormatException ? 'format' : 'password';
      notifyListeners();
      return false;
    }
  }

  void lock({LockReason reason = LockReason.manual}) {
    if (status != VaultStatus.unlocked) return;
    _idleTimer?.cancel();
    _idleTimer = null;
    _vault = null;
    status = VaultStatus.locked;
    lastLockReason = reason;
    records.addEvent('lock');
    notifyListeners();
  }

  /// Called on every pointer/key event while unlocked.
  void touch() {
    if (status != VaultStatus.unlocked) return;
    _startIdleTimer();
  }

  void _startIdleTimer() {
    _idleTimer?.cancel();
    _idleTimer = Timer(idleLimit, () => lock(reason: LockReason.auto));
  }

  Duration get idleRemaining {
    // Only used for the settings copy; the timer itself does the locking.
    return idleLimit;
  }

  Future<void> addEntry(PasswordEntry entry) async {
    final vault = _vault;
    if (vault == null) return;
    vault.entries.add(entry);
    await _repo.persist(vault);
    _touchSync();
    notifyListeners();
  }

  Future<void> updateEntry(PasswordEntry entry) async {
    final vault = _vault;
    if (vault == null) return;
    final index = vault.entries.indexWhere((e) => e.id == entry.id);
    if (index == -1) {
      vault.entries.add(entry);
    } else {
      vault.entries[index] = entry;
    }
    await _repo.persist(vault);
    _touchSync();
    notifyListeners();
  }

  Future<void> deleteEntry(String id) async {
    final vault = _vault;
    if (vault == null) return;
    vault.entries.removeWhere((e) => e.id == id);
    await _repo.persist(vault);
    _touchSync();
    notifyListeners();
  }

  PasswordEntry buildEntry({
    required String title,
    required String username,
    required String password,
    required String website,
    required String notes,
    required EntryCategory category,
    bool favorite = false,
  }) => _repo.newEntry(
    title: title,
    username: username,
    password: password,
    website: website,
    notes: notes,
    category: category,
    favorite: favorite,
  );

  Future<bool> changeMaster(String current, String next) async {
    final vault = _vault;
    if (vault == null) return false;
    busy = true;
    lastError = null;
    notifyListeners();
    try {
      // Prove the current password really opens the vault before re-encrypting.
      await _repo.unlock(current);
      _vault = await _repo.changePassword(vault, next);
      await records.addEvent('password');
      busy = false;
      notifyListeners();
      return true;
    } catch (error) {
      busy = false;
      lastError = 'password';
      notifyListeners();
      return false;
    }
  }

  Future<String> exportBackup() async {
    final vault = _vault;
    if (vault == null) throw StateError('Vault is locked');
    final stamp = DateTime.now()
        .toUtc()
        .toIso8601String()
        .replaceAll(':', '')
        .replaceAll('-', '')
        .split('.')
        .first;
    final fileName = 'vault-ai-backup-$stamp.json';
    final path = await _backupSink.save(fileName, _repo.exportPayload(vault));
    await records.markBackup();
    notifyListeners();
    return path;
  }

  Future<bool> restoreBackup(String raw, String password, RestoreMode mode) async {
    final vault = _vault;
    if (vault == null) return false;
    busy = true;
    lastError = null;
    notifyListeners();
    try {
      final backup = await _repo.openBackup(raw, password);
      if (mode == RestoreMode.replace) {
        vault.entries
          ..clear()
          ..addAll(backup.entries);
      } else {
        final existing = {for (final e in vault.entries) e.id};
        for (final entry in backup.entries) {
          if (existing.contains(entry.id)) continue;
          vault.entries.add(entry);
        }
      }
      await _repo.persist(vault);
      _touchSync();
      await records.addEvent('restore');
      busy = false;
      notifyListeners();
      return true;
    } catch (_) {
      busy = false;
      lastError = 'backup';
      notifyListeners();
      return false;
    }
  }

  Future<void> toggleFavorite(PasswordEntry entry) async {
    await updateEntry(entry.copyWith(favorite: !entry.favorite));
  }

  /// Saves the message locally and, when the network allows, into the
  /// Supabase contact_messages table. Returns whether the cloud copy landed.
  Future<bool> addContactMessage({
    required String name,
    required String contact,
    required String body,
  }) async {
    await records.addMessage(name: name, contact: contact, body: body);
    notifyListeners();
    try {
      await cloud.sendContactMessage(name: name, contact: contact, body: body);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> setLang(String lang) async {
    settings.lang = lang;
    L10n.current.value = lang;
    await settings.save(_store);
    notifyListeners();
  }

  Future<void> setTheme(ThemeMode mode) async {
    settings.themeMode = mode;
    await settings.save(_store);
    notifyListeners();
  }

  Future<void> markChecked() async {
    settings.lastCheck = DateTime.now();
    await settings.save(_store);
    notifyListeners();
  }

  Future<void> _bootCloud() async {
    // A recovery email comes back to the app with a one-time code (PKCE) or a
    // recovery token in the fragment. That link is the only one the app sends,
    // so landing with it means "set a new password for the cloud account".
    final landing = Uri.base;
    final recoveryLanding = landing.queryParameters.containsKey('code') ||
        landing.queryParameters['type'] == 'recovery' ||
        landing.fragment.contains('type=recovery');
    try {
      await cloud.init();
      await cloud.waitForSession();
      cloud.authChanges.listen((state) {
        if (state.event == AuthChangeEvent.passwordRecovery) {
          recoveryMode = true;
          notifyListeners();
        }
      });
      if (recoveryLanding) {
        recoveryMode = true;
      }
      if (cloud.signedIn) {
        // Do not claim a sync on boot: the local vault is pushed right after,
        // and the state only becomes "synced" when that push lands.
        syncState = SyncState.pending;
        if (presence == VaultPresence.none) {
          // A new device with a signed-in account: adopt the cloud copy so the
          // user unlocks it with the master password instead of creating a new
          // vault that would replace it.
          try {
            final remote = await cloud.pull().timeout(netLimit);
            if (remote != null &&
                await _repo.adoptRemoteEnvelope(remote.ciphertext)) {
              presence = VaultPresence.current;
              status = VaultStatus.locked;
              lastSyncedAt = remote.updatedAt;
              remoteAvailable = false;
            }
          } catch (_) {
            // Stay on the local state; the account card reports the failure.
          }
        }
        unawaited(syncNow());
      } else {
        syncState = SyncState.signedOut;
      }
    } catch (_) {
      syncState = SyncState.signedOut;
    }
    notifyListeners();
  }

  bool get cloudSignedIn => cloud.signedIn;

  /// True when the app was opened from an account-recovery email link.
  bool recoveryMode = false;

  Future<bool> completeRecovery(String password) async {
    busy = true;
    authError = null;
    notifyListeners();
    try {
      await cloud.updatePassword(password);
      recoveryMode = false;
      busy = false;
      syncState = SyncState.pending;
      notifyListeners();
      unawaited(syncNow());
      return true;
    } catch (error) {
      busy = false;
      authError = error.toString();
      notifyListeners();
      return false;
    }
  }
  String? get cloudEmail => cloud.email;

  void _touchSync() {
    if (!cloud.signedIn) return;
    syncState = SyncState.pending;
    notifyListeners();
    _pushTimer?.cancel();
    _pushTimer = Timer(const Duration(seconds: 2), () => unawaited(syncNow()));
  }

  Future<bool> cloudSignIn(String email, String password) async {
    busy = true;
    lastError = null;
    authError = null;
    authAwaitingConfirmation = false;
    notifyListeners();
    try {
      await cloud.signIn(email.trim(), password).timeout(netLimit);
      busy = false;
      // Never claim a sync that has not happened. Look at what the cloud
      // holds first: if a copy is already there, leave it alone and say so;
      // only push when the account has nothing stored yet.
      remoteAvailable = false;
      syncError = null;
      try {
        final remote = await cloud.pull().timeout(netLimit);
        if (remote != null) {
          lastSyncedAt = remote.updatedAt;
          remoteAvailable = true;
          syncState = SyncState.pending;
        } else {
          final vault = _vault;
          if (vault != null) {
            await cloud.push(_repo.exportPayload(vault)).timeout(netLimit);
            lastSyncedAt = DateTime.now();
            syncState = SyncState.synced;
          } else {
            lastSyncedAt = null;
            syncState = SyncState.pending;
          }
        }
      } catch (error) {
        syncState = SyncState.pending;
        syncError = error.toString();
      }
      notifyListeners();
      return true;
    } catch (error) {
      busy = false;
      lastError = 'auth';
      authError = error.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> cloudSignUp(String email, String password) async {
    busy = true;
    lastError = null;
    authError = null;
    authAwaitingConfirmation = false;
    notifyListeners();
    try {
      final signedInNow = await cloud.signUp(email.trim(), password);
      if (signedInNow) {
        syncState = SyncState.synced;
        lastSyncedAt = DateTime.now();
      } else {
        syncState = SyncState.signedOut;
        authAwaitingConfirmation = true;
      }
      busy = false;
      notifyListeners();
      return true;
    } catch (error) {
      busy = false;
      lastError = 'auth';
      authError = error.toString();
      notifyListeners();
      return false;
    }
  }

  /// Phone sign-in: the number only identifies the cloud account. The master
  /// password still decrypts the vault locally, exactly as it does with email.
  Future<bool> cloudSendPhoneOtp(String phone) async {
    busy = true;
    authError = null;
    notifyListeners();
    try {
      await cloud.sendPhoneOtp(phone.trim()).timeout(netLimit);
      busy = false;
      notifyListeners();
      return true;
    } catch (error) {
      busy = false;
      lastError = 'auth';
      authError = error.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> cloudVerifyPhoneOtp(String phone, String code) async {
    busy = true;
    authError = null;
    notifyListeners();
    try {
      await cloud.verifyPhoneOtp(phone.trim(), code.trim()).timeout(netLimit);
      busy = false;
      remoteAvailable = false;
      syncError = null;
      try {
        final remote = await cloud.pull().timeout(netLimit);
        if (remote != null) {
          lastSyncedAt = remote.updatedAt;
          remoteAvailable = true;
          syncState = SyncState.pending;
        } else {
          final vault = _vault;
          if (vault != null) {
            await cloud.push(_repo.exportPayload(vault)).timeout(netLimit);
            lastSyncedAt = DateTime.now();
            syncState = SyncState.synced;
          } else {
            lastSyncedAt = null;
            syncState = SyncState.pending;
          }
        }
      } catch (error) {
        syncState = SyncState.pending;
        syncError = error.toString();
      }
      notifyListeners();
      return true;
    } catch (error) {
      busy = false;
      lastError = 'auth';
      authError = error.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> cloudResetPassword(String email) async {
    try {
      await cloud.resetPassword(email.trim());
      return true;
    } catch (error) {
      authError = error.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> cloudSignOut() async {
    _pushTimer?.cancel();
    await cloud.signOut();
    syncState = SyncState.signedOut;
    lastSyncedAt = null;
    syncError = null;
    notifyListeners();
  }

  Future<void> syncNow() async {
    final vault = _vault;
    if (vault == null) return;
    if (!cloud.signedIn) {
      syncState = SyncState.signedOut;
      notifyListeners();
      return;
    }
    syncState = SyncState.syncing;
    notifyListeners();
    try {
      await cloud.push(_repo.exportPayload(vault)).timeout(netLimit);
      lastSyncedAt = DateTime.now();
      remoteAvailable = false;
      syncState = SyncState.synced;
      syncError = null;
    } catch (error) {
      syncState = SyncState.failed;
      syncError = error.toString();
    }
    notifyListeners();
  }

  /// Replaces the local vault with the encrypted copy from the cloud. The copy
  /// is opened with the master password, so the password never leaves here.
  Future<bool> restoreFromCloud(String password) async {
    busy = true;
    lastError = null;
    notifyListeners();
    try {
      final blob = await cloud.pull().timeout(netLimit);
      if (blob == null) {
        busy = false;
        lastError = 'cloudEmpty';
        notifyListeners();
        return false;
      }
      final restored = await _repo.openBackup(blob.ciphertext, password);
      await _repo.persist(restored);
      _vault = restored;
      status = VaultStatus.unlocked;
      presence = VaultPresence.current;
      migrating = false;
      _unlockedAt = DateTime.now();
      _startIdleTimer();
      await records.addEvent('restore');
      lastSyncedAt = blob.updatedAt;
      remoteAvailable = false;
      syncState = SyncState.synced;
      busy = false;
      notifyListeners();
      return true;
    } catch (error) {
      busy = false;
      lastError = 'password';
      notifyListeners();
      return false;
    }
  }

  int get daysSinceCheck {
    final last = settings.lastCheck;
    if (last == null) return -1;
    return DateTime.now().difference(last).inDays;
  }

  DateTime? get unlockedAt => _unlockedAt;

  @override
  void dispose() {
    _idleTimer?.cancel();
    super.dispose();
  }
}

/// Iteration count shown in the UI before a vault exists.
class VaultEnvelopeDefaults {
  static const int iterations = 300000;
}
