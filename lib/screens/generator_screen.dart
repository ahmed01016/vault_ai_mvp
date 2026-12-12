import 'package:flutter/material.dart';

import '../app/l10n.dart';
import '../app/session.dart';
import '../app/theme.dart';
import '../services/clipboard_service.dart';
import '../services/password_generator.dart';
import '../widgets/ui.dart';
import 'entry_form_screen.dart';

class GeneratorScreen extends StatefulWidget {
  const GeneratorScreen({super.key, required this.session});

  final Session session;

  @override
  State<GeneratorScreen> createState() => _GeneratorScreenState();
}

class _GeneratorScreenState extends State<GeneratorScreen> {
  double _length = 16;
  bool _upper = true;
  bool _lower = true;
  bool _numbers = true;
  bool _symbols = true;
  bool _passphrase = false;
  double _words = 4;
  String _separator = '-';
  late String _value;

  @override
  void initState() {
    super.initState();
    _value = _generate();
  }

  String _generate() {
    if (_passphrase) {
      return PasswordGenerator.passphrase(words: _words.round(), separator: _separator);
    }
    return PasswordGenerator.generate(
      length: _length.round(),
      uppercase: _upper,
      lowercase: _lower,
      numbers: _numbers,
      symbols: _symbols,
    );
  }

  void _regenerate() {
    setState(() {
      _value = _generate();
    });
  }

  bool get _anySet => _upper || _lower || _numbers || _symbols;

  Future<void> _copy() async {
    await ClipboardService.copySecret(_value);
    if (mounted) showSnack(context, context.t('copiedClears'));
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
        title: Text(context.t('generatorTitle')),
      ),
      body: Container(
        decoration: BoxDecoration(gradient: p.screenGradient),
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              GlassCard(
                padding: const EdgeInsets.fromLTRB(18, 22, 18, 22),
                gradient: LinearGradient(
                  colors: [p.primary.withValues(alpha: 0.18), p.secondary.withValues(alpha: 0.08)],
                ),
                borderColor: p.primary.withValues(alpha: 0.3),
                glow: true,
                child: Column(
                  children: [
                    SelectableText(
                      _value,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: _passphrase ? 19 : 23,
                        fontWeight: FontWeight.w600,
                        letterSpacing: _passphrase ? 0 : 1.2,
                        color: p.text,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 14),
                    StrengthBar(password: _value),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: GradientButton(
                      label: context.t('copy'),
                      icon: Icons.copy_rounded,
                      height: 48,
                      onPressed: _copy,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SoftButton(
                      label: context.t('regenerate'),
                      icon: Icons.refresh_rounded,
                      height: 48,
                      onPressed: _regenerate,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SectionHeader(title: context.t('customize')),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.text_fields_rounded, size: 17, color: p.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            context.t('passphraseMode'),
                            style: TextStyle(fontSize: 13, color: p.text, fontWeight: FontWeight.w600),
                          ),
                        ),
                        Switch(
                          value: _passphrase,
                          onChanged: (value) {
                            setState(() {
                              _passphrase = value;
                              _value = _generate();
                            });
                          },
                        ),
                      ],
                    ),
                    Divider(color: p.stroke, height: 24),
                    if (!_passphrase) ...[
                      Row(
                        children: [
                          Text(context.t('length'), style: TextStyle(fontSize: 13, color: p.text)),
                          const Spacer(),
                          Text(
                            '${_length.round()}',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.primary),
                          ),
                        ],
                      ),
                      Slider(
                        value: _length,
                        min: 8,
                        max: 64,
                        divisions: 56,
                        onChanged: (value) => setState(() {
                          _length = value;
                          _value = _generate();
                        }),
                      ),
                      _ToggleRow(
                        label: context.t('upper'),
                        value: _upper,
                        onChanged: (value) => setState(() {
                          _upper = value;
                          _value = _generate();
                        }),
                      ),
                      _ToggleRow(
                        label: context.t('lower'),
                        value: _lower,
                        onChanged: (value) => setState(() {
                          _lower = value;
                          _value = _generate();
                        }),
                      ),
                      _ToggleRow(
                        label: context.t('numbers'),
                        value: _numbers,
                        onChanged: (value) => setState(() {
                          _numbers = value;
                          _value = _generate();
                        }),
                      ),
                      _ToggleRow(
                        label: context.t('symbols'),
                        value: _symbols,
                        onChanged: (value) => setState(() {
                          _symbols = value;
                          _value = _generate();
                        }),
                      ),
                      if (!_anySet)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            context.t('pickOneSet'),
                            style: TextStyle(fontSize: 12, color: p.danger),
                          ),
                        ),
                    ] else ...[
                      Row(
                        children: [
                          Text(context.t('words'), style: TextStyle(fontSize: 13, color: p.text)),
                          const Spacer(),
                          Text(
                            '${_words.round()}',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.primary),
                          ),
                        ],
                      ),
                      Slider(
                        value: _words,
                        min: 3,
                        max: 8,
                        divisions: 5,
                        onChanged: (value) => setState(() {
                          _words = value;
                          _value = _generate();
                        }),
                      ),
                      const SizedBox(height: 6),
                      Text(context.t('separator'), style: TextStyle(fontSize: 13, color: p.text)),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final separator in ['-', '.', '_', ' '])
                            PillChip(
                              label: separator == ' ' ? 'space' : separator,
                              selected: _separator == separator,
                              onTap: () => setState(() {
                                _separator = separator;
                                _value = _generate();
                              }),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
              GradientButton(
                label: context.t('useInEntry'),
                icon: Icons.add_rounded,
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => EntryFormScreen(
                        session: widget.session,
                        initialPassword: _value,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({required this.label, required this.value, required this.onChanged});

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: TextStyle(fontSize: 13, color: p.text)),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
