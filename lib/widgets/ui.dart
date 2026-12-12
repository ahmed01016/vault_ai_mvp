import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app/l10n.dart';
import '../app/theme.dart';
import '../models/password_entry.dart';
import '../services/security_analyzer.dart';

void showSnack(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), duration: const Duration(seconds: 2)));
}

/// Rounded card with a faint border and, when asked, a violet glow.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.gradient,
    this.glow = false,
    this.radius = 20,
    this.onTap,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Gradient? gradient;
  final bool glow;
  final double radius;
  final VoidCallback? onTap;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? p.cardFill : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? p.stroke),
        boxShadow: glow ? p.glow(alpha: 0.28, blur: 34, y: 12) : p.softShadow,
      ),
      child: child,
    );
    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: content,
      ),
    );
  }
}

class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
    this.height = 52,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool busy;
  final double height;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final enabled = onPressed != null && !busy;
    final button = Opacity(
      opacity: enabled ? 1 : 0.55,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          gradient: p.accentGradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: enabled ? p.glow(alpha: 0.32, blur: 26, y: 10) : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: enabled ? onPressed : null,
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (busy)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                    )
                  else if (icon != null)
                    Icon(icon, size: 19, color: Colors.white),
                  if (busy || icon != null) const SizedBox(width: 10),
                  Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

class SoftButton extends StatelessWidget {
  const SoftButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 50,
    this.danger = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final color = danger ? p.danger : p.text;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Material(
        color: danger ? p.danger.withValues(alpha: 0.12) : p.surfaceAlt,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onPressed,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: danger ? p.danger.withValues(alpha: 0.4) : p.stroke),
            ),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18, color: color),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    label,
                    style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PillChip extends StatelessWidget {
  const PillChip({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          gradient: selected ? p.accentGradient : null,
          color: selected ? null : p.surfaceAlt,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: selected ? Colors.transparent : p.stroke),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : p.textDim,
          ),
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.actionLabel, this.onAction});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.text)),
          ),
          if (actionLabel != null)
            GestureDetector(
              onTap: onAction,
              child: Text(
                actionLabel!,
                style: TextStyle(fontSize: 12.5, color: p.primary, fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),
    );
  }
}

/// Circular score gauge used on the dashboard and the assistant screen.
class ScoreRing extends StatelessWidget {
  const ScoreRing({
    super.key,
    required this.score,
    this.size = 92,
    this.stroke = 9,
    this.child,
  });

  final int score;
  final double size;
  final double stroke;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final color = score >= 80 ? p.success : (score >= 55 ? p.warn : p.danger);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(
          progress: (score.clamp(0, 100)) / 100,
          color: color,
          track: p.isDark ? Colors.white.withValues(alpha: 0.10) : const Color(0xFFE2E8F5),
          stroke: stroke,
        ),
        child: Center(child: child ?? _ScoreText(score: score, color: color)),
      ),
    );
  }
}

class _ScoreText extends StatelessWidget {
  const _ScoreText({required this.score, required this.color});

  final int score;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$score',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: color, height: 1),
        ),
        Text('/100', style: TextStyle(fontSize: 11, color: context.p.textDim, height: 1.4)),
      ],
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress, required this.color, required this.track, required this.stroke});

  final double progress;
  final Color color;
  final Color track;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = (math.min(size.width, size.height) - stroke) / 2;
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = track;
    canvas.drawCircle(center, radius, trackPaint);

    final sweep = 2 * math.pi * progress.clamp(0.0, 1.0);
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: 3 * math.pi / 2,
        colors: [color.withValues(alpha: 0.55), color],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweep,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color || old.track != track || old.stroke != stroke;
}

/// Site icon with a deterministic gradient fallback built from the title.
class SiteAvatar extends StatelessWidget {
  const SiteAvatar({super.key, required this.entry, this.size = 46});

  final PasswordEntry entry;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final domain = entry.domain;
    final fallback = _Fallback(title: entry.title, size: size);
    if (domain.isEmpty) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.28),
      child: Container(
        width: size,
        height: size,
        color: p.isDark ? Colors.white.withValues(alpha: 0.06) : const Color(0xFFF1F4FB),
        child: Image.network(
          'https://www.google.com/s2/favicons?domain=$domain&sz=128',
          width: size,
          height: size,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => fallback,
          loadingBuilder: (context, child, progress) =>
              progress == null ? child : fallback,
        ),
      ),
    );
  }
}

class _Fallback extends StatelessWidget {
  const _Fallback({required this.title, required this.size});

  final String title;
  final double size;

  @override
  Widget build(BuildContext context) {
    final seed = title.isEmpty ? 0 : title.codeUnits.fold<int>(0, (a, b) => a + b);
    const gradients = [
      [Color(0xFF7B5CFF), Color(0xFF3E7BFA)],
      [Color(0xFF00C2A8), Color(0xFF2FD08A)],
      [Color(0xFFFF8A3D), Color(0xFFF5A524)],
      [Color(0xFFE45BFF), Color(0xFF7B5CFF)],
      [Color(0xFF3EC8FF), Color(0xFF2F6BFF)],
    ];
    final colors = gradients[seed % gradients.length];
    final label = title.trim().isEmpty
        ? '?'
        : title.trim().characters.first.toUpperCase();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: colors),
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: size * 0.42,
        ),
      ),
    );
  }
}

/// Five-segment strength meter plus its label.
class StrengthBar extends StatelessWidget {
  const StrengthBar({super.key, required this.password, this.showLabel = true});

  final String password;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final bucket = VaultHealth.bucketOf(password);
    final colors = [p.danger, p.danger, p.warn, p.success, const Color(0xFF20E3A0)];
    final labels = ['s_weak', 's_weak', 's_fair', 's_good', 's_excellent'];
    final active = password.isEmpty ? 0 : bucket + 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: List.generate(5, (i) {
            final on = i < active;
            return Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 6,
                margin: EdgeInsetsDirectional.only(end: i == 4 ? 0 : 6),
                decoration: BoxDecoration(
                  color: on ? colors[bucket] : (p.isDark ? Colors.white.withValues(alpha: 0.10) : const Color(0xFFE2E8F5)),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            );
          }),
        ),
        if (showLabel) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                context.t('strength'),
                style: TextStyle(fontSize: 12, color: p.textDim),
              ),
              const Spacer(),
              Text(
                password.isEmpty ? '' : context.t(labels[bucket]),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: password.isEmpty ? p.textDim : colors[bucket],
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [p.primary.withValues(alpha: 0.22), p.secondary.withValues(alpha: 0.10)],
                ),
              ),
              child: Icon(icon, size: 36, color: p.primary),
            ),
            const SizedBox(height: 18),
            Text(title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: p.text)),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: p.textDim, height: 1.5),
            ),
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.optional = false});

  final String text;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 14),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: context.p.textDim,
        ),
      ),
    );
  }
}

class BusyOverlay extends StatelessWidget {
  const BusyOverlay({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Positioned.fill(
      child: ColoredBox(
        color: p.bg.withValues(alpha: 0.72),
        child: Center(
          child: GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(strokeWidth: 2.6),
                ),
                const SizedBox(height: 14),
                Text(label, style: TextStyle(fontSize: 13, color: p.text)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
