import 'package:flutter/material.dart';

import '../app/l10n.dart';
import '../app/session.dart';
import '../app/theme.dart';
import '../models/password_entry.dart';
import '../widgets/entry_tile.dart';
import '../widgets/ui.dart';
import 'entry_form_screen.dart';

class SecurityScreen extends StatefulWidget {
  const SecurityScreen({super.key, required this.session});

  final Session session;

  @override
  State<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends State<SecurityScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.session.markChecked();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final session = widget.session;
    final health = session.health;
    final entries = session.entries;
    final weak = entries.where((e) => health.byId[e.id]?.weak ?? false).toList();
    final reused = entries.where((e) => health.reusedIds.contains(e.id)).toList();
    final allStrong = entries.isNotEmpty && health.strongCount == entries.length;

    final checks = <(String, bool)>[
      (context.t('checkNoReuse'), health.reusedCount == 0),
      (context.t('checkNoWeak'), health.weakCount == 0),
      (context.t('checkStrong'), allStrong),
    ];

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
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
                child: Icon(Icons.auto_awesome_rounded, size: 18, color: p.primary),
              ),
              const SizedBox(width: 10),
              Text(
                context.t('assistantTitle'),
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: p.text),
              ),
            ],
          ),
          const SizedBox(height: 18),
          GlassCard(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
            gradient: LinearGradient(
              colors: [p.primary.withValues(alpha: 0.22), p.secondary.withValues(alpha: 0.10)],
            ),
            borderColor: p.primary.withValues(alpha: 0.3),
            glow: true,
            child: Column(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: p.primary.withValues(alpha: 0.18),
                  ),
                  child: Icon(Icons.psychology_rounded, size: 34, color: p.primary),
                ),
                const SizedBox(height: 14),
                Text(
                  context.t('securityTitle'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: p.text),
                ),
                const SizedBox(height: 6),
                Text(
                  context.t('securitySub'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: p.textDim),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GlassCard(
            child: Column(
              children: [
                for (var i = 0; i < checks.length; i++) ...[
                  if (i > 0) Divider(color: p.stroke, height: 20),
                  Row(
                    children: [
                      Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: (checks[i].$2 ? p.success : p.danger).withValues(alpha: 0.16),
                        ),
                        child: Icon(
                          checks[i].$2 ? Icons.check_rounded : Icons.close_rounded,
                          size: 15,
                          color: checks[i].$2 ? p.success : p.danger,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          checks[i].$1,
                          style: TextStyle(fontSize: 13, color: p.text),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          GlassCard(
            child: Column(
              children: [
                ScoreRing(score: health.score, size: 132, stroke: 11),
                const SizedBox(height: 12),
                Text(
                  context.t('score'),
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.text),
                ),
                const SizedBox(height: 4),
                Text(
                  entries.isEmpty
                      ? context.t('noData')
                      : context.t('checkFound', {'n': '${health.weakCount + health.reusedCount}'}),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: p.textDim, height: 1.5),
                ),
                const SizedBox(height: 16),
                GradientButton(
                  label: context.t('improve'),
                  icon: Icons.tune_rounded,
                  height: 46,
                  onPressed: entries.isEmpty
                      ? null
                      : () {
                          final target = weak.isNotEmpty ? weak.first : (reused.isNotEmpty ? reused.first : null);
                          if (target == null) {
                            showSnack(context, context.t('allGood'));
                            return;
                          }
                          _open(context, target);
                        },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.surfaceAlt,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.stroke),
            ),
            child: Row(
              children: [
                Icon(Icons.verified_user_outlined, size: 17, color: p.success),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    context.t('localOnly'),
                    style: TextStyle(fontSize: 11.5, height: 1.5, color: p.textDim),
                  ),
                ),
              ],
            ),
          ),
          if (weak.isNotEmpty) ...[
            const SizedBox(height: 22),
            SectionHeader(title: '${context.t('weakList')} (${weak.length})'),
            for (final entry in weak)
              EntryTile(
                entry: entry,
                weak: true,
                onOpen: () => _open(context, entry),
                onDelete: () => _delete(context, entry),
              ),
          ],
          if (reused.isNotEmpty) ...[
            const SizedBox(height: 12),
            SectionHeader(title: '${context.t('reusedList')} (${reused.length})'),
            for (final entry in reused)
              EntryTile(
                entry: entry,
                reused: true,
                onOpen: () => _open(context, entry),
                onDelete: () => _delete(context, entry),
              ),
          ],
          if (entries.isNotEmpty && weak.isEmpty && reused.isEmpty) ...[
            const SizedBox(height: 22),
            Center(
              child: Text(
                context.t('allGood'),
                style: TextStyle(fontSize: 13, color: p.success, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _open(BuildContext context, PasswordEntry entry) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EntryFormScreen(session: widget.session, entry: entry),
      ),
    );
  }

  Future<void> _delete(BuildContext context, PasswordEntry entry) async {
    final confirmed = await confirmDelete(context);
    if (!confirmed) return;
    await widget.session.deleteEntry(entry.id);
    if (context.mounted) showSnack(context, context.t('deleted'));
  }
}
