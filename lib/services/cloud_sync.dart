import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Talks to the Supabase project.
///
/// Only ciphertext leaves the device: the vault is encrypted on the device with
/// the master password before it is pushed, and the master password itself is
/// never sent anywhere.
class CloudSync {
  static const String projectUrl = 'https://xoszrishucpiqrkdkyhm.supabase.co';
  static const String publishableKey =
      'sb_publishable_4d8piNnfCv6jfdw91AYAsQ_PnQMk0gf';

  bool _ready = false;

  bool get ready => _ready;
  SupabaseClient get client => Supabase.instance.client;
  User? get user => _ready ? client.auth.currentUser : null;
  bool get signedIn => user != null;
  String? get email => user?.email;

  Future<void> init() async {
    if (_ready) return;
    await Supabase.initialize(url: projectUrl, anonKey: publishableKey);
    _ready = true;
  }

  /// Waits briefly for a persisted session to come back on boot. Without
  /// this, a device that is still signed in can look signed out for a moment
  /// and the app offers to create a new vault over the cloud copy.
  Future<void> waitForSession([
    Duration limit = const Duration(seconds: 8),
  ]) async {
    if (!_ready) return;
    if (client.auth.currentSession != null) return;
    try {
      await client.auth.onAuthStateChange
          .firstWhere((state) => state.session != null)
          .timeout(limit);
    } catch (_) {
      // No restored session inside the window: treat the device as signed out.
    }
  }

  /// Returns true when the account was created and signed in, false when
  /// Supabase wants the email confirmed first.
  Future<bool> signUp(String email, String password) async {
    await init();
    final response = await client.auth.signUp(email: email, password: password);
    return response.session != null;
  }

  Future<void> signIn(String email, String password) async {
    await init();
    await client.auth.signInWithPassword(email: email, password: password);
  }

  /// Sends a one-time code to [phone] in E.164 form (+20...). Needs the
  /// Supabase Phone provider plus a working SMS sender, so this stays behind
  /// kPhoneSignInEnabled until one exists.
  Future<void> sendPhoneOtp(String phone) async {
    await init();
    await client.auth.signInWithOtp(phone: phone);
  }

  /// Checks the one-time code and signs the device in when it matches.
  Future<void> verifyPhoneOtp(String phone, String token) async {
    await init();
    await client.auth.verifyOTP(phone: phone, token: token, type: OtpType.sms);
  }

  Future<void> signOut() async {
    if (!_ready) return;
    await client.auth.signOut();
  }

  Future<void> resetPassword(String email) async {
    await init();
    await client.auth.resetPasswordForEmail(
      email,
      redirectTo: 'https://ahmed01016.github.io/vault_ai_mvp/',
    );
  }

  /// Sets a new password for the signed-in cloud account (used by the
  /// recovery link flow). The vault master password is not involved.
  Future<void> updatePassword(String password) async {
    await init();
    await client.auth.updateUser(UserAttributes(password: password));
  }

  Stream<AuthState> get authChanges {
    return client.auth.onAuthStateChange;
  }

  Future<RemoteBlob?> pull() async {
    await init();
    final id = user?.id;
    if (id == null) return null;
    final rows = await client
        .from('vault_blobs')
        .select('ciphertext, updated_at')
        .eq('user_id', id)
        .order('updated_at', ascending: false)
        .limit(1);
    if (rows.isEmpty) return null;
    final row = rows.first;
    return RemoteBlob(
      row['ciphertext'] as String,
      DateTime.tryParse(row['updated_at']?.toString() ?? '')?.toLocal(),
    );
  }

  Future<void> push(String ciphertext) async {
    await init();
    final id = user?.id;
    if (id == null) throw StateError('not-signed-in');
    // One row per account. Upserting without a conflict target would insert a
    // fresh row each time and leave the old ciphertext as the newest-looking
    // one, so update the existing row when there is one.
    final existing = await client
        .from('vault_blobs')
        .select('user_id')
        .eq('user_id', id)
        .limit(1);
    final row = {
      'ciphertext': ciphertext,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    if (existing.isEmpty) {
      await client.from('vault_blobs').insert({'user_id': id, ...row});
    } else {
      await client.from('vault_blobs').update(row).eq('user_id', id);
    }
  }

  Future<void> sendContactMessage({
    required String name,
    required String contact,
    required String body,
  }) async {
    await init();
    await client.from('contact_messages').insert({
      'name': name,
      'contact': contact,
      'message': body,
    });
  }
}

class RemoteBlob {
  const RemoteBlob(this.ciphertext, this.updatedAt);

  final String ciphertext;
  final DateTime? updatedAt;
}
