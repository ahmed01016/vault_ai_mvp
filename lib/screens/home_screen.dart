import 'package:flutter/material.dart';

import '../models/password_entry.dart';
import '../services/ai_security_service.dart';
import '../services/password_generator.dart';
import '../services/vault_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _vault = VaultService();
  bool _loading = true;
  String _generated = '';
  String _analysis = '';
  String _vaultError = '';

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      await _vault.load();
    } catch (_) {
      _vaultError = 'Could not unlock/read the local vault.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _addDemoEntry() async {
    const title = 'Example account';
    try {
      await _vault.add(
        title: title,
        username: 'example@example.com',
        password: PasswordGenerator.generate(),
        website: 'https://example.com',
      );
      if (mounted) {
        setState(() {
          _vaultError = '';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _vaultError = 'Could not save the entry.';
        });
      }
    }
  }

  void _generate() {
    final value = PasswordGenerator.generate();
    final result = AISecurityService.analyze(value);
    setState(() {
      _generated = value;
      _analysis = '${result['rating']} — ${result['score']}/100';
    });
  }

  Future<void> _delete(PasswordEntry entry) async {
    await _vault.delete(entry.id);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('VAULT AI'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Icon(Icons.shield_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addDemoEntry,
        icon: const Icon(Icons.add),
        label: const Text('Add demo entry'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Your digital security',
                  style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                const Text('Offline-first password vault'),
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        const Icon(Icons.lock, size: 38),
                        const SizedBox(width: 16),
                        const Expanded(child: Text('Encrypted local accounts')),
                        Text(
                          '${_vault.entries.length}',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _generate,
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text('Generate secure password'),
                ),
                if (_generated.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: SelectableText(_generated),
                    ),
                  ),
                  Text(_analysis),
                ],
                const SizedBox(height: 24),
                const Text(
                  'Saved accounts',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                if (_vault.entries.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text('No saved accounts yet.'),
                  ),
                ..._vault.entries.map((entry) => Card(
                      child: ListTile(
                        leading: const Icon(Icons.key),
                        title: Text(entry.title),
                        subtitle: Text(entry.username),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _delete(entry),
                        ),
                      ),
                    )),
                if (_vaultError.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(_vaultError,
                        style: const TextStyle(color: Colors.orangeAccent)),
                  ),
              ],
            ),
    );
  }
}
