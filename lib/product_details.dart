// lib/product_details.dart

import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:ecommerce/product_model.dart';
import 'package:ecommerce/cart_service.dart'; // <<< NEW IMPORT

class ProductDetailsScreen extends StatefulWidget {
  final String productId;
  const ProductDetailsScreen({required this.productId, super.key});

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  late Future<Product> futureProductDetails;
  final CartService _cartService = CartService(); // Instantiate the service
  bool _isAddingToCart = false;

  @override
  void initState() {
    super.initState();
    futureProductDetails = fetchProductDetails(widget.productId);
  }

  // Function to fetch the product details using the ID (omitted for brevity)
  Future<Product> fetchProductDetails(String id) async {
    final String detailsApiUrl =
        "https://ecommerce.routemisr.com/api/v1/products/$id";
    final response = await http.get(Uri.parse(detailsApiUrl));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return Product.fromDetailsJson(data['data']);
    } else {
      throw Exception(
        'Failed to load product details for ID: $id. Status Code: ${response.statusCode}',
      );
    }
  }

  // New function to handle the Add to Cart action
  void _addToCart() async {
    setState(() {
      _isAddingToCart = true;
    });

    try {
      final result = await _cartService.addProductToCart(widget.productId);

      // Success feedback
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message'] ?? 'Product added to cart!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      // Error feedback
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed: ${e.toString().replaceAll('Exception: ', '')}',
          ),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isAddingToCart = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Product Details'), centerTitle: true),
      body: FutureBuilder<Product>(
        future: futureProductDetails,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (snapshot.hasData) {
            final product = snapshot.data!;
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // 1. Product Image Carousel (omitted for brevity)
                  if (product.images != null && product.images!.isNotEmpty)
                    SizedBox(
                      height: 300,
                      child: PageView.builder(
                        itemCount: product.images!.length,
                        itemBuilder: (context, index) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4.0,
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12.0),
                              child: Image.network(
                                product.images![index],
                                fit: BoxFit.cover,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 16),

                  // 2. Title and Price (omitted for brevity)
                  Text(
                    product.title,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'EGP ${product.price.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 22,
                          color: Colors.red.shade700,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Row(
                        children: [
                          const Icon(Icons.star, color: Colors.amber),
                          Text(
                            '${product.ratingsAverage.toStringAsFixed(1)} Rating',
                            style: const TextStyle(fontSize: 16),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const Divider(height: 32),

                  // 3. Description (omitted for brevity)
                  const Text(
                    'Description',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    product.description ?? 'No detailed description available.',
                    style: const TextStyle(fontSize: 16, height: 1.5),
                  ),

                  const SizedBox(height: 32),

                  // 4. Add to Cart Button (Now Functional)
                  Center(
                    child: ElevatedButton.icon(
                      onPressed: _isAddingToCart
                          ? null
                          : _addToCart, // Disable while loading
                      icon: _isAddingToCart
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.shopping_cart),
                      label: Text(
                        _isAddingToCart ? 'ADDING...' : 'ADD TO CART',
                      ),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 50),
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        textStyle: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          } else {
            return const Center(child: Text('Product not found.'));
          }
        },
      ),
    );
  }
}
