class User {
  final String? id;
  final String name;
  final String email;
  final String role;
  final String token;
  final String? phone;
  final String? address;

  User({
    this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.token,
    this.phone,
    this.address,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    final userData = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : <String, dynamic>{};
    return User(
      id: (userData['_id'] ?? userData['id'])?.toString(),
      name: userData['name']?.toString() ?? '',
      email: userData['email']?.toString() ?? '',
      role: userData['role']?.toString() ?? 'user',
      token: json['token']?.toString() ?? '',
      phone: userData['phone']?.toString(),
      address: userData['address']?.toString(),
    );
  }
}
