import 'package:flutter/material.dart';

import '../app/l10n.dart';
import '../app/session.dart';
import '../app/theme.dart';
import '../models/password_entry.dart';
import '../widgets/entry_tile.dart';
import '../widgets/ui.dart';
import 'backup_screen.dart';
import 'entry_form_screen.dart';
import 'generator_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.session, required this.onSelectTab});

  final Session session;
  final ValueChanged<int> onSelectTab;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  Session get session => widget.session;
  ValueChanged<int> get onSelectTab => widget.onSelectTab;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final health = session.health;
    final entries = [...session.entries]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final visible = _query.isEmpty
        ? entries
        : entries
            .where((e) =>
                e.title.toLowerCase().contains(_query) ||
                e.username.toLowerCase().contains(_query) ||
                e.website.toLowerCase().contains(_query))
            .toList();

    final score = health.score;
    final allClean = entries.isNotEmpty && health.weakCount == 0 && health.reusedCount == 0;
    final statusText = entries.isEmpty
        ? context.t('emptyLevel')
        : allClean && score >= 80
            ? context.t('excellent')
            : score >= 55
                ? context.t('goodLevel')
                : context.t('weakLevel');
    final statusColor = entries.isEmpty
        ? p.textDim
        : score >= 80
            ? p.success
            : score >= 55
                ? p.warn
                : p.danger;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 150),
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: p.accentGradient,
                  boxShadow: p.glow(alpha: 0.3, blur: 18, y: 6),
                ),
                child: const Icon(Icons.shield_rounded, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 10),
              Text(
                'Vault AI',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: p.text),
              ),
              const Spacer(),
              IconButton(
                tooltip: context.t('lockNow'),
                onPressed: () => session.lock(),
                icon: Icon(Icons.lock_outline_rounded, color: p.textDim, size: 22),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GradientButton(
            label: context.t('addAccount'),
            icon: Icons.add_rounded,
            height: 52,
            onPressed: () => _openForm(context),
          ),
          const SizedBox(height: 14),
          GlassCard(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: p.isDark
                  ? [p.primary.withValues(alpha: 0.34), p.secondary.withValues(alpha: 0.16)]
                  : [p.primary.withValues(alpha: 0.14), p.secondary.withValues(alpha: 0.08)],
            ),
            borderColor: p.primary.withValues(alpha: 0.28),
            glow: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.t('securityLevel'),
                            style: TextStyle(fontSize: 13, color: p.text.withValues(alpha: 0.85)),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '$score',
                                style: TextStyle(
                                  fontSize: 40,
                                  fontWeight: FontWeight.w700,
                                  color: p.text,
                                  height: 1,
                                ),
                              ),
                              Text(
                                ' /100',
                                style: TextStyle(fontSize: 15, color: p.textDim),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            statusText,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: statusColor.withValues(alpha: 0.16),
                        border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                      ),
                      child: Icon(
                        entries.isEmpty
                            ? Icons.shield_outlined
                            : (score >= 55 ? Icons.verified_user_rounded : Icons.gpp_maybe_rounded),
                        color: statusColor,
                        size: 26,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: score / 100,
                    minHeight: 5,
                    backgroundColor: p.isDark ? Colors.white.withValues(alpha: 0.12) : Colors.white,
                    valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                  ),
                ),
                const SizedBox(height: 14),
                Divider(height: 1, color: p.stroke),
                const SizedBox(height: 10),
                _ScoreLine(
                  label: context.t('checkStrength'),
                  value: entries.isEmpty ? '—' : '${health.strongCount}/${entries.length}',
                  ok: entries.isNotEmpty && health.weakCount == 0,
                ),
                _ScoreLine(
                  label: context.t('checkReused'),
                  value: entries.isEmpty ? '—' : '${health.reusedCount}',
                  ok: entries.isNotEmpty && health.reusedCount == 0,
                ),
                _ScoreLine(
                  label: context.t('checkOld'),
                  value: entries.isEmpty ? '—' : '${entries.where((e) => DateTime.now().difference(e.updatedAt).inDays > 180).length}',
                  ok: entries.isNotEmpty && entries.every((e) => DateTime.now().difference(e.updatedAt).inDays <= 180),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  icon: Icons.key_rounded,
                  value: '${entries.length}',
                  label: context.t('accounts'),
                  color: p.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatTile(
                  icon: Icons.warning_amber_rounded,
                  value: '${health.weakCount}',
                  label: context.t('weakPasswords'),
                  color: p.warn,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatTile(
                  icon: Icons.schedule_rounded,
                  value: session.daysSinceCheck < 0 ? '—' : '${session.daysSinceCheck}',
                  label: session.daysSinceCheck == 0 ? context.t('today') : context.t('day'),
                  color: p.secondary,
                ),
              ),
            ],
          ),
          if (health.weakCount > 0) ...[
            const SizedBox(height: 14),
            GlassCard(
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
              borderColor: p.warn.withValues(alpha: 0.45),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded, size: 20, color: p.warn),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      context.t('weakWarning'),
                      style: TextStyle(fontSize: 12.5, height: 1.4, color: p.text),
                    ),
                  ),
                  TextButton(
                    onPressed: () => onSelectTab(2),
                    child: Text(
                      context.t('review'),
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.primary),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 22),
          SectionHeader(title: context.t('quickTools')),
          Row(
            children: [
              Expanded(
                child: _QuickTile(
                  icon: Icons.auto_fix_high_rounded,
                  label: context.t('generator'),
                  colors: const [Color(0xFF8B5CF6), Color(0xFF6366F1)],
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => GeneratorScreen(session: session)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _QuickTile(
                  icon: Icons.shield_moon_rounded,
                  label: context.t('securityAnalysis'),
                  colors: const [Color(0xFF0FA97E), Color(0xFF2FD08A)],
                  onTap: () => onSelectTab(2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _QuickTile(
                  icon: Icons.cloud_upload_rounded,
                  label: context.t('backup'),
                  colors: const [Color(0xFFF08C2E), Color(0xFFF5A524)],
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => BackupScreen(session: session)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _QuickTile(
                  icon: Icons.settings_rounded,
                  label: context.t('settings'),
                  colors: const [Color(0xFF3E7BFA), Color(0xFF2F6BFF)],
                  onTap: () => onSelectTab(3),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const SizedBox(height: 18),
          TextField(
            controller: _search,
            onChanged: (value) => setState(() => _query = value.trim().toLowerCase()),
            decoration: InputDecoration(
              hintText: context.t('searchAccounts'),
              prefixIcon: Icon(Icons.search_rounded, size: 20, color: p.textDim),
            ),
          ),
          const SizedBox(height: 14),
          SectionHeader(
            title: context.t('recent'),
            actionLabel: entries.isEmpty ? null : context.t('viewAll'),
            onAction: () => onSelectTab(1),
          ),
          if (entries.isEmpty)
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
              child: Column(
                children: [
                  Icon(Icons.lock_open_rounded, color: p.textDim, size: 26),
                  const SizedBox(height: 10),
                  Text(
                    context.t('emptyVault'),
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.text),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.t('emptyVaultSub'),
                    style: TextStyle(fontSize: 12, color: p.textDim),
                  ),
                  const SizedBox(height: 14),
                  GradientButton(
                    label: context.t('addAccount'),
                    icon: Icons.add_rounded,
                    expand: false,
                    height: 44,
                    onPressed: () => _openForm(context),
                  ),
                ],
              ),
            )
          else
            ...visible.take(3).map((entry) {
              final healthForEntry = health.byId[entry.id];
              return EntryTile(
                entry: entry,
                weak: healthForEntry?.weak ?? false,
                reused: health.reusedIds.contains(entry.id),
                onOpen: () => _openForm(context, entry: entry),
                onDelete: () => _delete(context, entry),
                onFavorite: () => session.toggleFavorite(entry),
              );
            }),
        ],
      ),
    );
  }

  Future<void> _openForm(BuildContext context, {PasswordEntry? entry}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EntryFormScreen(session: session, entry: entry),
      ),
    );
  }

  Future<void> _delete(BuildContext context, PasswordEntry entry) async {
    final confirmed = await confirmDelete(context);
    if (!confirmed) return;
    await session.deleteEntry(entry.id);
    if (context.mounted) showSnack(context, context.t('deleted'));
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      radius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: p.text, height: 1),
          ),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: 11, color: p.textDim)),
        ],
      ),
    );
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({
    required this.icon,
    required this.label,
    required this.colors,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final List<Color> colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      onTap: onTap,
      radius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: colors),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(color: colors.first.withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 6)),
              ],
            ),
            child: Icon(icon, size: 19, color: Colors.white),
          ),
          const SizedBox(height: 12),
          Text(
            label,
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.text, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _ScoreLine extends StatelessWidget {
  const _ScoreLine({required this.label, required this.value, required this.ok});

  final String label;
  final String value;
  final bool ok;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            ok ? Icons.check_circle_rounded : Icons.error_outline_rounded,
            size: 16,
            color: ok ? p.success : p.warn,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(label, style: TextStyle(fontSize: 12.5, color: p.text.withValues(alpha: 0.9))),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: ok ? p.text : p.warn,
            ),
          ),
        ],
      ),
    );
  }
}
