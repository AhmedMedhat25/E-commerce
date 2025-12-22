// products_screen.dart

import 'package:ecommerce/product_details.dart';
import 'package:ecommerce/product_model.dart';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:ecommerce/auth_storage.dart';
import 'package:ecommerce/auth_screen.dart';
import 'package:ecommerce/cart_screen.dart';
import 'package:cached_network_image/cached_network_image.dart'; // <<< ADDED CACHING PACKAGE
import 'package:ecommerce/profile.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  // The API endpoint you provided
  final String productsApiUrl =
      "https://ecommerce.routemisr.com/api/v1/products";

  // Future that holds the list of products
  late Future<List<Product>> futureProducts;

  @override
  void initState() {
    super.initState();
    futureProducts = fetchProducts();
  }

  // Function to handle logout process
  void _logout() async {
    // 1. Clear the stored authentication token
    await AuthStorage.removeToken();

    // 2. Navigate back to the AuthScreen (Login/Register)
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const AuthScreen()),
      (Route<dynamic> route) => false,
    );
  }

  // Function to navigate to the Cart Screen
  void _navigateToCart() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (context) => const CartScreen()));
  }

  // Function to fetch products from the API
  Future<List<Product>> fetchProducts() async {
    final response = await http.get(Uri.parse(productsApiUrl));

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.person),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            );
          },
        )
        ,
        title: const Text('🛒 E-commerce',style: TextStyle(fontWeight:FontWeight.bold , fontSize: 26 ),),
        centerTitle: true,
        backgroundColor: Colors.deepPurple,
        // Add the Logout and Cart Icons
        actions: [
          // NEW: Cart Icon Button
          IconButton(
            icon: const Icon(Icons.shopping_cart, color: Colors.black54),
            onPressed: _navigateToCart,
            tooltip: 'View Cart',
          ),
          // Logout Icon Button
        ],
      ),
      body: FutureBuilder<List<Product>>(
        future: futureProducts,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            // Show a loading spinner while fetching data
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            // Show an error message if something went wrong
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (snapshot.hasData) {
            // Display the data using a GridView
            return GridView.builder(
              padding: const EdgeInsets.all(8.0),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2, // Two items per row
                childAspectRatio: 0.7, // Adjust to fit product info
                crossAxisSpacing: 8.0,
                mainAxisSpacing: 8.0,
              ),
              itemCount: snapshot.data!.length,
              itemBuilder: (context, index) {
                final product = snapshot.data![index];
                return ProductGridItem(product: product);
              },
            );
          } else {
            // Fallback for no data
            return const Center(child: Text('No products found.'));
          }
        },
      ),
    );
  }
}

// Widget to display a single product item in the grid
class ProductGridItem extends StatelessWidget {
  final Product product;

  const ProductGridItem({required this.product, super.key});

  // Add the navigation logic here
  void _navigateToDetails(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        // Pass the product ID to the details screen
        builder: (context) => ProductDetailsScreen(productId: product.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Wrap the Card with a GestureDetector
    return GestureDetector(
      onTap: () => _navigateToDetails(context), // <<< ADD TAP HANDLER
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // The image section is updated to use CachedNetworkImage
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(10),
                ),
                // 🚀 FIX: Use CachedNetworkImage to prevent repeated reloading
                child: CachedNetworkImage(
                  imageUrl: product.imageCover,
                  fit: BoxFit.cover,
                  // Show a spinner while the image is loading for the first time
                  placeholder: (context, url) => const Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  // Show a broken image icon if loading fails
                  errorWidget: (context, url, error) =>
                      const Center(child: Icon(Icons.broken_image, size: 40)),
                ),
              ),
            ),

            // End of image update
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    product.title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'EGP ${product.price.toStringAsFixed(2)}',
                        style: TextStyle(
                          color: Colors.blue.shade700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Row(
                        children: [
                          const Icon(Icons.star, color: Colors.amber, size: 16),
                          Text(
                            product.ratingsAverage.toStringAsFixed(1),
                            style: const TextStyle(fontSize: 14),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
