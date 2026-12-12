import 'package:flutter/material.dart';

import '../app/l10n.dart';
import '../app/session.dart';
import '../app/theme.dart';
import 'home_screen.dart';
import 'security_screen.dart';
import 'settings_screen.dart';
import 'vault_screen.dart';

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key, required this.session});

  final Session session;

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int _index = 0;

  void _select(int index) {
    if (_index == index) return;
    setState(() => _index = index);
    if (index == 2) widget.session.markChecked();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final pages = [
      HomeScreen(session: widget.session, onSelectTab: _select),
      VaultScreen(session: widget.session),
      SecurityScreen(session: widget.session),
      SettingsScreen(session: widget.session),
    ];

    return Scaffold(
      extendBody: true,
      body: Container(
        decoration: BoxDecoration(gradient: p.screenGradient),
        child: IndexedStack(index: _index, children: pages),
      ),
      bottomNavigationBar: _BottomBar(index: _index, onSelect: _select),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final items = [
      (Icons.home_rounded, 'tabHome'),
      (Icons.lock_rounded, 'tabVault'),
      (Icons.auto_awesome_rounded, 'tabAssistant'),
      (Icons.settings_rounded, 'tabSettings'),
    ];

    return SafeArea(
      top: false,
      child: Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 10),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        color: p.isDark ? const Color(0xFF0D1424).withValues(alpha: 0.96) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: p.stroke),
        boxShadow: p.softShadow,
      ),
      child: Row(
        children: List.generate(items.length, (i) {
          final selected = i == index;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelect(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  color: selected ? p.primary.withValues(alpha: 0.14) : Colors.transparent,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      items[i].$1,
                      size: 21,
                      color: selected ? p.primary : p.textDim,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.t(items[i].$2),
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                        color: selected ? p.primary : p.textDim,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    ),
    );
  }
}
