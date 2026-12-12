import 'package:flutter/material.dart';

import '../app/config.dart';
import '../app/l10n.dart';
import '../app/session.dart';
import '../app/theme.dart';
import '../services/security_analyzer.dart';
import '../widgets/ui.dart';
import 'auth_screen.dart';

class CreateMasterScreen extends StatefulWidget {
  const CreateMasterScreen({super.key, required this.session});

  final Session session;

  @override
  State<CreateMasterScreen> createState() => _CreateMasterScreenState();
}

class _CreateMasterScreenState extends State<CreateMasterScreen> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;
  bool _obscureConfirm = true;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final password = _password.text;
    final confirm = _confirm.text;
    setState(() => _error = null);

    if (password.length < 10) {
      setState(() => _error = context.t('tooShort'));
      return;
    }
    if (password != confirm) {
      setState(() => _error = context.t('mismatch'));
      return;
    }
    if (VaultHealth.bucketOf(password) < 1) {
      setState(() => _error = context.t('pickOneSet'));
      return;
    }

    final ok = await widget.session.createMaster(password);
    if (!ok && mounted) {
      setState(() => _error = context.t('error'));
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
          child: Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 36, 22, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: p.accentGradient,
                          boxShadow: p.glow(alpha: 0.4, blur: 32, y: 10),
                        ),
                        child: const Icon(Icons.shield_rounded, color: Colors.white, size: 40),
                      ),
                    ),
                    const SizedBox(height: 26),
                    Text(
                      context.t('createTitle'),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: p.text),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      context.t('createSub'),
                      style: TextStyle(fontSize: 13.5, height: 1.6, color: p.textDim),
                    ),
                    if (session.migrating) ...[
                      const SizedBox(height: 18),
                      GlassCard(
                        padding: const EdgeInsets.all(14),
                        borderColor: p.success.withValues(alpha: 0.35),
                        child: Row(
                          children: [
                            Icon(Icons.move_to_inbox_rounded, color: p.success, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                context.t('migrateNotice'),
                                style: TextStyle(fontSize: 12.5, height: 1.5, color: p.text),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    FieldLabel(context.t('masterPassword')),
                    TextField(
                      controller: _password,
                      obscureText: _obscure,
                      autofocus: true,
                      onChanged: (_) => setState(() {}),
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
                    StrengthBar(password: _password.text),
                    FieldLabel(context.t('confirmPassword')),
                    TextField(
                      controller: _confirm,
                      obscureText: _obscureConfirm,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        hintText: '••••••••••',
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                          icon: Icon(
                            _obscureConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                            size: 20,
                            color: p.textDim,
                          ),
                        ),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        _error!,
                        style: TextStyle(fontSize: 12.5, color: p.danger),
                      ),
                    ],
                    const SizedBox(height: 26),
                    GradientButton(
                      label: context.t('createVault'),
                      icon: Icons.lock_rounded,
                      busy: session.busy,
                      onPressed: session.busy ? null : _submit,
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
                    Text(
                      context.t('cloudRestoreHint2'),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11.5, height: 1.5, color: p.textDim),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: SoftButton(
                            label: context.t('authSignIn'),
                            height: 44,
                            onPressed: () => showCloudAuthSheet(context, session, restore: true),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SoftButton(
                            label: context.t('authSignUp'),
                            height: 44,
                            onPressed: () => showCloudAuthSheet(context, session, restore: true),
                          ),
                        ),
                      ],
                    ),
                    if (kPhoneSignInEnabled) ...[
                      const SizedBox(height: 10),
                      SoftButton(
                        label: context.t('authPhone'),
                        height: 44,
                        onPressed: () =>
                            showCloudAuthSheet(context, session, restore: true, startPhone: true),
                      ),
                    ],
                    const SizedBox(height: 18),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline_rounded, size: 16, color: p.textDim),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            context.t('forgotBody'),
                            style: TextStyle(fontSize: 11.5, height: 1.6, color: p.textDim),
                          ),
                        ),
                      ],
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
