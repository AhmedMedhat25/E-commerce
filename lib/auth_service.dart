// auth_service.dart

import 'dart:convert';
import 'package:ecommerce/user_model.dart';
import 'package:ecommerce/auth_storage.dart';
import 'package:http/http.dart' as http;

class AuthService {
  // ================= API URLs =================
  final String loginApiUrl =
      "https://ecommerce.routemisr.com/api/v1/auth/signin";

  final String registerApiUrl =
      "https://ecommerce.routemisr.com/api/v1/auth/signup";

  final String profileApiUrl =
      "https://ecommerce.routemisr.com/api/v1/users/getMe";

  final String updateProfileApiUrl =
      "https://ecommerce.routemisr.com/api/v1/users/updateMe";

  final String changePasswordApiUrl =
      "https://ecommerce.routemisr.com/api/v1/users/changeMyPassword";

  // ================= LOGIN =================
  Future<User> login({
    required String email,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse(loginApiUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({"email": email, "password": password}),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['message'] == 'success') {
      return User.fromJson({
        'user': data['user'],
        'token': data['token'],
      });
    } else {
      String errorMessage =
          data['message'] ?? 'Login failed. Please check your credentials.';

      if (data['errors'] != null && data['errors']['msg'] != null) {
        errorMessage = data['errors']['msg'];
      }

      throw Exception(errorMessage);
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
      Uri.parse(registerApiUrl),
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
      return User.fromJson({
        'user': data['user'],
        'token': data['token'],
      });
    } else {
      String errorMessage = 'Registration failed. Please try again.';

      if (data['message'] != null) {
        errorMessage = data['message'];
      }

      if (data['errors'] != null && data['errors']['msg'] != null) {
        errorMessage = data['errors']['msg'];
      }

      throw Exception(errorMessage);
    }
  }

  // ================= GET PROFILE =================
  Future<User> getProfile() async {
    final token = await AuthStorage.getToken();

    if (token == null) {
      throw Exception('User not authenticated');
    }

    final response = await http.get(
      Uri.parse(profileApiUrl),
      headers: {
        'Content-Type': 'application/json',
        'token': token,
      },
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['message'] == 'success') {
      return User.fromJson({
        'user': data['user'],
        'token': token,
      });
    } else {
      throw Exception(data['message'] ?? 'Failed to load profile');
    }
  }

  // ================= UPDATE PROFILE =================
  Future<void> updateProfile({
    required String name,
    required String phone,
    required String address,
  }) async {
    final token = await AuthStorage.getToken();

    if (token == null) {
      throw Exception('User not authenticated');
    }

    final response = await http.put(
      Uri.parse(updateProfileApiUrl),
      headers: {
        'Content-Type': 'application/json',
        'token': token,
      },
      body: jsonEncode({
        "name": name,
        "phone": phone,
        "address": address,
      }),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['message'] == 'success') {
      return;
    } else {
      String errorMessage = 'Failed to update profile';

      if (data['message'] != null) {
        errorMessage = data['message'];
      }

      throw Exception(errorMessage);
    }
  }

  // ================= CHANGE PASSWORD =================
  Future<void> changePassword({
    required String currentPass,
    required String newPass,
  }) async {
    final token = await AuthStorage.getToken();

    if (token == null) {
      throw Exception('User not authenticated');
    }

    final response = await http.put(
      Uri.parse(changePasswordApiUrl),
      headers: {
        'Content-Type': 'application/json',
        'token': token,
      },
      body: jsonEncode({
        "currentPassword": currentPass,
        "password": newPass,
        "rePassword": newPass,
      }),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['message'] == 'success') {
      return;
    } else {
      String errorMessage = 'Failed to change password';

      if (data['message'] != null) {
        errorMessage = data['message'];
      }

      if (data['errors'] != null && data['errors']['msg'] != null) {
        errorMessage = data['errors']['msg'];
      }

      throw Exception(errorMessage);
    }
  }
}


