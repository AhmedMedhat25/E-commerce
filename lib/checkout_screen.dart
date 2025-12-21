import 'package:flutter/material.dart';
import 'package:ecommerce/cart_service.dart';
import 'package:ecommerce/auth_storage.dart';
import 'package:ecommerce/payment_screen.dart'; // We'll navigate to this

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final CartService _cartService = CartService();
  late Future<Map<String, dynamic>> _futureCart;

  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();

  String _paymentMethod = 'Cash on Delivery';
  bool _isPlacingOrder = false;

  @override
  void initState() {
    super.initState();
    _futureCart = _cartService.getCart();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    final name = await AuthStorage.getName();
    final phone = await AuthStorage.getPhone();
    final address = await AuthStorage.getAddress();

    setState(() {
      if (name != null) _nameController.text = name;
      if (phone != null) _phoneController.text = phone;
      if (address != null) _addressController.text = address;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _placeOrder(num totalPrice) async {
    if (!_formKey.currentState!.validate()) return;

    if (_paymentMethod == 'Credit Card' || _paymentMethod == 'Fawry') {
      // Navigate to payment page
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PaymentScreen(
            totalAmount: totalPrice,
            paymentMethod: _paymentMethod,
            shippingName: _nameController.text,
            shippingPhone: _phoneController.text,
            shippingAddress: _addressController.text,
          ),
        ),
      );
      return;
    }

    // For Cash on Delivery, just place order directly
    setState(() {
      _isPlacingOrder = true;
    });

    try {
      // TODO: Call your order API
      await Future.delayed(const Duration(seconds: 2)); // simulate API call

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Order placed successfully!'),
          backgroundColor: Colors.blueGrey,
        ),
      );

      // Clear form or navigate
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (!mounted) return;
      setState(() {
        _isPlacingOrder = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Checkout'), centerTitle: true),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _futureCart,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error loading cart: ${snapshot.error}'));
          }

          if (!snapshot.hasData || snapshot.data!['data']?['products'] == null) {
            return const Center(child: Text('No items in cart.'));
          }

          final cartItems = snapshot.data!['data']['products'] as List<dynamic>;
          final totalPrice = snapshot.data!['data']['totalCartPrice'] as num? ?? 0;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Order Summary',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                ...cartItems.map((item) {
                  final product = item['product'];
                  final count = item['count'] ?? 1;
                  final price = item['price'] ?? 0;
                  return ListTile(
                    leading: Image.network(
                      product['imageCover'] ?? '',
                      width: 50,
                      height: 50,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                      const Icon(Icons.broken_image),
                    ),
                    title: Text(product['title']),
                    subtitle: Text('Qty: $count'),
                    trailing: Text('EGP ${price.toStringAsFixed(2)}'),
                  );
                }).toList(),
                const Divider(height: 32, thickness: 1.2),
                Text(
                  'Total: EGP ${totalPrice.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 24),

                const Text(
                  'Shipping Details',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Full Name',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) =>
                        value == null || value.isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Phone Number',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) =>
                        value == null || value.isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _addressController,
                        decoration: const InputDecoration(
                          labelText: 'Address',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) =>
                        value == null || value.isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Payment Method',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _paymentMethod,
                        items: const [
                          DropdownMenuItem(
                              value: 'Cash on Delivery',
                              child: Text('Cash on Delivery')),
                          DropdownMenuItem(
                              value: 'Credit Card', child: Text('Credit Card')),
                          DropdownMenuItem(
                              value: 'Fawry', child: Text('Fawry')),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() {
                              _paymentMethod = value;
                            });
                          }
                        },
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: _isPlacingOrder
                            ? null
                            : () => _placeOrder(totalPrice),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 50),
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          textStyle: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        child: _isPlacingOrder
                            ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                            : const Text('PLACE ORDER'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
