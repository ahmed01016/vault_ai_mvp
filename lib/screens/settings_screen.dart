import 'package:flutter/material.dart';

import '../app/l10n.dart';
import '../app/session.dart';
import '../app/theme.dart';
import '../widgets/ui.dart';
import 'activity_screen.dart';
import 'backup_screen.dart';
import 'cloud_card.dart';
import 'change_master_screen.dart';
import 'contact_screen.dart';
import 'devices_screen.dart';
import 'profile_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.session});

  final Session session;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 150),
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: p.primary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(Icons.settings_rounded, size: 18, color: p.primary),
              ),
              const SizedBox(width: 10),
              Text(
                context.t('settings'),
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: p.text),
              ),
            ],
          ),
          const SizedBox(height: 18),
          GlassCard(
            padding: const EdgeInsets.all(14),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: p.accentGradient,
                  ),
                  alignment: Alignment.center,
                  child: Icon(Icons.person_rounded, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.t('profile'),
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.text),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${context.t('localVault')} · ${session.entries.length} ${context.t('accounts')}',
                        style: TextStyle(fontSize: 11.5, color: p.textDim),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SectionHeader(title: context.t('securitySection')),
          GlassCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _Tile(
                  icon: Icons.password_rounded,
                  label: context.t('changeMaster'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ChangeMasterScreen(session: session),
                    ),
                  ),
                ),
                Divider(color: p.stroke, height: 1),
                _Tile(
                  icon: Icons.lock_clock_rounded,
                  label: context.t('autoLock'),
                  trailing: Text(
                    '2:00',
                    style: TextStyle(fontSize: 12, color: p.textDim),
                  ),
                ),
                Divider(color: p.stroke, height: 1),
                _Tile(
                  icon: Icons.lock_outline_rounded,
                  label: context.t('lockNow'),
                  onTap: () => session.lock(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SectionHeader(title: context.t('backupSection')),
          GlassCard(
            padding: EdgeInsets.zero,
            child: _Tile(
              icon: Icons.cloud_upload_rounded,
              label: context.t('backupTitle'),
              trailing: Text(
                session.records.lastBackupAt == null
                    ? context.t('never')
                    : context.t('lastBackupLabel'),
                style: TextStyle(fontSize: 11.5, color: p.textDim),
              ),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => BackupScreen(session: session)),
              ),
            ),
          ),
          const SizedBox(height: 20),
          SectionHeader(title: context.t('cloudSection')),
          CloudCard(session: session),
          const SizedBox(height: 20),
          SectionHeader(title: context.t('devicesTitle')),
          GlassCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _Tile(
                  icon: Icons.devices_other_rounded,
                  label: context.t('devicesTitle'),
                  trailing: Text(
                    '${session.records.devices.length}',
                    style: TextStyle(fontSize: 12, color: p.textDim),
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => DevicesScreen(session: session)),
                  ),
                ),
                Divider(color: p.stroke, height: 1),
                _Tile(
                  icon: Icons.history_rounded,
                  label: context.t('activityTitle'),
                  trailing: Text(
                    '${session.records.activity.length}',
                    style: TextStyle(fontSize: 12, color: p.textDim),
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => ActivityScreen(session: session)),
                  ),
                ),
                Divider(color: p.stroke, height: 1),
                _Tile(
                  icon: Icons.support_agent_rounded,
                  label: context.t('contactTitle'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => ContactScreen(session: session)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SectionHeader(title: context.t('theme')),
          GlassCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _Tile(
                  icon: Icons.dark_mode_rounded,
                  label: context.t('theme'),
                  trailing: Text(
                    session.settings.themeMode == ThemeMode.light
                        ? context.t('themeLight')
                        : context.t('themeDark'),
                    style: TextStyle(fontSize: 12, color: p.textDim),
                  ),
                  onTap: () => _pickTheme(context),
                ),
                Divider(color: p.stroke, height: 1),
                _Tile(
                  icon: Icons.language_rounded,
                  label: context.t('language'),
                  trailing: Text(
                    session.settings.lang == 'ar' ? 'العربية' : 'English',
                    style: TextStyle(fontSize: 12, color: p.textDim),
                  ),
                  onTap: () => _pickLanguage(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          GlassCard(
            padding: EdgeInsets.zero,
            child: _Tile(
              icon: Icons.info_outline_rounded,
              label: context.t('about'),
              trailing: Text(
                context.t('version'),
                style: TextStyle(fontSize: 11.5, color: p.textDim),
              ),
              onTap: () => _showAbout(context),
            ),
          ),
          const SizedBox(height: 20),
          SoftButton(
            label: context.t('lockNow'),
            icon: Icons.logout_rounded,
            danger: true,
            onPressed: () => session.lock(),
          ),
          const SizedBox(height: 14),
          Center(
            child: Text(
              context.t('version'),
              style: TextStyle(fontSize: 11, color: p.textDim.withValues(alpha: 0.8)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickTheme(BuildContext context) async {
    final p = context.p;
    final selected = await showModalBottomSheet<ThemeMode>(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.t('theme'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: p.text)),
            const SizedBox(height: 14),
            for (final option in [ThemeMode.dark, ThemeMode.light])
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  tileColor: session.settings.themeMode == option ? p.primary.withValues(alpha: 0.14) : p.surfaceAlt,
                  leading: Icon(
                    option == ThemeMode.dark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    color: p.primary,
                  ),
                  title: Text(
                    option == ThemeMode.dark ? context.t('themeDark') : context.t('themeLight'),
                    style: TextStyle(fontSize: 13.5, color: p.text),
                  ),
                  trailing: session.settings.themeMode == option
                      ? Icon(Icons.check_rounded, size: 18, color: p.primary)
                      : null,
                  onTap: () => Navigator.of(context).pop(option),
                ),
              ),
          ],
        ),
      ),
    );
    if (selected != null) await session.setTheme(selected);
  }

  Future<void> _pickLanguage(BuildContext context) async {
    final p = context.p;
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.t('language'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: p.text)),
            const SizedBox(height: 14),
            for (final option in ['ar', 'en'])
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  tileColor: session.settings.lang == option ? p.primary.withValues(alpha: 0.14) : p.surfaceAlt,
                  leading: Icon(Icons.translate_rounded, color: p.primary),
                  title: Text(
                    option == 'ar' ? 'العربية' : 'English',
                    style: TextStyle(fontSize: 13.5, color: p.text),
                  ),
                  trailing: session.settings.lang == option
                      ? Icon(Icons.check_rounded, size: 18, color: p.primary)
                      : null,
                  onTap: () => Navigator.of(context).pop(option),
                ),
              ),
          ],
        ),
      ),
    );
    if (selected != null) await session.setLang(selected);
  }

  void _showAbout(BuildContext context) {
    final p = context.p;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.t('about')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.t('aboutBody')),
            const SizedBox(height: 12),
            Text(
              'PBKDF2-HMAC-SHA256 · ${session.iterations} iterations',
              style: TextStyle(fontSize: 11, color: p.textDim),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.t('close'), style: TextStyle(color: p.primary)),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.label,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: p.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 17, color: p.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(label, style: TextStyle(fontSize: 13.5, color: p.text)),
              ),
              if (trailing != null) trailing!,
              if (onTap != null) ...[
                const SizedBox(width: 6),
                Icon(Icons.chevron_right_rounded, size: 18, color: p.textDim),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
