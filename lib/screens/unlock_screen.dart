import 'package:flutter/material.dart';

import '../app/config.dart';
import '../app/l10n.dart';
import '../app/session.dart';
import '../app/theme.dart';
import '../widgets/ui.dart';
import 'auth_screen.dart';

class UnlockScreen extends StatefulWidget {
  const UnlockScreen({super.key, required this.session});

  final Session session;

  @override
  State<UnlockScreen> createState() => _UnlockScreenState();
}

class _UnlockScreenState extends State<UnlockScreen> {
  final _password = TextEditingController();
  final _focus = FocusNode();
  bool _obscure = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  @override
  void dispose() {
    _password.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _unlock() async {
    if (_password.text.isEmpty) return;
    setState(() => _error = null);
    final ok = await widget.session.unlock(_password.text);
    if (!ok && mounted) {
      setState(() => _error = context.t('wrongPassword'));
      _password.clear();
    }
  }

  void _showForgot() {
    final p = context.p;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.t('forgotPassword')),
        content: Text(context.t('forgotBody')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.t('close'), style: TextStyle(color: p.primary)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final session = widget.session;
    final lockNotice = session.lastLockReason == LockReason.auto
        ? context.t('lockedAuto')
        : (session.lastLockReason == LockReason.manual ? context.t('lockedManual') : null);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: p.screenGradient),
        child: SafeArea(
          child: Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: Icon(Icons.settings_outlined, color: p.textDim, size: 22),
                    ),
                    const SizedBox(height: 18),
                    Center(
                      child: Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: p.accentGradient,
                          boxShadow: p.glow(alpha: 0.35, blur: 26, y: 8),
                        ),
                        child: const Icon(Icons.shield_rounded, color: Colors.white, size: 32),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      context.t('welcomeTitle'),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 23, fontWeight: FontWeight.w700, color: p.text),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.t('welcomeSub'),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13.5, color: p.textDim),
                    ),
                    if (lockNotice != null) ...[
                      const SizedBox(height: 14),
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: p.surfaceAlt,
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(color: p.stroke),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.lock_clock_rounded, size: 15, color: p.textDim),
                              const SizedBox(width: 8),
                              Text(lockNotice, style: TextStyle(fontSize: 12, color: p.textDim)),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 30),
                    _BiometricButton(
                      onTap: () => showSnack(context, context.t('biometricWeb')),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.t('biometricWeb'),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11.5, height: 1.5, color: p.textDim),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(child: Divider(color: p.stroke)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            context.t('or'),
                            style: TextStyle(fontSize: 12, color: p.textDim),
                          ),
                        ),
                        Expanded(child: Divider(color: p.stroke)),
                      ],
                    ),
                    const SizedBox(height: 22),
                    TextField(
                      controller: _password,
                      focusNode: _focus,
                      obscureText: _obscure,
                      textInputAction: TextInputAction.go,
                      onSubmitted: (_) => _unlock(),
                      decoration: InputDecoration(
                        hintText: context.t('masterPassword'),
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
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Icon(Icons.error_outline_rounded, size: 16, color: p.danger),
                          const SizedBox(width: 8),
                          Text(_error!, style: TextStyle(fontSize: 12.5, color: p.danger)),
                        ],
                      ),
                    ],
                    const SizedBox(height: 22),
                    GradientButton(
                      label: context.t('openVault'),
                      icon: Icons.lock_open_rounded,
                      busy: session.busy,
                      onPressed: session.busy ? null : _unlock,
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(child: Divider(color: p.stroke)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            context.t('cloudAccount'),
                            style: TextStyle(fontSize: 12, color: p.textDim),
                          ),
                        ),
                        Expanded(child: Divider(color: p.stroke)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: SoftButton(
                            label: context.t('authSignUp'),
                            height: 44,
                            onPressed: () => showCloudAuthSheet(context, session, restore: true),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SoftButton(
                            label: context.t('authSignIn'),
                            height: 44,
                            onPressed: () => showCloudAuthSheet(context, session),
                          ),
                        ),
                      ],
                    ),
                    if (kPhoneSignInEnabled) ...[
                      const SizedBox(height: 10),
                      SoftButton(
                        label: context.t('authPhone'),
                        height: 44,
                        onPressed: () => showCloudAuthSheet(context, session, startPhone: true),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Text(
                      context.t('masterStaysLocal'),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11, height: 1.5, color: p.textDim),
                    ),
                    const SizedBox(height: 4),
                    Center(
                      child: TextButton(
                        onPressed: _showForgot,
                        child: Text(
                          context.t('forgotPassword'),
                          style: TextStyle(fontSize: 12.5, color: p.textDim),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (session.busy) BusyOverlay(label: context.t('deriving')),
            ],
          ),
        ),
      ),
    );
  }
}

/// Real biometric unlock is not wired up on the web build, so this control is
/// shown disabled with an explanation instead of pretending to work.
class _BiometricButton extends StatelessWidget {
  const _BiometricButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Column(
      children: [
        Container(
          width: 104,
          height: 104,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: p.stroke, width: 1.4),
            color: p.surfaceAlt.withValues(alpha: 0.6),
          ),
          child: Center(
            child: Icon(Icons.fingerprint_rounded, size: 46, color: p.textDim.withValues(alpha: 0.55)),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          context.t('useFaceId'),
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.textDim.withValues(alpha: 0.7)),
        ),
      ],
    );
  }
}
