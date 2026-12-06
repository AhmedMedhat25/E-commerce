import 'dart:convert';
import 'package:ecommerce/user_model.dart';
import 'package:ecommerce/auth_storage.dart';
import 'package:http/http.dart' as http;

class AuthService {
  final String baseUrl = "https://ecommerce.routemisr.com/api/v1";

  Future<Map<String, String>> _getAuthHeaders() async {
    final token = await AuthStorage.getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'token': token,
    };
  }

  Future<void> _handleUnauthorized(int statusCode) async {
    if (statusCode == 401) {
      await AuthStorage.clearUserData();
      throw Exception('Session expired. Please log in again.');
    }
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
      await AuthStorage.saveToken(data['token']);
      if (user.id != null && user.id!.isNotEmpty) {
        await AuthStorage.saveUserId(user.id!);
      }
      await AuthStorage.saveName(user.name);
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

    if ((response.statusCode == 200 || response.statusCode == 201) &&
        data['message'] == 'success') {
      final user = User.fromJson({
        'user': data['user'],
        'token': data['token'],
      });
      await AuthStorage.saveToken(data['token']);
      if (user.id != null && user.id!.isNotEmpty) {
        await AuthStorage.saveUserId(user.id!);
      }
      await AuthStorage.saveName(user.name);
      await AuthStorage.savePhone(user.phone ?? phone);
      return user;
    } else {
      throw Exception(data['message'] ?? 'Registration failed');
    }
  }

  // ================= USER ID RESOLUTION =================
  Future<String> getCurrentUserId() async {
    final cachedId = await AuthStorage.getUserId();
    if (cachedId != null && cachedId.isNotEmpty) {
      return cachedId;
    }

    final token = await AuthStorage.getToken();
    if (token == null || token.isEmpty) {
      throw Exception('User not authenticated. Please log in.');
    }

    // Fallback: verifyToken returns decoded.id
    final verifyResp = await http.get(
      Uri.parse("$baseUrl/auth/verifyToken"),
      headers: {'token': token},
    );
    await _handleUnauthorized(verifyResp.statusCode);

    if (verifyResp.statusCode == 200) {
      final verifyData = jsonDecode(verifyResp.body);
      final id = verifyData['decoded']?['id']?.toString();
      if (id != null && id.isNotEmpty) {
        await AuthStorage.saveUserId(id);
        return id;
      }
    }

    // Secondary fallback: getMe returns data._id
    final user = await getProfile();
    if (user.id != null && user.id!.isNotEmpty) {
      await AuthStorage.saveUserId(user.id!);
      return user.id!;
    }

    throw Exception('Unable to determine user ID. Please log in again.');
  }

  // ================= GET PROFILE =================
  Future<User> getProfile() async {
    final response = await http.get(
      Uri.parse("$baseUrl/users/getMe"),
      headers: await _getAuthHeaders(),
    );

    await _handleUnauthorized(response.statusCode);
    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      final token = await AuthStorage.getToken();
      final user = User.fromJson({
        'user': data['data'],
        'token': token ?? '',
      });
      if (user.id != null && user.id!.isNotEmpty) {
        await AuthStorage.saveUserId(user.id!);
      }
      return user;
    } else {
      throw Exception(data['message'] ?? 'Failed to load profile');
    }
  }

  // ================= ADDRESSES =================
  Future<String?> getShippingAddress() async {
    final response = await http.get(
      Uri.parse("$baseUrl/addresses"),
      headers: await _getAuthHeaders(),
    );

    await _handleUnauthorized(response.statusCode);
    final data = jsonDecode(response.body);
    if (response.statusCode == 200 && data['data'] is List) {
      final addresses = data['data'] as List;
      if (addresses.isNotEmpty) {
        // Return the most recently added address
        final lastAddress = addresses.last;
        final details = lastAddress['details']?.toString().trim();
        if (details != null && details.isNotEmpty) {
          return details;
        }
      }
    }
    return null;
  }

  Future<void> addAddress({
    required String details,
    required String phone,
    required String city,
  }) async {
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

    await _handleUnauthorized(response.statusCode);
    if (response.statusCode != 200 && response.statusCode != 201) {
      final data = jsonDecode(response.body);
      throw Exception(data['message'] ?? 'Failed to update address');
    }
  }

  // ================= UPDATE PROFILE =================
  Future<void> updateProfile({
    required String name,
    required String phone,
  }) async {
    final response = await http.put(
      Uri.parse("$baseUrl/users/updateMe"),
      headers: await _getAuthHeaders(),
      body: jsonEncode({"name": name, "phone": phone}),
    );

    await _handleUnauthorized(response.statusCode);
    if (response.statusCode != 200) {
      final data = jsonDecode(response.body);
      throw Exception(data['message'] ?? 'Update failed');
    }
  }

  // ================= CHANGE PASSWORD =================
  Future<void> changePassword({
    required String currentPass,
    required String newPass,
  }) async {
    final response = await http.put(
      Uri.parse("$baseUrl/users/changeMyPassword"),
      headers: await _getAuthHeaders(),
      body: jsonEncode({
        "currentPassword": currentPass,
        "password": newPass,
        "rePassword": newPass,
      }),
    );

    await _handleUnauthorized(response.statusCode);
    final data = jsonDecode(response.body);

    if (response.statusCode != 200) {
      throw Exception(data['message'] ?? 'Password change failed');
    }

    // RouteMisr returns a new token upon password change; save it so session stays valid
    if (data['token'] != null && data['token'].toString().isNotEmpty) {
      await AuthStorage.saveToken(data['token'].toString());
    }
  }
}
