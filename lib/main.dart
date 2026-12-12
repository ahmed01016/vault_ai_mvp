import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app/l10n.dart';
import 'app/session.dart';
import 'app/theme.dart';
import 'screens/create_master_screen.dart';
import 'screens/recovery_screen.dart';
import 'screens/shell_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/unlock_screen.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final session = Session();
  runApp(VaultAiApp(session: session));
  session.boot();
}

class VaultAiApp extends StatefulWidget {
  const VaultAiApp({super.key, required this.session});

  final Session session;

  @override
  State<VaultAiApp> createState() => _VaultAiAppState();
}

class _VaultAiAppState extends State<VaultAiApp> {
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([widget.session, L10n.current]),
      builder: (context, _) {
        final session = widget.session;
        final palette =
            session.settings.themeMode == ThemeMode.light ? Palette.light : Palette.dark;
        return MaterialApp(
          title: 'Vault AI',
          debugShowCheckedModeBanner: false,
          navigatorKey: appNavigatorKey,
          theme: buildTheme(palette),
          locale: Locale(session.settings.lang),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) =>
              SessionScope(session: session, child: child ?? const SizedBox.shrink()),
          home: AppRoot(session: session),
        );
      },
    );
  }
}

/// Exposes the [Session] to the widget tree; dependants rebuild on change.
class SessionScope extends InheritedNotifier<Session> {
  const SessionScope({super.key, required Session session, required super.child})
      : super(notifier: session);

  static Session of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SessionScope>();
    assert(scope != null, 'SessionScope is missing above this widget');
    return scope!.notifier!;
  }
}

class AppRoot extends StatefulWidget {
  const AppRoot({super.key, required this.session});

  final Session session;

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> with WidgetsBindingObserver {
  bool _splashDone = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.session.addListener(_onSessionChanged);
    Future<void>.delayed(const Duration(milliseconds: 1900), () {
      if (mounted) setState(() => _splashDone = true);
    });
  }

  @override
  void dispose() {
    widget.session.removeListener(_onSessionChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Locking must not leave an open sub-screen (generator, entry form, backup)
  /// sitting on top of the unlock screen.
  void _onSessionChanged() {
    if (widget.session.status != VaultStatus.unlocked) {
      appNavigatorKey.currentState?.popUntil((route) => route.isFirst);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden || state == AppLifecycleState.paused) {
      widget.session.lock(reason: LockReason.auto);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    Widget screen;
    if (session.recoveryMode) {
      screen = RecoveryScreen(key: const ValueKey('recovery'), session: session);
    } else if (!_splashDone || session.status == VaultStatus.booting) {
      screen = const SplashScreen(key: ValueKey('splash'));
    } else {
      switch (session.status) {
        case VaultStatus.needsSetup:
          screen = CreateMasterScreen(key: const ValueKey('setup'), session: session);
        case VaultStatus.locked:
          screen = UnlockScreen(key: const ValueKey('unlock'), session: session);
        case VaultStatus.unlocked:
          screen = ShellScreen(key: const ValueKey('shell'), session: session);
        case VaultStatus.booting:
          screen = const SplashScreen(key: ValueKey('splash'));
      }
    }

    return Listener(
      onPointerDown: (_) => session.touch(),
      onPointerSignal: (_) => session.touch(),
      behavior: HitTestBehavior.translucent,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 420),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: screen,
      ),
    );
  }
}
