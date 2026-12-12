class AISecurityService {
  /// Offline heuristic only; not a trained AI model and not a breach checker.
  static Map<String, Object> analyze(String password) {
    var score = 0;
    final issues = <String>[];

    if (password.length >= 16) {
      score += 30;
    } else if (password.length >= 12) {
      score += 20;
    } else {
      issues.add('Use at least 12–16 characters.');
    }

    if (RegExp(r'[A-Z]').hasMatch(password)) score += 15;
    else issues.add('Consider uppercase letters.');

    if (RegExp(r'[a-z]').hasMatch(password)) score += 15;
    else issues.add('Consider lowercase letters.');

    if (RegExp(r'[0-9]').hasMatch(password)) score += 15;
    else issues.add('Consider numbers.');

    if (RegExp(r'[^a-zA-Z0-9]').hasMatch(password)) score += 15;
    else issues.add('Consider symbols.');

    if (!RegExp(r'(.)\1{2,}').hasMatch(password)) score += 10;
    else issues.add('Avoid repeated characters.');

    final rating = score >= 80 ? 'Strong' : score >= 55 ? 'Fair' : 'Weak';
    return {'score': score, 'rating': rating, 'issues': issues};
  }
}
