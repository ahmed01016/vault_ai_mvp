enum EntryCategory { email, banks, social, other }

extension EntryCategoryX on EntryCategory {
  String get id => name;

  static EntryCategory parse(String? raw) {
    switch (raw) {
      case 'email':
        return EntryCategory.email;
      case 'banks':
        return EntryCategory.banks;
      case 'social':
        return EntryCategory.social;
      default:
        return EntryCategory.other;
    }
  }
}

class PasswordEntry {
  const PasswordEntry({
    required this.id,
    required this.title,
    required this.username,
    required this.password,
    required this.website,
    this.notes = '',
    this.category = EntryCategory.other,
    this.favorite = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String username;
  final String password;
  final String website;
  final String notes;
  final EntryCategory category;
  final bool favorite;
  final DateTime createdAt;
  final DateTime updatedAt;

  PasswordEntry copyWith({
    String? title,
    String? username,
    String? password,
    String? website,
    String? notes,
    EntryCategory? category,
    bool? favorite,
    DateTime? updatedAt,
  }) => PasswordEntry(
    id: id,
    title: title ?? this.title,
    username: username ?? this.username,
    password: password ?? this.password,
    website: website ?? this.website,
    notes: notes ?? this.notes,
    category: category ?? this.category,
    favorite: favorite ?? this.favorite,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'username': username,
    'password': password,
    'website': website,
    'notes': notes,
    'category': category.id,
    'favorite': favorite,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  /// Tolerant reader: entries written by the previous build only had
  /// id/title/username/password/website.
  factory PasswordEntry.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    return PasswordEntry(
      id: (json['id'] as String?) ?? 'legacy-${json.hashCode}',
      title: (json['title'] as String?) ?? '',
      username: (json['username'] as String?) ?? '',
      password: (json['password'] as String?) ?? '',
      website: (json['website'] as String?) ?? '',
      notes: (json['notes'] as String?) ?? '',
      category: EntryCategoryX.parse(json['category'] as String?),
      favorite: (json['favorite'] as bool?) ?? false,
      createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ?? now,
      updatedAt: DateTime.tryParse((json['updatedAt'] as String?) ?? '') ?? now,
    );
  }

  /// Host name used for the favicon and for guessing a category.
  String get domain {
    var value = website.trim();
    if (value.isEmpty) return '';
    value = value.replaceFirst(RegExp(r'^[a-zA-Z]+://'), '');
    value = value.split('/').first;
    value = value.split('?').first;
    return value.toLowerCase();
  }

  String get initials {
    final clean = title.trim().replaceAll(RegExp(r'[^\p{L}\p{N} ]', unicode: true), '');
    if (clean.isEmpty) return '?';
    final parts = clean.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length == 1) {
      return parts.first.characters(2).toUpperCase();
    }
    return (parts[0].characters(1) + parts[1].characters(1)).toUpperCase();
  }

  bool matches(String query) {
    if (query.trim().isEmpty) return true;
    final q = query.toLowerCase().trim();
    return title.toLowerCase().contains(q) ||
        username.toLowerCase().contains(q) ||
        website.toLowerCase().contains(q) ||
        notes.toLowerCase().contains(q);
  }
}

extension on String {
  String characters(int count) =>
      length <= count ? this : substring(0, count);
}
