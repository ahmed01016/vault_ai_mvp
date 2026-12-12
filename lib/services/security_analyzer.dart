import 'dart:math';

import '../models/password_entry.dart';

/// Result of the local, offline analysis for one password.
class PasswordHealth {
  const PasswordHealth({
    required this.score,
    required this.bits,
    required this.weak,
    required this.issueCodes,
  });

  final int score;
  final double bits;
  final bool weak;
  final List<String> issueCodes;

  bool get strong => score >= 66;
}

class VaultHealth {
  const VaultHealth({
    required this.score,
    required this.weakCount,
    required this.reusedCount,
    required this.strongCount,
    required this.byId,
    required this.reusedIds,
  });

  final int score;
  final int weakCount;
  final int reusedCount;
  final int strongCount;
  final Map<String, PasswordHealth> byId;
  final Set<String> reusedIds;

  bool get hasReuse => reusedCount > 0;

  static const empty = VaultHealth(
    score: 0,
    weakCount: 0,
    reusedCount: 0,
    strongCount: 0,
    byId: {},
    reusedIds: {},
  );

  static VaultHealth of(List<PasswordEntry> entries) {
    if (entries.isEmpty) return empty;

    final counts = <String, int>{};
    for (final entry in entries) {
      if (entry.password.isEmpty) continue;
      counts[entry.password] = (counts[entry.password] ?? 0) + 1;
    }
    final reusedIds = <String>{
      for (final entry in entries)
        if ((counts[entry.password] ?? 0) > 1) entry.id,
    };

    final byId = <String, PasswordHealth>{};
    var weak = 0;
    var strong = 0;
    var reuseGroups = 0;
    var penalty = 0.0;
    final seenGroups = <String>{};

    for (final entry in entries) {
      final health = analyse(entry.password);
      byId[entry.id] = health;
      if (health.weak) weak++;
      if (health.strong) strong++;
      if (reusedIds.contains(entry.id)) {
        if (seenGroups.add(entry.password)) reuseGroups++;
      }
      penalty += (100 - health.score) * 0.35;
    }

    var score = 100.0;
    score -= min(penalty, 45);
    score -= weak * 6.0;
    score -= reuseGroups * 9.0;
    score -= entries.length < 3 ? 6 : 0;
    score = score.clamp(0, 100);

    return VaultHealth(
      score: score.round(),
      weakCount: weak,
      reusedCount: reusedIds.length,
      strongCount: strong,
      byId: byId,
      reusedIds: reusedIds,
    );
  }

  static PasswordHealth analyse(String password) {
    final issues = <String>[];
    if (password.isEmpty) {
      return const PasswordHealth(score: 0, bits: 0, weak: true, issueCodes: ['empty']);
    }

    var classes = 0;
    if (RegExp(r'[a-z]').hasMatch(password)) classes += 26;
    if (RegExp(r'[A-Z]').hasMatch(password)) classes += 26;
    if (RegExp(r'[0-9]').hasMatch(password)) classes += 10;
    if (RegExp(r'[^a-zA-Z0-9]').hasMatch(password)) classes += 32;
    classes = max(classes, 2);

    var bits = password.length * (log(classes) / ln2);

    if (password.length < 8) issues.add('short');
    if (password.length < 12) issues.add('under12');
    if (!RegExp(r'[A-Z]').hasMatch(password)) issues.add('noUpper');
    if (!RegExp(r'[0-9]').hasMatch(password)) issues.add('noDigit');
    if (!RegExp(r'[^a-zA-Z0-9]').hasMatch(password)) issues.add('noSymbol');
    if (RegExp(r'^(.)\1+$').hasMatch(password)) {
      issues.add('repeatedChar');
      bits = bits * 0.25;
    }
    if (RegExp(r'(.)\1{2,}').hasMatch(password)) {
      issues.add('tripleRepeat');
      bits = bits * 0.6;
    }
    if (_hasSequence(password)) {
      issues.add('sequence');
      bits = bits * 0.75;
    }
    final lower = password.toLowerCase();
    for (final common in _commonWords) {
      if (lower.contains(common)) {
        issues.add('commonWord');
        bits = bits * 0.6;
        break;
      }
    }
    if (RegExp(r'^\d+$').hasMatch(password)) {
      issues.add('digitsOnly');
      bits = bits * 0.5;
    }

    final score = (bits / 1.05).clamp(0, 100).round();
    final weak = bits < 50 || issues.contains('repeatedChar') || issues.contains('digitsOnly');
    return PasswordHealth(score: score, bits: bits, weak: weak, issueCodes: issues);
  }

  static const List<String> _commonWords = [
    'password', 'qwerty', '123456', '111111', 'iloveyou', 'admin', 'welcome',
    'monkey', 'dragon', 'letmein', 'football', 'abc123', 'master', 'sunshine',
  ];

  static bool _hasSequence(String value) {
    final lower = value.toLowerCase();
    for (var i = 0; i + 2 < lower.length; i++) {
      final a = lower.codeUnitAt(i);
      final b = lower.codeUnitAt(i + 1);
      final c = lower.codeUnitAt(i + 2);
      if (b - a == 1 && c - b == 1) return true;
      if (a - b == 1 && b - c == 1) return true;
    }
    return false;
  }

  /// Label bucket used by the strength meter: 0..4.
  static int bucketOf(String password) {
    final score = analyse(password).score;
    if (password.isEmpty) return 0;
    if (score >= 85) return 4;
    if (score >= 66) return 3;
    if (score >= 46) return 2;
    if (score >= 25) return 1;
    return 0;
  }
}
