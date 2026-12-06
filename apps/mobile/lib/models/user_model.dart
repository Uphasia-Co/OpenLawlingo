/// Signed-in user. Copied from Speech Elephant's user model without the
/// speech-therapy user types.
class User {
  final String id;
  final String email;
  final String name;
  final bool guest; // local-only account (no Supabase configured)
  final DateTime createdAt;

  const User({required this.id, required this.email, required this.name, required this.createdAt, this.guest = false});

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: json['id'] as String,
        email: json['email'] as String? ?? '',
        name: json['name'] as String? ?? '',
        guest: json['guest'] == true,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      );

  Map<String, dynamic> toJson() =>
      {'id': id, 'email': email, 'name': name, 'guest': guest, 'createdAt': createdAt.toIso8601String()};
}
