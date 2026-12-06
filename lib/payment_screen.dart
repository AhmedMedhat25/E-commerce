import 'package:flutter/material.dart';
import 'package:ecommerce/cart_service.dart';
import 'package:ecommerce/orders_screen.dart';

class PaymentScreen extends StatefulWidget {
  final String? cartId;
  final Map<String, dynamic>? shippingDetails;
  final num totalAmount;
  final String paymentMethod;
  final String shippingName;
  final String shippingPhone;
  final String shippingAddress;

  const PaymentScreen({
    super.key,
    this.cartId,
    this.shippingDetails,
    required this.totalAmount,
    required this.paymentMethod,
    required this.shippingName,
    required this.shippingPhone,
    required this.shippingAddress,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final CartService _cartService = CartService();
  bool _isProcessingPayment = false;

  Future<void> _processPayment() async {
    setState(() {
      _isProcessingPayment = true;
    });

    try {
      final cartId = widget.cartId ?? await _cartService.getCartId();
      if (cartId == null || cartId.isEmpty) {
        throw Exception('Cart ID not found. Please return to cart.');
      }

      final shipping = widget.shippingDetails ??
          {
            'details': widget.shippingAddress,
            'phone': widget.shippingPhone,
            'city': 'Cairo',
          };

      await _cartService.createCashOrder(cartId, shipping);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Order confirmed via ${widget.paymentMethod}!'),
          backgroundColor: Colors.green,
        ),
      );

      final navigator = Navigator.of(context);
      navigator.popUntil((route) => route.isFirst);
      navigator.push(
        MaterialPageRoute(builder: (_) => const OrdersScreen()),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Payment failed: ${e.toString().replaceAll('Exception: ', '')}',
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isProcessingPayment = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Order Summary',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Card(
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Name: ${widget.shippingName}'),
                    const SizedBox(height: 8),
                    Text('Phone: ${widget.shippingPhone}'),
                    const SizedBox(height: 8),
                    Text('Address: ${widget.shippingAddress}'),
                    const Divider(height: 24),
                    Text(
                      'Payment: ${widget.paymentMethod}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Total: EGP ${widget.totalAmount.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(),
            ElevatedButton(
              onPressed: _isProcessingPayment ? null : _processPayment,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
              ),
              child: _isProcessingPayment
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text(
                      'CONFIRM PAYMENT',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
