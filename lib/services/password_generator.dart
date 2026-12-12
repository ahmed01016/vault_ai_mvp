import 'dart:math';

/// Password and passphrase generation with a cryptographically secure RNG.
class PasswordGenerator {
  static const String upperSet = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
  static const String lowerSet = 'abcdefghijkmnopqrstuvwxyz';
  static const String digitSet = '23456789';
  static const String symbolSet = r'!@#$%^&*()-_=+[]{};:,.?';

  static const List<String> wordList = [
    'amber', 'anchor', 'apple', 'arrow', 'atlas', 'autumn', 'bamboo', 'beacon',
    'birch', 'bison', 'blaze', 'bloom', 'breeze', 'bronze', 'cabin', 'cactus',
    'camel', 'canyon', 'carbon', 'castle', 'cedar', 'chalk', 'cherry', 'cinder',
    'cobalt', 'comet', 'coral', 'cosmic', 'cotton', 'crater', 'crimson', 'crystal',
    'dawn', 'delta', 'denim', 'diesel', 'dolphin', 'dragon', 'drift', 'dune',
    'eagle', 'ember', 'emerald', 'engine', 'falcon', 'fable', 'fern', 'fiber',
    'fjord', 'flame', 'flint', 'forest', 'fossil', 'frost', 'galaxy', 'garnet',
    'ginger', 'glacier', 'globe', 'granite', 'grape', 'harbor', 'hazel', 'heron',
    'hickory', 'hollow', 'indigo', 'island', 'ivory', 'jade', 'jasmine', 'jungle',
    'kelp', 'kernel', 'kettle', 'kite', 'lagoon', 'lantern', 'lava', 'lemon',
    'lilac', 'linen', 'lunar', 'magnet', 'mango', 'maple', 'marble', 'meadow',
    'meteor', 'mint', 'mirror', 'mist', 'monsoon', 'moss', 'nectar', 'nickel',
    'nimbus', 'north', 'oasis', 'ocean', 'olive', 'onyx', 'opal', 'orbit',
    'orchid', 'otter', 'pebble', 'pepper', 'petal', 'pine', 'pixel', 'plasma',
    'plum', 'prairie', 'prism', 'quartz', 'quill', 'rain', 'raven', 'reef',
    'river', 'robin', 'rocket', 'ruby', 'saffron', 'sage', 'sail', 'sapphire',
    'scarlet', 'shadow', 'silver', 'solar', 'sparrow', 'spruce', 'storm', 'summit',
    'sunset', 'thunder', 'tiger', 'timber', 'topaz', 'tulip', 'tundra', 'turbo',
    'umber', 'valley', 'velvet', 'violet', 'walnut', 'willow', 'winter', 'zephyr',
  ];

  static final Random _random = Random.secure();

  static String generate({
    int length = 16,
    bool uppercase = true,
    bool lowercase = true,
    bool numbers = true,
    bool symbols = true,
  }) {
    final groups = <String>[
      if (uppercase) upperSet,
      if (lowercase) lowerSet,
      if (numbers) digitSet,
      if (symbols) symbolSet,
    ];
    if (groups.isEmpty) {
      throw ArgumentError('Pick at least one character set');
    }
    final safeLength = length.clamp(groups.length, 128);
    final all = groups.join();
    final chars = <String>[
      for (final group in groups) group[_random.nextInt(group.length)],
      for (var i = groups.length; i < safeLength; i++) all[_random.nextInt(all.length)],
    ];
    for (var i = chars.length - 1; i > 0; i--) {
      final j = _random.nextInt(i + 1);
      final tmp = chars[i];
      chars[i] = chars[j];
      chars[j] = tmp;
    }
    return chars.join();
  }

  static String passphrase({
    int words = 4,
    String separator = '-',
    bool capitalise = true,
    bool addNumber = true,
  }) {
    final count = words.clamp(3, 12);
    final picked = <String>[];
    while (picked.length < count) {
      final word = wordList[_random.nextInt(wordList.length)];
      if (picked.contains(word)) continue;
      picked.add(capitalise ? '${word[0].toUpperCase()}${word.substring(1)}' : word);
    }
    final buffer = StringBuffer(picked.join(separator));
    if (addNumber) {
      buffer.write(_random.nextInt(90) + 10);
    }
    return buffer.toString();
  }
}
