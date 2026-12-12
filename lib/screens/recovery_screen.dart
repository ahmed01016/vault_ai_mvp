import 'package:flutter/material.dart';

import '../app/l10n.dart';
import '../app/session.dart';
import '../app/theme.dart';
import '../widgets/ui.dart';

/// Shown when the account-recovery link from the email lands back in the app.
/// It sets a new password for the cloud account only; the master password that
/// decrypts the vault is untouched.
class RecoveryScreen extends StatefulWidget {
  const RecoveryScreen({super.key, required this.session});

  final Session session;

  @override
  State<RecoveryScreen> createState() => _RecoveryScreenState();
}

class _RecoveryScreenState extends State<RecoveryScreen> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final password = _password.text;
    if (password.length < 8) {
      setState(() => _error = context.t('tooShort'));
      return;
    }
    if (password != _confirm.text) {
      setState(() => _error = context.t('mismatch'));
      return;
    }
    setState(() => _error = null);
    final ok = await widget.session.completeRecovery(password);
    if (!ok && mounted) {
      setState(() => _error = widget.session.authError ?? context.t('recoveryFailed'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final session = widget.session;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: p.screenGradient),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 40, 22, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 74,
                    height: 74,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: p.accentGradient,
                      boxShadow: p.glow(alpha: 0.4, blur: 30, y: 10),
                    ),
                    child: const Icon(Icons.password_rounded, color: Colors.white, size: 36),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  context.t('recoveryTitle'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: p.text),
                ),
                const SizedBox(height: 10),
                Text(
                  context.t('recoverySub'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, height: 1.6, color: p.textDim),
                ),
                const SizedBox(height: 22),
                FieldLabel(context.t('newAccountPassword')),
                TextField(
                  controller: _password,
                  obscureText: _obscure,
                  autofocus: true,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    hintText: '••••••••••',
                    prefixIcon: Icon(Icons.lock_outline_rounded, size: 20, color: p.textDim),
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(
                        _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                        size: 20,
                        color: p.textDim,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                FieldLabel(context.t('confirmPassword')),
                TextField(
                  controller: _confirm,
                  obscureText: _obscure,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(hintText: '••••••••••'),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  Text(_error!, style: TextStyle(fontSize: 12.5, color: p.danger)),
                ],
                const SizedBox(height: 24),
                GradientButton(
                  label: context.t('saveNewPassword'),
                  icon: Icons.check_rounded,
                  busy: session.busy,
                  onPressed: session.busy ? null : _submit,
                ),
                const SizedBox(height: 16),
                Text(
                  context.t('recoveryMasterNote'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11.5, height: 1.5, color: p.textDim),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
