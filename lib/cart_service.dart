import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:ecommerce/auth_storage.dart';

class CartService {
  final String baseUrl = "https://ecommerce.routemisr.com/api/v1/cart";
  final String orderUrl = "https://ecommerce.routemisr.com/api/v1/orders";

  /* ================= Private Headers ================= */
  Future<Map<String, String>> _getHeaders() async {
    final token = await AuthStorage.getToken();
    if (token == null) {
      throw Exception('Authentication token not found. Please log in.');
    }
    return {
      'Content-Type': 'application/json',
      'token': token,
    };
  }

  /* ================= Cart Operations ================= */

  // GET: Fetch all items in the cart
  Future<Map<String, dynamic>> getCart() async {
    final response = await http.get(
      Uri.parse(baseUrl),
      headers: await _getHeaders(),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return data;
    } else if (response.statusCode == 404) {
      return {"status": "success", "numOfCartItems": 0, "data": {"products": []}};
    } else {
      throw Exception(data['message'] ?? 'Failed to retrieve cart.');
    }
  }

  // POST: Add a product to the cart
  // Optional 'quantity' parameter included for flexibility
  Future<Map<String, dynamic>> addProductToCart(String productId, {int quantity = 1}) async {
    final response = await http.post(
      Uri.parse(baseUrl),
      headers: await _getHeaders(),
      body: jsonEncode({"productId": productId}),
    );

    var data = jsonDecode(response.body);

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(data['message'] ?? 'Failed to add product');
    }

    // Workaround: The API adds 1 by default. If the user requested more,
    // we manually update the quantity using the cartItemId.
    if (quantity > 1) {
      String? cartItemId = _findItemId(data, productId);
      if (cartItemId != null) {
        data = await updateProductQuantity(cartItemId, quantity);
      }
    }
    return data;
  }

  // PUT: Update item quantity in cart using the specific Cart Item ID
  Future<Map<String, dynamic>> updateProductQuantity(String cartItemId, int count) async {
    final response = await http.put(
      Uri.parse('$baseUrl/$cartItemId'),
      headers: await _getHeaders(),
      body: jsonEncode({"count": count}),
    );

    final data = jsonDecode(response.body);
    if (response.statusCode == 200) return data;
    throw Exception(data['message'] ?? 'Failed to update quantity.');
  }

  // DELETE: Remove a specific item from the cart
  Future<Map<String, dynamic>> removeProductFromCart(String cartItemId) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/$cartItemId'),
      headers: await _getHeaders(),
    );

    final data = jsonDecode(response.body);
    if (response.statusCode == 200) return data;
    throw Exception(data['message'] ?? 'Failed to remove product.');
  }

  // DELETE: Empty the entire cart
  Future<bool> clearCart() async {
    final response = await http.delete(
        Uri.parse(baseUrl),
        headers: await _getHeaders()
    );
    return response.statusCode == 200;
  }

  /* ================= Order Operations ================= */

  // POST: Create a cash order and clear cart upon success
  Future<Map<String, dynamic>> createCashOrder(String cartId, Map<String, dynamic> shippingAddress) async {
    final response = await http.post(
      Uri.parse('$orderUrl/$cartId'),
      headers: await _getHeaders(),
      body: jsonEncode({"shippingAddress": shippingAddress}),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 201 || response.statusCode == 200) {
      // Successfully created order, now empty the cart
      await clearCart();
      return data;
    }

    throw Exception(data['message'] ?? 'Checkout failed. Please try again.');
  }

  /* ================= Helper Operations ================= */

  Future<String?> getCartId() async {
    try {
      final data = await getCart();
      return data['data']?['_id']?.toString();
    } catch (e) {
      return null;
    }
  }

  // Helper to find the internal 'cartItemId' from a Product ID
  String? _findItemId(Map<String, dynamic> data, String productId) {
    final List products = data['data']?['products'] ?? [];
    for (var item in products) {
      final p = item['product'];
      // Handle cases where product might be an ID string or a Map
      final String id = (p is Map) ? (p['_id'] ?? p['id']).toString() : p.toString();
      if (id == productId) return item['_id']?.toString();
    }
    return null;
  }
}