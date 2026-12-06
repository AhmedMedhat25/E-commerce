import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:ecommerce/product_model.dart';

class ProductService {
  static const String _baseUrl = "https://ecommerce.routemisr.com/api/v1";

  Future<List<Product>> fetchProducts() async {
    final response = await http.get(Uri.parse("$_baseUrl/products"));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final List<dynamic> productsData = data['data'];
      return productsData.map((json) => Product.fromJson(json)).toList();
    } else {
      throw Exception(
        'Failed to load products. Status Code: ${response.statusCode}',
      );
    }
  }

  Future<Product> fetchProductDetails(String id) async {
    final response = await http.get(Uri.parse("$_baseUrl/products/$id"));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return Product.fromDetailsJson(data['data']);
    } else {
      throw Exception('Failed to load product details');
    }
  }
}
