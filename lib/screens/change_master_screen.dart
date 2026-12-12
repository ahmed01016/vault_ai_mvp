import 'package:flutter/material.dart';

import '../app/l10n.dart';
import '../app/session.dart';
import '../app/theme.dart';
import '../services/security_analyzer.dart';
import '../widgets/ui.dart';

class ChangeMasterScreen extends StatefulWidget {
  const ChangeMasterScreen({super.key, required this.session});

  final Session session;

  @override
  State<ChangeMasterScreen> createState() => _ChangeMasterScreenState();
}

class _ChangeMasterScreenState extends State<ChangeMasterScreen> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  bool _o1 = true;
  bool _o2 = true;
  bool _o3 = true;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (_next.text.length < 10) {
      setState(() => _error = context.t('tooShort'));
      return;
    }
    if (_next.text != _confirm.text) {
      setState(() => _error = context.t('mismatch'));
      return;
    }
    if (VaultHealth.bucketOf(_next.text) < 1) {
      setState(() => _error = context.t('pickOneSet'));
      return;
    }

    setState(() => _busy = true);
    final ok = await widget.session.changeMaster(_current.text, _next.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      showSnack(context, context.t('changed'));
      Navigator.of(context).pop();
    } else {
      setState(() => _error = context.t('wrongPassword'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(context.t('changeMaster')),
      ),
      body: Container(
        decoration: BoxDecoration(gradient: p.screenGradient),
        child: SafeArea(
          top: false,
          child: Stack(
            children: [
              ListView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: p.surfaceAlt,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: p.stroke),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.autorenew_rounded, size: 18, color: p.primary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            context.t('reencryptNote'),
                            style: TextStyle(fontSize: 12, height: 1.5, color: p.textDim),
                          ),
                        ),
                      ],
                    ),
                  ),
                  FieldLabel(context.t('currentPassword')),
                  TextField(
                    controller: _current,
                    obscureText: _o1,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      hintText: '••••••••',
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _o1 = !_o1),
                        icon: Icon(
                          _o1 ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                          size: 20,
                          color: p.textDim,
                        ),
                      ),
                    ),
                  ),
                  FieldLabel(context.t('newPassword')),
                  TextField(
                    controller: _next,
                    obscureText: _o2,
                    onChanged: (_) => setState(() {}),
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      hintText: '••••••••',
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _o2 = !_o2),
                        icon: Icon(
                          _o2 ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                          size: 20,
                          color: p.textDim,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  StrengthBar(password: _next.text),
                  FieldLabel(context.t('confirmNew')),
                  TextField(
                    controller: _confirm,
                    obscureText: _o3,
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      hintText: '••••••••',
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _o3 = !_o3),
                        icon: Icon(
                          _o3 ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                          size: 20,
                          color: p.textDim,
                        ),
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    Text(_error!, style: TextStyle(fontSize: 12.5, color: p.danger)),
                  ],
                  const SizedBox(height: 26),
                  GradientButton(
                    label: context.t('changeBtn'),
                    icon: Icons.lock_reset_rounded,
                    busy: _busy,
                    onPressed: _busy ? null : _submit,
                  ),
                ],
              ),
              if (_busy) BusyOverlay(label: context.t('reencrypting')),
            ],
          ),
        ),
      ),
    );
  }
}
