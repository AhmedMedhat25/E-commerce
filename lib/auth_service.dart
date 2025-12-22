import 'dart:convert';
import 'package:ecommerce/user_model.dart';
import 'package:ecommerce/auth_storage.dart';
import 'package:http/http.dart' as http;

class AuthService {
  // ================= API URLs =================
  final String baseUrl = "https://ecommerce.routemisr.com/api/v1";

  // ================= HELPERS =================
  Future<Map<String, String>> _getAuthHeaders() async {
    final token = await AuthStorage.getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'token': token, // API specifically looks for 'token' key
    };
  }

  // ================= LOGIN =================
  Future<User> login({required String email, required String password}) async {
    final response = await http.post(
      Uri.parse("$baseUrl/auth/signin"),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({"email": email, "password": password}),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['message'] == 'success') {
      final user = User.fromJson({
        'user': data['user'],
        'token': data['token'],
      });
      // Automatically save data upon success
      await AuthStorage.saveToken(data['token']);
      await AuthStorage.saveName(user.name ?? '');
      await AuthStorage.savePhone(user.phone ?? '');
      return user;
    } else {
      throw Exception(data['message'] ?? 'Login failed');
    }
  }

  // ================= REGISTER =================
  Future<User> register({
    required String name,
    required String email,
    required String password,
    required String rePassword,
    required String phone,
  }) async {
    final response = await http.post(
      Uri.parse("$baseUrl/auth/signup"),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        "name": name,
        "email": email,
        "password": password,
        "rePassword": rePassword,
        "phone": phone,
      }),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['message'] == 'success') {
      await AuthStorage.saveToken(data['token']);
      return User.fromJson({
        'user': data['user'],
        'token': data['token'],
      });
    } else {
      throw Exception(data['message'] ?? 'Registration failed');
    }
  }

  // ================= GET PROFILE =================
  Future<User> getProfile() async {
    final response = await http.get(
      Uri.parse("$baseUrl/users/getMe"),
      headers: await _getAuthHeaders(),
    );

    final data = jsonDecode(response.body);

    // RouteMisr returns user data inside a 'data' object for getMe
    if (response.statusCode == 200) {
      final token = await AuthStorage.getToken();
      return User.fromJson({
        'user': data['data'],
        'token': token,
      });
    } else {
      throw Exception(data['message'] ?? 'Failed to load profile');
    }
  }

  // ================= ADDRESSES =================
  Future<String> getShippingAddress() async {
    final response = await http.get(
      Uri.parse("$baseUrl/addresses"),
      headers: await _getAuthHeaders(),
    );

    final data = jsonDecode(response.body);
    if (response.statusCode == 200 && (data['data'] as List).isNotEmpty) {
      // Returns the first address found
      return data['data'][0]['details'] ?? "No details provided";
    }
    return "No address found";
  }

  Future<void> addAddress({required String details, required String phone, required String city}) async {
    final response = await http.post(
      Uri.parse("$baseUrl/addresses"),
      headers: await _getAuthHeaders(),
      body: jsonEncode({
        "name": "Home",
        "details": details,
        "phone": phone,
        "city": city,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to update address');
    }
  }

  // ================= UPDATE PROFILE =================
  Future<void> updateProfile({required String name, required String phone}) async {
    final response = await http.put(
      Uri.parse("$baseUrl/users/updateMe"),
      headers: await _getAuthHeaders(),
      body: jsonEncode({
        "name": name,
        "phone": phone,
      }),
    );

    if (response.statusCode != 200) {
      final data = jsonDecode(response.body);
      throw Exception(data['message'] ?? 'Update failed');
    }
  }

  // ================= CHANGE PASSWORD =================
  Future<void> changePassword({required String currentPass, required String newPass}) async {
    final response = await http.put(
      Uri.parse("$baseUrl/users/changeMyPassword"),
      headers: await _getAuthHeaders(),
      body: jsonEncode({
        "currentPassword": currentPass,
        "password": newPass,
        "rePassword": newPass,
      }),
    );

    if (response.statusCode != 200) {
      final data = jsonDecode(response.body);
      throw Exception(data['message'] ?? 'Password change failed');
    }
  }
}



