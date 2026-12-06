import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:ecommerce/auth_service.dart';
import 'package:ecommerce/auth_storage.dart';

class OrderService {
  static const String _baseUrl = "https://ecommerce.routemisr.com/api/v1";
  final AuthService _authService = AuthService();

  Future<List<dynamic>> fetchUserOrders() async {
    final token = await AuthStorage.getToken();
    if (token == null || token.isEmpty) {
      throw Exception("User not authenticated. Please log in.");
    }

    final userId = await _authService.getCurrentUserId();

    final response = await http.get(
      Uri.parse("$_baseUrl/orders/user/$userId"),
      headers: {'token': token},
    );

    if (response.statusCode == 401) {
      await AuthStorage.clearUserData();
      throw Exception('Session expired. Please log in again.');
    }

    if (response.statusCode == 404) {
      return [];
    }

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      List<dynamic> orders = [];
      if (decoded is List) {
        orders = List<dynamic>.from(decoded);
      } else if (decoded is Map && decoded['data'] is List) {
        orders = List<dynamic>.from(decoded['data'] as List);
      }

      // Sort newest orders first
      orders.sort((a, b) {
        final dateA = DateTime.tryParse(a['createdAt']?.toString() ?? '');
        final dateB = DateTime.tryParse(b['createdAt']?.toString() ?? '');
        if (dateA == null && dateB == null) return 0;
        if (dateA == null) return 1;
        if (dateB == null) return -1;
        return dateB.compareTo(dateA);
      });

      return orders;
    } else {
      throw Exception('Failed to load orders (Status ${response.statusCode})');
    }
  }
}
