import 'package:flutter/material.dart';

import '../app/l10n.dart';
import '../app/session.dart';
import '../app/theme.dart';
import '../widgets/ui.dart';
import 'auth_screen.dart';

/// Cloud section of the settings screen: account, sync state and actions.
class CloudCard extends StatelessWidget {
  const CloudCard({super.key, required this.session});

  final Session session;

  String _stateLabel(BuildContext context) {
    if (session.remoteAvailable && session.syncState != SyncState.failed) {
      return context.t('syncStateCloudCopy');
    }
    switch (session.syncState) {
      case SyncState.signedOut:
        return context.t('cloudNotConnected');
      case SyncState.pending:
        return context.t('syncStatePending');
      case SyncState.syncing:
        return context.t('syncStateSyncing');
      case SyncState.synced:
        return context.t('syncStateSynced');
      case SyncState.failed:
        return context.t('syncStateFailed');
    }
  }

  Color _stateColor(Palette p) {
    switch (session.syncState) {
      case SyncState.synced:
        return p.success;
      case SyncState.failed:
        return p.danger;
      case SyncState.pending:
      case SyncState.syncing:
        return p.warn;
      case SyncState.signedOut:
        return p.textDim;
    }
  }

  String _stamp(DateTime time) {
    final local = time.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${local.year}/${two(local.month)}/${two(local.day)} ${two(local.hour)}:${two(local.minute)}';
  }

  Future<void> _restore(BuildContext context) async {
    final controller = TextEditingController();
    final password = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: context.p.surface,
        title: Text(context.t('cloudRestore'), style: TextStyle(color: context.p.text, fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.t('cloudRestoreHint'),
              style: TextStyle(fontSize: 11.5, height: 1.5, color: context.p.textDim),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              obscureText: true,
              autofocus: true,
              decoration: const InputDecoration(hintText: '••••••••'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(context.t('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: Text(context.t('cloudRestore')),
          ),
        ],
      ),
    );
    if (password == null || password.isEmpty) return;
    final ok = await session.restoreFromCloud(password);
    if (!context.mounted) return;
    showSnack(context, context.t(ok ? 'restoreDone' : 'authFailed'));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final signedIn = session.cloudSignedIn;
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.cloud_rounded, size: 20, color: p.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      signedIn ? (session.cloudEmail ?? '') : context.t('cloudSection'),
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.text),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      session.lastSyncedAt == null
                          ? _stateLabel(context)
                          : '${_stateLabel(context)} · ${context.t('syncLastLabel')} ${_stamp(session.lastSyncedAt!)}',
                      style: TextStyle(fontSize: 11, color: _stateColor(p)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (!signedIn)
            GradientButton(
              label: context.t('cloudSignInCta'),
              height: 46,
              icon: Icons.login_rounded,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => AuthScreen(session: session)),
              ),
            )
          else ...[
            SoftButton(
              label: context.t('syncNow'),
              height: 44,
              icon: Icons.sync_rounded,
              onPressed: session.syncState == SyncState.syncing
                  ? null
                  : () async {
                      await session.syncNow();
                      if (!context.mounted) return;
                      showSnack(
                        context,
                        context.t(session.syncState == SyncState.failed
                            ? 'syncFailedSnack'
                            : 'syncDoneSnack'),
                      );
                    },
            ),
            const SizedBox(height: 8),
            SoftButton(
              label: context.t('cloudRestore'),
              height: 44,
              icon: Icons.cloud_download_rounded,
              onPressed: () => _restore(context),
            ),
            const SizedBox(height: 8),
            SoftButton(
              label: context.t('cloudSignOut'),
              height: 44,
              icon: Icons.logout_rounded,
              onPressed: session.cloudSignOut,
            ),
          ],
        ],
      ),
    );
  }
}
