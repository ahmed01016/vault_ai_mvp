import 'package:flutter/material.dart';

import '../app/l10n.dart';
import '../app/theme.dart';
import '../services/clipboard_service.dart';
import '../widgets/ui.dart';

/// Ahmed's own profile and contact data. Non-secret identifiers only: no
/// passwords, tokens or keys are stored here or anywhere else in the source.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const String name = 'Ahmed Mahmoud';
  static const String email = 'ahmedahahzh44@gmail.com';
  static const String phone = '01016724900';
  static const String github = 'https://github.com/ahmed01016';
  static const String linkedin = 'https://linkedin.com/in/ahmeddxx44';
  static const String instagram = 'https://instagram.com/Ahmeddxx44';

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
                    context.t('profileTitle'),
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: p.text),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              GlassCard(
                padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
                gradient: LinearGradient(
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                  colors: p.isDark
                      ? [p.primary.withValues(alpha: 0.3), p.secondary.withValues(alpha: 0.14)]
                      : [p.primary.withValues(alpha: 0.12), p.secondary.withValues(alpha: 0.07)],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: p.accentGradient,
                      ),
                      alignment: Alignment.center,
                      child: const Text(
                        'AM',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: p.text),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            context.t('localProfile'),
                            style: TextStyle(fontSize: 11.5, color: p.textDim),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              SectionHeader(title: context.t('contactInfo')),
              GlassCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _InfoRow(
                      icon: Icons.mail_outline_rounded,
                      label: context.t('emailLabel'),
                      value: email,
                    ),
                    Divider(color: p.stroke, height: 1),
                    _InfoRow(
                      icon: Icons.phone_outlined,
                      label: context.t('phoneLabel'),
                      value: phone,
                    ),
                    Divider(color: p.stroke, height: 1),
                    _InfoRow(
                      icon: Icons.code_rounded,
                      label: 'GitHub',
                      value: 'ahmed01016',
                    ),
                    Divider(color: p.stroke, height: 1),
                    _InfoRow(
                      icon: Icons.work_outline_rounded,
                      label: 'LinkedIn',
                      value: 'linkedin.com/in/ahmeddxx44',
                    ),
                    Divider(color: p.stroke, height: 1),
                    _InfoRow(
                      icon: Icons.camera_alt_outlined,
                      label: 'Instagram',
                      value: '@Ahmeddxx44',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                context.t('profileLocalNote'),
                style: TextStyle(fontSize: 11.5, height: 1.6, color: p.textDim),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: p.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 11, color: p.textDim)),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.text),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () async {
              await ClipboardService.copyPlain(value);
              if (context.mounted) showSnack(context, context.t('copied'));
            },
            icon: Icon(Icons.copy_rounded, size: 17, color: p.textDim),
          ),
        ],
      ),
    );
  }
}
