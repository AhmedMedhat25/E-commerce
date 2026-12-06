import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:ecommerce/auth_storage.dart';

class CartService {
  final String baseUrl = "https://ecommerce.routemisr.com/api/v1/cart";
  final String orderUrl = "https://ecommerce.routemisr.com/api/v1/orders";

  /* ================= Private Headers & Auth ================= */
  Future<Map<String, String>> _getHeaders() async {
    final token = await AuthStorage.getToken();
    if (token == null || token.isEmpty) {
      throw Exception('Authentication token not found. Please log in.');
    }
    return {
      'Content-Type': 'application/json',
      'token': token,
    };
  }

  Future<void> _handleUnauthorized(int statusCode) async {
    if (statusCode == 401) {
      await AuthStorage.clearUserData();
      throw Exception('Session expired. Please log in again.');
    }
  }

  /* ================= Cart Operations ================= */

  // GET: Fetch all items in the cart
  Future<Map<String, dynamic>> getCart() async {
    final response = await http.get(
      Uri.parse(baseUrl),
      headers: await _getHeaders(),
    );

    await _handleUnauthorized(response.statusCode);
    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return data;
    } else if (response.statusCode == 404) {
      return {
        "status": "success",
        "numOfCartItems": 0,
        "data": {"products": [], "totalCartPrice": 0},
      };
    } else {
      throw Exception(data['message'] ?? 'Failed to retrieve cart.');
    }
  }

  // POST: Add a product to the cart
  // Note: RouteMisr PUT/DELETE /cart/:productId expect the Product ID (not sub-document _id)
  Future<Map<String, dynamic>> addProductToCart(
    String productId, {
    int quantity = 1,
  }) async {
    final response = await http.post(
      Uri.parse(baseUrl),
      headers: await _getHeaders(),
      body: jsonEncode({"productId": productId}),
    );

    await _handleUnauthorized(response.statusCode);
    var data = jsonDecode(response.body);

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(data['message'] ?? 'Failed to add product');
    }

    if (quantity > 1) {
      data = await updateProductQuantity(productId, quantity);
    }
    return data;
  }

  // PUT: Update item quantity in cart using Product ID
  Future<Map<String, dynamic>> updateProductQuantity(
    String productId,
    int count,
  ) async {
    if (count <= 0) {
      return removeProductFromCart(productId);
    }
    final response = await http.put(
      Uri.parse('$baseUrl/$productId'),
      headers: await _getHeaders(),
      body: jsonEncode({"count": count}),
    );

    await _handleUnauthorized(response.statusCode);
    final data = jsonDecode(response.body);
    if (response.statusCode == 200) return data;
    throw Exception(data['message'] ?? 'Failed to update quantity.');
  }

  // DELETE: Remove a specific product from the cart using Product ID
  Future<Map<String, dynamic>> removeProductFromCart(String productId) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/$productId'),
      headers: await _getHeaders(),
    );

    await _handleUnauthorized(response.statusCode);
    final data = jsonDecode(response.body);
    if (response.statusCode == 200) return data;
    throw Exception(data['message'] ?? 'Failed to remove product.');
  }

  // DELETE: Empty the entire cart
  Future<bool> clearCart() async {
    final response = await http.delete(
      Uri.parse(baseUrl),
      headers: await _getHeaders(),
    );
    await _handleUnauthorized(response.statusCode);
    return response.statusCode == 200;
  }

  /* ================= Order Operations ================= */

  // POST: Create a cash order (RouteMisr automatically clears the cart server-side)
  Future<Map<String, dynamic>> createCashOrder(
    String cartId,
    Map<String, dynamic> shippingAddress,
  ) async {
    final response = await http.post(
      Uri.parse('$orderUrl/$cartId'),
      headers: await _getHeaders(),
      body: jsonEncode({"shippingAddress": shippingAddress}),
    );

    await _handleUnauthorized(response.statusCode);
    final data = jsonDecode(response.body);

    if (response.statusCode == 201 || response.statusCode == 200) {
      return data;
    }

    throw Exception(data['message'] ?? 'Checkout failed. Please try again.');
  }

  /* ================= Helper Operations ================= */

  Future<String?> getCartId() async {
    try {
      final data = await getCart();
      return data['data']?['_id']?.toString();
    } catch (_) {
      return null;
    }
  }
}
