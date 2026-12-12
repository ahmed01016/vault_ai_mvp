import 'package:flutter/material.dart';

import '../app/l10n.dart';
import '../app/session.dart';
import '../app/theme.dart';
import '../services/url_opener.dart';
import '../widgets/ui.dart';

/// Public contact form. Deliberately independent of the vault: a visitor needs
/// no account and no master password to send a message.
class ContactScreen extends StatefulWidget {
  const ContactScreen({super.key, required this.session});

  final Session session;

  @override
  State<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends State<ContactScreen> {
  final _name = TextEditingController();
  final _contact = TextEditingController();
  final _body = TextEditingController();
  bool _sending = false;
  String? _error;

  static const _links = [
    ('LinkedIn', 'linkedin.com/in/ahmeddxx44', 'https://linkedin.com/in/ahmeddxx44', Icons.work_outline_rounded),
    ('Instagram', '@Ahmeddxx44', 'https://instagram.com/Ahmeddxx44', Icons.camera_alt_outlined),
    (
      'Facebook',
      'facebook.com/share/1Up7PjPoTq',
      'https://www.facebook.com/share/1Up7PjPoTq/?mibextid=wwXIfr',
      Icons.facebook_rounded,
    ),
  ];

  @override
  void dispose() {
    _name.dispose();
    _contact.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = context.t('nameRequired'));
      return;
    }
    final body = _body.text.trim();
    if (body.isEmpty) {
      setState(() => _error = context.t('messageRequired'));
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    final cloudOk = await widget.session.addContactMessage(
      name: name,
      contact: _contact.text,
      body: body,
    );
    if (!mounted) return;
    setState(() {
      _sending = false;
      _name.clear();
      _contact.clear();
      _body.clear();
    });
    showSnack(context, context.t(cloudOk ? 'messageSavedCloud' : 'messageSaved'));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: p.screenGradient),
        child: SafeArea(
          child: ListView(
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
                    context.t('contactTitle'),
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: p.text),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              GlassCard(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
                gradient: LinearGradient(
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                  colors: p.isDark
                      ? [p.primary.withValues(alpha: 0.26), p.secondary.withValues(alpha: 0.12)]
                      : [p.primary.withValues(alpha: 0.1), p.secondary.withValues(alpha: 0.06)],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.t('contactIntro'),
                      style: TextStyle(fontSize: 13, height: 1.6, color: p.text),
                    ),
                    const SizedBox(height: 16),
                    FieldLabel(context.t('yourName')),
                    TextField(
                      controller: _name,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(hintText: 'Ahmed'),
                    ),
                    const SizedBox(height: 12),
                    FieldLabel(context.t('contactField')),
                    TextField(
                      controller: _contact,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(hintText: 'name@mail.com / 01000000000'),
                    ),
                    const SizedBox(height: 12),
                    FieldLabel(context.t('messageLabel')),
                    TextField(
                      controller: _body,
                      maxLines: 4,
                      decoration: const InputDecoration(hintText: '...'),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Text(_error!, style: TextStyle(fontSize: 12.5, color: p.danger)),
                    ],
                    const SizedBox(height: 16),
                    GradientButton(
                      label: context.t('send'),
                      icon: Icons.send_rounded,
                      busy: _sending,
                      onPressed: _sending ? null : _send,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      context.t('contactLocalNote'),
                      style: TextStyle(fontSize: 11, height: 1.5, color: p.textDim),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              SectionHeader(title: context.t('linksTitle')),
              GlassCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (var i = 0; i < _links.length; i++) ...[
                      if (i > 0) Divider(color: p.stroke, height: 1),
                      _LinkRow(
                        icon: _links[i].$4,
                        label: _links[i].$1,
                        value: _links[i].$2,
                        url: _links[i].$3,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.icon, required this.label, required this.value, required this.url});

  final IconData icon;
  final String label;
  final String value;
  final String url;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return InkWell(
      onTap: () async {
        final opened = await openExternal(url);
        if (!context.mounted) return;
        if (!opened) showSnack(context, value);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Icon(icon, size: 18, color: p.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.text),
              ),
            ),
            Text(value, style: TextStyle(fontSize: 11.5, color: p.textDim)),
            const SizedBox(width: 6),
            Icon(Icons.open_in_new_rounded, size: 15, color: p.textDim),
          ],
        ),
      ),
    );
  }
}
