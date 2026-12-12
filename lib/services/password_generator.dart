import 'dart:math';

class PasswordGenerator {
  static String generate({
    int length = 20,
    bool uppercase = true,
    bool lowercase = true,
    bool numbers = true,
    bool symbols = true,
  }) {
    const upper = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
    const lower = 'abcdefghijkmnopqrstuvwxyz';
    const digits = '23456789';
    const special = r'!@#$%^&*()-_=+';

    final groups = <String>[
      if (uppercase) upper,
      if (lowercase) lower,
      if (numbers) digits,
      if (symbols) special,
    ];
    if (length < 8 || length > 128 || groups.isEmpty || length < groups.length) {
      throw ArgumentError('Choose 8–128 characters and at least one character set.');
    }

    final random = Random.secure();
    final all = groups.join();
    final result = <String>[
      for (final group in groups) group[random.nextInt(group.length)],
      for (var i = groups.length; i < length; i++) all[random.nextInt(all.length)],
    ];

    // Fisher–Yates shuffle using a cryptographically secure RNG.
    for (var i = result.length - 1; i > 0; i--) {
      final j = random.nextInt(i + 1);
      final temp = result[i];
      result[i] = result[j];
      result[j] = temp;
    }
    return result.join();
  }
}
