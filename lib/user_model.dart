// user_model.dart

class User {
  final String name;
  final String email;
  final String role;
  final String token;
  final String? phone;
  final String? address;

  User({
    required this.name,
    required this.email,
    required this.role,
    required this.token,
    this.phone,
    this.address,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      // The user details are nested under the 'user' key
      name: json['user']['name'] as String,
      email: json['user']['email'] as String,
      role: json['user']['role'] as String,
      // The token is at the top level
      token: json['token'] as String,
    );
  }
}
