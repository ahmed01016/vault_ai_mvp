class PasswordEntry {
  const PasswordEntry({
    required this.id,
    required this.title,
    required this.username,
    required this.password,
    required this.website,
  });

  final String id;
  final String title;
  final String username;
  final String password;
  final String website;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'username': username,
    'password': password,
    'website': website,
  };

  factory PasswordEntry.fromJson(Map<String, dynamic> json) => PasswordEntry(
    id: json['id'] as String,
    title: json['title'] as String,
    username: json['username'] as String,
    password: json['password'] as String,
    website: json['website'] as String,
  );
}
