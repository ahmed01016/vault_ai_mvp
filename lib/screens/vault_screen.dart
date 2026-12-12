import 'package:flutter/material.dart';

import '../app/l10n.dart';
import '../app/session.dart';
import '../app/theme.dart';
import '../models/password_entry.dart';
import '../widgets/entry_tile.dart';
import '../widgets/ui.dart';
import 'entry_form_screen.dart';

class VaultScreen extends StatefulWidget {
  const VaultScreen({super.key, required this.session});

  final Session session;

  @override
  State<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends State<VaultScreen> {
  final _search = TextEditingController();
  EntryCategory? _category;
  bool _favouritesOnly = false;
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<PasswordEntry> get _filtered {
    final entries = [...widget.session.entries]
      ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    return entries.where((entry) {
      final byCategory = _category == null || entry.category == _category;
      final byFavourite = !_favouritesOnly || entry.favorite;
      return byCategory && byFavourite && entry.matches(_query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final session = widget.session;
    final health = session.health;
    final entries = _filtered;
    final total = session.entries.length;

    return SafeArea(
      bottom: false,
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: p.primary.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(Icons.folder_rounded, size: 18, color: p.primary),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      context.t('myVault'),
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: p.text),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: p.surfaceAlt,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: p.stroke),
                      ),
                      child: Text(
                        '$total',
                        style: TextStyle(fontSize: 11.5, color: p.textDim, fontWeight: FontWeight.w600),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: context.t('lockNow'),
                      onPressed: () => session.lock(),
                      icon: Icon(Icons.lock_outline_rounded, size: 21, color: p.textDim),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: TextField(
                  controller: _search,
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: context.t('searchHint'),
                    prefixIcon: Icon(Icons.search_rounded, size: 20, color: p.textDim),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _search.clear();
                              setState(() => _query = '');
                            },
                            icon: Icon(Icons.close_rounded, size: 18, color: p.textDim),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    PillChip(
                      label: context.t('favourites'),
                      selected: _favouritesOnly,
                      onTap: () => setState(() => _favouritesOnly = !_favouritesOnly),
                    ),
                    const SizedBox(width: 8),
                    PillChip(
                      label: context.t('catAll'),
                      selected: _category == null,
                      onTap: () => setState(() => _category = null),
                    ),
                    const SizedBox(width: 8),
                    for (final category in EntryCategory.values) ...[
                      PillChip(
                        label: _labelFor(context, category),
                        selected: _category == category,
                        onTap: () => setState(() => _category = category),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: entries.isEmpty
                    ? EmptyState(
                        icon: total == 0 ? Icons.lock_open_rounded : Icons.search_off_rounded,
                        title: total == 0 ? context.t('emptyVault') : context.t('noResults'),
                        subtitle: total == 0 ? context.t('emptyVaultSub') : '',
                        action: total == 0
                            ? GradientButton(
                                label: context.t('addAccount'),
                                icon: Icons.add_rounded,
                                expand: false,
                                height: 46,
                                onPressed: () => _openForm(context),
                              )
                            : null,
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 160),
                        itemCount: entries.length,
                        itemBuilder: (context, index) {
                          final entry = entries[index];
                          return EntryTile(
                            entry: entry,
                            weak: health.byId[entry.id]?.weak ?? false,
                            reused: health.reusedIds.contains(entry.id),
                            onOpen: () => _openForm(context, entry: entry),
                            onDelete: () => _delete(context, entry),
                            onFavorite: () => widget.session.toggleFavorite(entry),
                          );
                        },
                      ),
              ),
            ],
          ),
          Positioned(
            bottom: 96,
            right: 20,
            child: GestureDetector(
              onTap: () => _openForm(context),
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: p.accentGradient,
                  boxShadow: p.glow(alpha: 0.42, blur: 26, y: 10),
                ),
                child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _labelFor(BuildContext context, EntryCategory category) {
    switch (category) {
      case EntryCategory.email:
        return context.t('catEmail');
      case EntryCategory.banks:
        return context.t('catBanks');
      case EntryCategory.social:
        return context.t('catSocial');
      case EntryCategory.other:
        return context.t('catOther');
    }
  }

  Future<void> _openForm(BuildContext context, {PasswordEntry? entry}) async {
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
