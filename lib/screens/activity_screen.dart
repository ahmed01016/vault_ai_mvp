import 'package:flutter/material.dart';

import '../app/l10n.dart';
import '../app/session.dart';
import '../app/theme.dart';
import '../services/local_records.dart';
import '../widgets/ui.dart';

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key, required this.session});

  final Session session;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final events = session.records.activity;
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
                    context.t('activityTitle'),
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: p.text),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              GlassCard(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded, size: 18, color: p.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        context.t('localOnlyNote'),
                        style: TextStyle(fontSize: 11.5, height: 1.55, color: p.textDim),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (events.isEmpty)
                EmptyState(
                  icon: Icons.history_rounded,
                  title: context.t('noActivity'),
                  subtitle: context.t('noActivitySub'),
                )
              else
                GlassCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (var i = 0; i < events.length; i++) ...[
                        if (i > 0) Divider(color: p.stroke, height: 1),
                        _ActivityRow(event: events[i]),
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

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.event});

  final ActivityEvent event;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final (icon, key) = switch (event.kind) {
      'create' => (Icons.add_moderator_rounded, 'activityCreate'),
      'lock' => (Icons.lock_rounded, 'activityLock'),
      'backup' => (Icons.cloud_done_rounded, 'activityBackup'),
      'restore' => (Icons.restore_rounded, 'activityRestore'),
      'password' => (Icons.password_rounded, 'activityPassword'),
      _ => (Icons.lock_open_rounded, 'activityUnlock'),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: p.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              context.t(key),
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: p.text),
            ),
          ),
          Text(_when(event.at), style: TextStyle(fontSize: 11, color: p.textDim)),
        ],
      ),
    );
  }

  static String _when(DateTime value) {
    final now = DateTime.now();
    final diff = now.difference(value);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    return '${diff.inDays}d';
  }
}
