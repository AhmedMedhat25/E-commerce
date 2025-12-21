import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:ecommerce/auth_storage.dart';

class CartService {
  final String cartApiUrl = "https://ecommerce.routemisr.com/api/v1/cart";

  // Add a product to the cart
  Future<Map<String, dynamic>> addProductToCart(String productId) async {
    final token = await AuthStorage.getToken();

    if (token == null) {
      throw Exception('Authentication token not found. Please log in.');
    }

    final response = await http.post(
      Uri.parse(cartApiUrl),
      headers: {'Content-Type': 'application/json', 'token': token},
      body: jsonEncode({"productId": productId}),
    );

    final data = jsonDecode(response.body);

    if ((response.statusCode == 200 || response.statusCode == 201) &&
        data['status'] == 'success') {
      return data;
    } else {
      throw Exception(data['message'] ?? 'Failed to add product to cart.');
    }
  }

  // Remove a product from the cart
  Future<Map<String, dynamic>> removeProductFromCart(String productId) async {
    final token = await AuthStorage.getToken();

    if (token == null) {
      throw Exception('Authentication token not found. Please log in.');
    }

    final response = await http.delete(
      Uri.parse('$cartApiUrl/$productId'),
      headers: {'Content-Type': 'application/json', 'token': token},
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['status'] == 'success') {
      return data;
    } else {
      throw Exception(data['message'] ?? 'Failed to remove product from cart.');
    }
  }

  // Update product quantity in the cart
  Future<Map<String, dynamic>> updateProductQuantity(
      String productId, int count) async {
    final token = await AuthStorage.getToken();

    if (token == null) {
      throw Exception('Authentication token not found. Please log in.');
    }

    final response = await http.put(
      Uri.parse('$cartApiUrl/$productId'),
      headers: {'Content-Type': 'application/json', 'token': token},
      body: jsonEncode({"count": count}),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['status'] == 'success') {
      return data;
    } else {
      throw Exception(data['message'] ?? 'Failed to update product quantity.');
    }
  }

  // Fetch cart details
  Future<Map<String, dynamic>> getCart() async {
    final token = await AuthStorage.getToken();

    if (token == null) {
      throw Exception('Authentication token not found. Please log in.');
    }

    final response = await http.get(
      Uri.parse(cartApiUrl),
      headers: {'Content-Type': 'application/json', 'token': token},
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['status'] == 'success') {
      return data;
    } else if (response.statusCode == 404) {
      // Cart empty or not found
      return data;
    } else {
      throw Exception(data['message'] ?? 'Failed to retrieve cart.');
    }
  }
}

