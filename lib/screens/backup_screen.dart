import 'package:flutter/material.dart';

import '../app/l10n.dart';
import '../app/session.dart';
import '../app/theme.dart';
import '../widgets/ui.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key, required this.session});

  final Session session;

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  final _content = TextEditingController();
  final _password = TextEditingController();
  bool _exporting = false;
  bool _restoring = false;
  String? _error;

  @override
  void dispose() {
    _content.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _export() async {
    setState(() => _exporting = true);
    try {
      final name = await widget.session.exportBackup();
      if (!mounted) return;
      showSnack(context, '${context.t('exportDone')}: $name');
    } catch (_) {
      if (!mounted) return;
      showSnack(context, context.t('error'));
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _restore() async {
    final raw = _content.text.trim();
    if (raw.isEmpty) {
      setState(() => _error = context.t('invalidFile'));
      return;
    }
    final mode = await _askMode();
    if (mode == null) return;

    setState(() {
      _restoring = true;
      _error = null;
    });
    final ok = await widget.session.restoreBackup(raw, _password.text, mode);
    if (!mounted) return;
    setState(() => _restoring = false);
    if (ok) {
      showSnack(context, context.t('importOk'));
      Navigator.of(context).pop();
    } else {
      setState(() => _error = context.t('importBad'));
    }
  }

  Future<RestoreMode?> _askMode() async {
    final p = context.p;
    return showDialog<RestoreMode>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.t('restoreTitle')),
        content: Text(context.t('restoreBody')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(RestoreMode.merge),
            child: Text(context.t('merge'), style: TextStyle(color: p.primary)),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(RestoreMode.replace),
            child: Text(context.t('replace'), style: TextStyle(color: p.danger)),
          ),
        ],
      ),
    );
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
        title: Text(context.t('backupTitle')),
      ),
      body: Container(
        decoration: BoxDecoration(gradient: p.screenGradient),
        child: SafeArea(
          top: false,
          child: Stack(
            children: [
              ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [
                  GlassCard(
                    gradient: LinearGradient(
                      colors: [p.primary.withValues(alpha: 0.18), p.secondary.withValues(alpha: 0.08)],
                    ),
                    borderColor: p.primary.withValues(alpha: 0.28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.cloud_upload_rounded, color: p.primary, size: 20),
                            const SizedBox(width: 10),
                            Text(
                              context.t('exportBtn'),
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.text),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          context.t('exportHint'),
                          style: TextStyle(fontSize: 12, height: 1.6, color: p.textDim),
                        ),
                        const SizedBox(height: 14),
                        GradientButton(
                          label: context.t('exportBtn'),
                          icon: Icons.download_rounded,
                          height: 46,
                          busy: _exporting,
                          onPressed: _exporting ? null : _export,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  SectionHeader(title: context.t('importBtn')),
                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.t('importHint'),
                          style: TextStyle(fontSize: 12, height: 1.6, color: p.textDim),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _content,
                          maxLines: 6,
                          style: const TextStyle(fontSize: 11.5, fontFamily: 'monospace'),
                          decoration: InputDecoration(
                            hintText: '{"format":"vault_ai.enc.v2", ...}',
                            hintStyle: TextStyle(fontSize: 11.5, color: p.textDim.withValues(alpha: 0.7)),
                          ),
                        ),
                        FieldLabel(context.t('importPassword')),
                        TextField(
                          controller: _password,
                          obscureText: true,
                          decoration: const InputDecoration(hintText: '••••••••'),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Text(_error!, style: TextStyle(fontSize: 12.5, color: p.danger)),
                        ],
                        const SizedBox(height: 16),
                        SoftButton(
                          label: context.t('restore'),
                          icon: Icons.restore_rounded,
                          onPressed: _restoring ? null : _restore,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (_restoring) BusyOverlay(label: context.t('reencrypting')),
            ],
          ),
        ),
      ),
    );
  }
}
