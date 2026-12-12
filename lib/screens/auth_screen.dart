import 'package:flutter/material.dart';

import '../app/config.dart';
import '../app/l10n.dart';
import '../app/session.dart';
import '../app/theme.dart';
import '../widgets/ui.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.session});

  final Session session;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _showPassword = false;
  String? _note;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  bool _valid() {
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _note = context.t('authMissing'));
      return false;
    }
    return true;
  }

  Future<void> _run(Future<bool> Function() action) async {
    if (!_valid()) return;
    setState(() => _note = null);
    final ok = await action();
    if (!mounted) return;
    if (!ok) {
      setState(() => _note = widget.session.authError ?? context.t('authFailed'));
      return;
    }
    if (widget.session.authAwaitingConfirmation) {
      setState(() => _note = context.t('authConfirm'));
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: p.screenGradient),
        child: SafeArea(
          child: AnimatedBuilder(
            animation: widget.session,
            builder: (context, _) {
              final busy = widget.session.busy;
              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(Icons.arrow_back_rounded, size: 22, color: p.text),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        context.t('authTitle'),
                        style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: p.text),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GlassCard(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Icon(Icons.shield_outlined, size: 18, color: p.primary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            context.t('authIntro'),
                            style: TextStyle(fontSize: 11.5, height: 1.55, color: p.textDim),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(context.t('authEmail'), style: TextStyle(fontSize: 12, color: p.textDim)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(hintText: 'name@mail.com'),
                  ),
                  const SizedBox(height: 14),
                  Text(context.t('authPassword'), style: TextStyle(fontSize: 12, color: p.textDim)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _password,
                    obscureText: !_showPassword,
                    textDirection: TextDirection.ltr,
                    decoration: InputDecoration(
                      hintText: '••••••••',
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _showPassword = !_showPassword),
                        icon: Icon(
                          _showPassword ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                          size: 20,
                          color: p.textDim,
                        ),
                      ),
                    ),
                  ),
                  if (_note != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _note!,
                      style: TextStyle(fontSize: 11.5, height: 1.5, color: p.warn),
                    ),
                  ],
                  const SizedBox(height: 18),
                  GradientButton(
                    label: context.t('authSignIn'),
                    busy: busy,
                    onPressed: () => _run(() => widget.session.cloudSignIn(_email.text, _password.text)),
                  ),
                  const SizedBox(height: 10),
                  SoftButton(
                    label: context.t('authSignUp'),
                    onPressed: () => _run(() => widget.session.cloudSignUp(_email.text, _password.text)),
                  ),
                  const SizedBox(height: 10),
                  SoftButton(
                    label: context.t('authReset'),
                    onPressed: () async {
                      if (_email.text.trim().isEmpty) {
                        setState(() => _note = context.t('authMissing'));
                        return;
                      }
                      final ok = await widget.session.cloudResetPassword(_email.text);
                      if (!mounted) return;
                      setState(() => _note = ok ? context.t('authResetSent') : context.t('authFailed'));
                    },
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet with the cloud-account form. Used from the lock screen and the
/// first-run screen so signing in never hides behind the master password.
Future<void> showCloudAuthSheet(
  BuildContext context,
  Session session, {
  bool restore = false,
  bool startPhone = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _CloudAuthSheet(
      session: session,
      restore: restore,
      startPhone: startPhone,
    ),
  );
}

class _CloudAuthSheet extends StatefulWidget {
  const _CloudAuthSheet({
    required this.session,
    required this.restore,
    this.startPhone = false,
  });

  final Session session;
  final bool restore;
  final bool startPhone;

  @override
  State<_CloudAuthSheet> createState() => _CloudAuthSheetState();
}

class _CloudAuthSheetState extends State<_CloudAuthSheet> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _master = TextEditingController();
  final _phone = TextEditingController(text: '+20');
  final _code = TextEditingController();
  String? _note;
  bool _askMaster = false;
  bool _busy = false;
  bool _phoneMode = false;
  bool _codeSent = false;

  @override
  void initState() {
    super.initState();
    _phoneMode = kPhoneSignInEnabled && widget.startPhone;
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _master.dispose();
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  bool _valid() {
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _note = context.t('authMissing'));
      return false;
    }
    return true;
  }

  Future<void> _run(Future<bool> Function() action) async {
    if (!_valid()) return;
    setState(() {
      _note = null;
      _busy = true;
    });
    final ok = await action();
    if (!mounted) return;
    setState(() => _busy = false);
    final session = widget.session;
    if (!ok) {
      setState(() => _note = session.authError ?? context.t('authFailed'));
      return;
    }
    if (session.authAwaitingConfirmation) {
      setState(() => _note = context.t('authConfirm'));
      return;
    }
    if (!session.cloudSignedIn) {
      setState(() => _note = context.t('authFailed'));
      return;
    }
    if (widget.restore) {
      setState(() {
        _askMaster = true;
        _note = null;
      });
      return;
    }
    Navigator.of(context).pop();
  }

  String get _e164 => _phone.text.replaceAll(' ', '').replaceAll('-', '').trim();

  Future<void> _sendPhoneCode() async {
    final phone = _e164;
    if (!phone.startsWith('+') || phone.length < 9) {
      setState(() => _note = context.t('phoneInvalid'));
      return;
    }
    setState(() {
      _note = null;
      _busy = true;
    });
    final ok = await widget.session.cloudSendPhoneOtp(phone);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _codeSent = ok;
      _note = ok ? context.t('phoneCodeSent') : (widget.session.authError ?? context.t('authFailed'));
    });
  }

  Future<void> _verifyPhoneCode() async {
    if (_code.text.trim().length < 4) {
      setState(() => _note = context.t('authMissing'));
      return;
    }
    setState(() {
      _note = null;
      _busy = true;
    });
    final ok = await widget.session.cloudVerifyPhoneOtp(_e164, _code.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) {
      setState(() => _note = widget.session.authError ?? context.t('authFailed'));
      return;
    }
    if (widget.restore) {
      setState(() {
        _askMaster = true;
        _note = null;
      });
      return;
    }
    Navigator.of(context).pop();
  }

  Future<void> _doRestore() async {
    if (_master.text.isEmpty) {
      setState(() => _note = context.t('authMissing'));
      return;
    }
    setState(() {
      _busy = true;
      _note = null;
    });
    final ok = await widget.session.restoreFromCloud(_master.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) {
      setState(() => _note = context.t('wrongPassword'));
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    // The app runs in the browser, where there is no real on-screen keyboard.
    // Padding the sheet by viewInsets.bottom left its lower half painted but
    // untappable, so the sheet is laid out against the full screen instead and
    // scrolls internally when it needs to.
    return Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: p.stroke),
        ),
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          22 + MediaQuery.of(context).padding.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.stroke,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(Icons.cloud_rounded, size: 20, color: p.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      context.t('authTitle'),
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: p.text),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, size: 20, color: p.textDim),
                  ),
                ],
              ),
              Text(
                context.t('authIntro'),
                style: TextStyle(fontSize: 11.5, height: 1.55, color: p.textDim),
              ),
              const SizedBox(height: 16),
              if (!_askMaster && _phoneMode) ...[
                Text(context.t('authPhoneHint'), style: TextStyle(fontSize: 12, color: p.textDim)),
                const SizedBox(height: 6),
                TextField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(hintText: '+201000000001'),
                ),
                if (_codeSent) ...[
                  const SizedBox(height: 12),
                  Text(context.t('authCode'), style: TextStyle(fontSize: 12, color: p.textDim)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _code,
                    keyboardType: TextInputType.number,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(hintText: '123456'),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  context.t('phoneMasterNote'),
                  style: TextStyle(fontSize: 11, height: 1.5, color: p.textDim),
                ),
              ] else if (!_askMaster) ...[
                Text(context.t('authEmail'), style: TextStyle(fontSize: 12, color: p.textDim)),
                const SizedBox(height: 6),
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(hintText: 'name@mail.com'),
                ),
                const SizedBox(height: 12),
                Text(context.t('authPassword'), style: TextStyle(fontSize: 12, color: p.textDim)),
                const SizedBox(height: 6),
                TextField(
                  controller: _password,
                  obscureText: true,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(hintText: '••••••••'),
                ),
              ] else ...[
                Text(
                  context.t('restoreAskMaster'),
                  style: TextStyle(fontSize: 12, height: 1.5, color: p.text),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _master,
                  obscureText: true,
                  autofocus: true,
                  decoration: InputDecoration(hintText: context.t('masterPassword')),
                ),
              ],
              if (_note != null) ...[
                const SizedBox(height: 12),
                Text(_note!, style: TextStyle(fontSize: 11.5, height: 1.5, color: p.warn)),
              ],
              const SizedBox(height: 16),
              if (!_askMaster && _phoneMode) ...[
                GradientButton(
                  label: _codeSent ? context.t('authVerify') : context.t('authSendCode'),
                  icon: Icons.sms_outlined,
                  busy: _busy,
                  onPressed: _busy ? null : (_codeSent ? _verifyPhoneCode : _sendPhoneCode),
                ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                            _phoneMode = false;
                            _codeSent = false;
                            _note = null;
                          }),
                  child: Text(
                    context.t('authBackToEmail'),
                    style: TextStyle(fontSize: 12.5, color: p.textDim),
                  ),
                ),
              ] else if (!_askMaster) ...[
                GradientButton(
                  label: context.t('authSignIn'),
                  busy: _busy,
                  onPressed: _busy ? null : () => _run(() => widget.session.cloudSignIn(_email.text, _password.text)),
                ),
                const SizedBox(height: 10),
                SoftButton(
                  label: context.t('authSignUp'),
                  height: 46,
                  onPressed: _busy ? null : () => _run(() => widget.session.cloudSignUp(_email.text, _password.text)),
                ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () async {
                          if (_email.text.trim().isEmpty) {
                            setState(() => _note = context.t('authMissing'));
                            return;
                          }
                          final ok = await widget.session.cloudResetPassword(_email.text);
                          if (!mounted) return;
                          setState(() => _note = ok ? context.t('authResetSent') : context.t('authFailed'));
                        },
                  child: Text(
                    context.t('authReset'),
                    style: TextStyle(fontSize: 12.5, color: p.textDim),
                  ),
                ),
                if (kPhoneSignInEnabled)
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() {
                              _phoneMode = true;
                              _codeSent = false;
                              _note = null;
                            }),
                    child: Text(
                      context.t('authPhone'),
                      style: TextStyle(fontSize: 12.5, color: p.primary),
                    ),
                  ),
              ] else
                GradientButton(
                  label: context.t('cloudRestore'),
                  icon: Icons.cloud_download_rounded,
                  busy: _busy,
                  onPressed: _busy ? null : _doRestore,
                ),
            ],
          ),
        ),
    );
  }
}
