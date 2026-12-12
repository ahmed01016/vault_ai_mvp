import 'package:flutter/material.dart';

import '../app/l10n.dart';
import '../app/session.dart';
import '../app/theme.dart';
import '../models/password_entry.dart';
import '../services/clipboard_service.dart';
import '../services/password_generator.dart';
import '../widgets/entry_tile.dart';
import '../widgets/ui.dart';

class EntryFormScreen extends StatefulWidget {
  const EntryFormScreen({
    super.key,
    required this.session,
    this.entry,
    this.initialPassword,
  });

  final Session session;
  final PasswordEntry? entry;
  final String? initialPassword;

  @override
  State<EntryFormScreen> createState() => _EntryFormScreenState();
}

class _EntryFormScreenState extends State<EntryFormScreen> {
  late final TextEditingController _title;
  late final TextEditingController _username;
  late final TextEditingController _password;
  late final TextEditingController _website;
  late final TextEditingController _notes;
  bool _favorite = false;
  late EntryCategory _category;
  bool _obscure = true;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.entry != null;

  @override
  void initState() {
    super.initState();
    final entry = widget.entry;
    _title = TextEditingController(text: entry?.title ?? '');
    _username = TextEditingController(text: entry?.username ?? '');
    _password = TextEditingController(text: entry?.password ?? widget.initialPassword ?? '');
    _website = TextEditingController(text: entry?.website ?? '');
    _notes = TextEditingController(text: entry?.notes ?? '');
    _favorite = entry?.favorite ?? false;
    _category = entry?.category ?? EntryCategory.other;
  }

  @override
  void dispose() {
    _title.dispose();
    _username.dispose();
    _password.dispose();
    _website.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    final password = _password.text;
    if (title.isEmpty) {
      setState(() => _error = context.t('required'));
      return;
    }
    if (password.isEmpty) {
      setState(() => _error = context.t('required'));
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      if (_isEdit) {
        await widget.session.updateEntry(
          widget.entry!.copyWith(
            title: title,
            username: _username.text.trim(),
            password: password,
            website: _website.text.trim(),
            notes: _notes.text.trim(),
            category: _category,
            favorite: _favorite,
            updatedAt: DateTime.now(),
          ),
        );
      } else {
        final entry = widget.session.buildEntry(
          title: title,
          username: _username.text.trim(),
          password: password,
          website: _website.text.trim(),
          notes: _notes.text.trim(),
          category: _category,
          favorite: _favorite,
        );
        await widget.session.addEntry(entry);
      }
      if (!mounted) return;
      showSnack(context, context.t('saved'));
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = context.t('saveFailed');
      });
    }
  }

  void _generate() {
    final value = PasswordGenerator.generate(length: 18);
    _password.text = value;
    setState(() => _obscure = false);
    ClipboardService.copySecret(value);
    showSnack(context, context.t('copiedClears'));
  }

  Future<void> _delete() async {
    final entry = widget.entry;
    if (entry == null) return;
    final confirmed = await confirmDelete(context);
    if (!confirmed) return;
    await widget.session.deleteEntry(entry.id);
    if (!mounted) return;
    showSnack(context, context.t('deleted'));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final preview = PasswordEntry(
      id: 'preview',
      title: _title.text,
      username: _username.text,
      password: _password.text,
      website: _website.text,
      category: _category,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(_isEdit ? context.t('editAccount') : context.t('newAccount')),
      ),
      body: Container(
        decoration: BoxDecoration(gradient: p.screenGradient),
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
            children: [
              Center(
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: p.surfaceAlt,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: p.stroke),
                      ),
                      child: SiteAvatar(entry: preview, size: 56),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.t('iconFromSite'),
                      style: TextStyle(fontSize: 11, color: p.textDim),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              FieldLabel(context.t('accountName')),
              TextField(
                controller: _title,
                textInputAction: TextInputAction.next,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(hintText: 'Google, Facebook, ...'),
              ),
              FieldLabel(context.t('username')),
              TextField(
                controller: _username,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(hintText: 'user@gmail.com'),
              ),
              FieldLabel(context.t('password')),
              TextField(
                controller: _password,
                obscureText: _obscure,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: '••••••••',
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: () => setState(() => _obscure = !_obscure),
                        icon: Icon(
                          _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                          size: 19,
                          color: p.textDim,
                        ),
                      ),
                      IconButton(
                        onPressed: _generate,
                        tooltip: context.t('generate'),
                        icon: Icon(Icons.auto_awesome_rounded, size: 19, color: p.primary),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              StrengthBar(password: _password.text, showLabel: false),
              FieldLabel(context.t('website')),
              TextField(
                controller: _website,
                keyboardType: TextInputType.url,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(hintText: 'https://google.com'),
              ),
              FieldLabel(context.t('category')),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final category in EntryCategory.values)
                    PillChip(
                      label: _categoryLabel(context, category),
                      selected: _category == category,
                      onTap: () => setState(() => _category = category),
                    ),
                ],
              ),
              Row(
                children: [
                  Icon(
                    _favorite ? Icons.star_rounded : Icons.star_border_rounded,
                    size: 20,
                    color: _favorite ? p.warn : p.textDim,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      context.t('favourites'),
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: p.text),
                    ),
                  ),
                  Switch(
                    value: _favorite,
                    onChanged: (value) => setState(() => _favorite = value),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              FieldLabel(context.t('notes')),
              TextField(
                controller: _notes,
                maxLines: 3,
                decoration: const InputDecoration(hintText: '...'),
              ),
              if (_error != null) ...[
                const SizedBox(height: 14),
                Text(_error!, style: TextStyle(fontSize: 12.5, color: p.danger)),
              ],
              const SizedBox(height: 24),
              GradientButton(
                label: context.t('save'),
                icon: Icons.check_rounded,
                busy: _saving,
                onPressed: _saving ? null : _save,
              ),
              if (_isEdit) ...[
                const SizedBox(height: 12),
                SoftButton(
                  label: context.t('delete'),
                  icon: Icons.delete_outline_rounded,
                  danger: true,
                  onPressed: _delete,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _categoryLabel(BuildContext context, EntryCategory category) {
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
}
