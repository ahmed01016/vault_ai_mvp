import 'package:flutter/material.dart';

import '../app/l10n.dart';
import '../app/theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: p.screenGradient),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 3),
              AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  final t = Curves.easeInOut.transform(_controller.value);
                  return Transform.scale(scale: 0.97 + 0.05 * t, child: child);
                },
                child: _ShieldGlow(controller: _controller),
              ),
              const SizedBox(height: 42),
              Text(
                'Vault AI',
                style: TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w700,
                  color: p.text,
                  letterSpacing: -0.8,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                context.t('tagline'),
                style: TextStyle(fontSize: 14, color: p.textDim, letterSpacing: 0.2),
              ),
              const SizedBox(height: 30),
              Text(
                context.t('splashSub'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, height: 1.7, color: p.text.withValues(alpha: 0.85)),
              ),
              const Spacer(flex: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        minHeight: 4,
                        backgroundColor: p.primary.withValues(alpha: 0.15),
                        valueColor: AlwaysStoppedAnimation<Color>(p.primary),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      context.t('loading'),
                      style: TextStyle(fontSize: 12, color: p.textDim),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 44),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShieldGlow extends StatelessWidget {
  const _ShieldGlow({required this.controller});

  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(controller.value);
        return Container(
          width: 190,
          height: 190,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                p.primary.withValues(alpha: 0.30 + 0.12 * t),
                p.secondary.withValues(alpha: 0.10),
                Colors.transparent,
              ],
              stops: const [0.0, 0.55, 1.0],
            ),
          ),
          child: Center(
            child: Container(
              width: 132,
              height: 132,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [p.primary, p.secondary],
                ),
                boxShadow: [
                  BoxShadow(
                    color: p.primary.withValues(alpha: 0.45 + 0.2 * t),
                    blurRadius: 40 + 14 * t,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Stack(
                alignment: Alignment.center,
                children: [
                  Icon(Icons.shield_rounded, size: 74, color: Colors.white),
                  Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Icon(Icons.lock_rounded, size: 26, color: Color(0xFF3B2B7A)),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
