import 'package:flutter/material.dart';

import '../app/l10n.dart';
import '../app/theme.dart';
import '../models/password_entry.dart';
import '../services/clipboard_service.dart';
import 'ui.dart';

/// One account row: icon, title, username, copy and a menu with edit/delete.
class EntryTile extends StatelessWidget {
  const EntryTile({
    super.key,
    required this.entry,
    required this.onOpen,
    required this.onDelete,
    this.weak = false,
    this.reused = false,
    this.onFavorite,
  });

  final PasswordEntry entry;
  final VoidCallback onOpen;
  final VoidCallback onDelete;
  final bool weak;
  final bool reused;
  final VoidCallback? onFavorite;

  Future<void> _copyPassword(BuildContext context) async {
    await ClipboardService.copySecret(entry.password);
    if (context.mounted) showSnack(context, context.t('copiedClears'));
  }

  Future<void> _copyUsername(BuildContext context) async {
    await ClipboardService.copyPlain(entry.username);
    if (context.mounted) showSnack(context, context.t('copied'));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        onTap: onOpen,
        child: Row(
          children: [
            SiteAvatar(entry: entry),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          entry.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: p.text,
                          ),
                        ),
                      ),
                      if (weak) ...[
                        const SizedBox(width: 6),
                        Icon(Icons.error_rounded, size: 14, color: p.danger),
                      ],
                      if (reused) ...[
                        const SizedBox(width: 4),
                        Icon(Icons.copy_all_rounded, size: 14, color: p.warn),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    entry.username.isEmpty ? context.t('noUsername') : entry.username,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: p.textDim),
                  ),
                ],
              ),
            ),
            if (onFavorite != null)
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: context.t('favourites'),
                onPressed: onFavorite,
                icon: Icon(
                  entry.favorite ? Icons.star_rounded : Icons.star_border_rounded,
                  size: 19,
                  color: entry.favorite ? p.warn : p.textDim,
                ),
              ),
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: context.t('copyPassword'),
              onPressed: () => _copyPassword(context),
              icon: Icon(Icons.copy_rounded, size: 18, color: p.textDim),
            ),
            PopupMenuButton<String>(
              tooltip: '',
              icon: Icon(Icons.more_vert_rounded, size: 18, color: p.textDim),
              color: p.isDark ? const Color(0xFF16203A) : Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              onSelected: (value) {
                switch (value) {
                  case 'copyUser':
                    _copyUsername(context);
                  case 'edit':
                    onOpen();
                  case 'delete':
                    onDelete();
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'copyUser',
                  child: Text(context.t('copyUsername'), style: TextStyle(fontSize: 13, color: p.text)),
                ),
                PopupMenuItem(
                  value: 'edit',
                  child: Text(context.t('edit'), style: TextStyle(fontSize: 13, color: p.text)),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Text(context.t('delete'), style: TextStyle(fontSize: 13, color: p.danger)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Confirmation dialog shared by the vault list and the entry form.
Future<bool> confirmDelete(BuildContext context) async {
  final p = context.p;
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(context.t('deleteTitle')),
      content: Text(context.t('deleteBody')),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(context.t('cancel'), style: TextStyle(color: p.textDim)),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(context.t('delete'), style: TextStyle(color: p.danger)),
        ),
      ],
    ),
  );
  return result ?? false;
}
