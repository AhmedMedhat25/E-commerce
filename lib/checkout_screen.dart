import 'package:flutter/material.dart';
import 'package:ecommerce/cart_service.dart';
import 'package:ecommerce/auth_storage.dart';
import 'package:ecommerce/orders_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final CartService _cartService = CartService();
  late Future<Map<String, dynamic>> _futureCart;

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController(text: "Cairo");

  bool _isPlacingOrder = false;

  static const Set<String> _placeholderAddresses = {
    'No address found',
    'No details provided',
    'No address provided',
  };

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

    if (!mounted) return;
    setState(() {
      if (name != null && name.isNotEmpty) _nameController.text = name;
      if (phone != null && phone.isNotEmpty) _phoneController.text = phone;
      if (address != null &&
          address.trim().isNotEmpty &&
          !_placeholderAddresses.contains(address.trim())) {
        _addressController.text = address;
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _placeOrder(String? cartId) async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isPlacingOrder = true);

    try {
      final resolvedCartId =
          (cartId != null && cartId.isNotEmpty) ? cartId : await _cartService.getCartId();
      if (resolvedCartId == null || resolvedCartId.isEmpty) {
        throw Exception("Cart ID not found.");
      }

      final shippingDetails = {
        "details": _addressController.text.trim(),
        "phone": _phoneController.text.trim(),
        "city": _cityController.text.trim(),
      };

      // Save valid shipping address locally for future checkouts
      await AuthStorage.saveAddress(_addressController.text.trim());

      await _cartService.createCashOrder(resolvedCartId, shippingDetails);

      if (!mounted) return;
      _showSuccessDialog();
    } catch (e) {
      if (!mounted) return;
      _showErrorSnackBar(e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isPlacingOrder = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout'),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _futureCart,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error loading cart: ${snapshot.error.toString().replaceAll('Exception: ', '')}',
              ),
            );
          }

          final cartData = snapshot.data?['data'];
          final cartId = cartData?['_id']?.toString();
          final items = cartData?['products'] as List? ?? [];
          final total = cartData?['totalCartPrice'] as num? ?? 0;

          if (items.isEmpty) {
            return const Center(
              child: Text('Your cart is empty. Nothing to checkout.'),
            );
          }

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildStepHeader(1, "Review Items"),
                      const SizedBox(height: 12),
                      _buildOrderSummary(items),
                      const SizedBox(height: 28),
                      _buildStepHeader(2, "Shipping Details"),
                      const SizedBox(height: 12),
                      _buildShippingForm(),
                      const SizedBox(height: 28),
                      _buildStepHeader(3, "Payment Method"),
                      const SizedBox(height: 12),
                      _buildPaymentCard(),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
              _buildBottomPriceBar(total, cartId, theme),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStepHeader(int step, String title) {
    final theme = Theme.of(context);
    return Row(
      children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: theme.colorScheme.primary,
          child: Text(
            "$step",
            style: TextStyle(
              color: theme.colorScheme.onPrimary,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildOrderSummary(List items) {
    final theme = Theme.of(context);
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (context, index) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final item = items[index];
          final rawProduct = item['product'];
          final product = rawProduct is Map
              ? Map<String, dynamic>.from(rawProduct)
              : <String, dynamic>{};
          final count = item['count'] as num? ?? 1;
          final price = item['price'] as num? ?? 0;
          final lineTotal = price * count;
          final imageCover = product['imageCover']?.toString() ?? '';

          return ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: imageCover.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: imageCover,
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        width: 48,
                        height: 48,
                        color: theme.colorScheme.surfaceContainerHighest,
                      ),
                      errorWidget: (_, __, ___) =>
                          const Icon(Icons.broken_image),
                    )
                  : Container(
                      width: 48,
                      height: 48,
                      color: theme.colorScheme.surfaceContainerHighest,
                      child: const Icon(Icons.broken_image),
                    ),
            ),
            title: Text(
              product['title']?.toString() ?? 'Product',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
            subtitle: Text("Qty: $count × EGP ${price.toStringAsFixed(2)}"),
            trailing: Text(
              "EGP ${lineTotal.toStringAsFixed(2)}",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildShippingForm() {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _field(_nameController, "Full Name", Icons.person_outline),
              const SizedBox(height: 12),
              _field(
                _phoneController,
                "Phone Number",
                Icons.phone_android_outlined,
                type: TextInputType.phone,
                validator: (v) {
                  final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
                  if (digits.length < 10) {
                    return 'Enter a valid phone number (min 10 digits)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              _field(_cityController, "City", Icons.location_city_outlined),
              const SizedBox(height: 12),
              _field(
                _addressController,
                "Full Address Details",
                Icons.map_outlined,
                type: TextInputType.streetAddress,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentCard() {
    final theme = Theme.of(context);
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Icon(
          Icons.payments_outlined,
          color: theme.colorScheme.primary,
        ),
        title: const Text(
          'Cash on Delivery',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: const Text('Pay in cash when your order arrives'),
        trailing: Icon(
          Icons.check_circle,
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }

  Widget _buildBottomPriceBar(num total, String? cartId, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Order Total",
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.hintColor,
                  ),
                ),
                Text(
                  "EGP ${total.toStringAsFixed(2)}",
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _isPlacingOrder ? null : () => _placeOrder(cartId),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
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
                  : const Text(
                      "PLACE ORDER",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    TextInputType type = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: ctrl,
      keyboardType: type,
      validator: validator ??
          (v) => v == null || v.trim().isEmpty ? 'Required field' : null,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        border: const OutlineInputBorder(),
      ),
    );
  }

  void _showErrorSnackBar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Theme.of(context).colorScheme.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.check_circle_outline,
              color: Colors.green,
              size: 72,
            ),
            const SizedBox(height: 16),
            const Text(
              "Success!",
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              "Your order has been placed successfully.",
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                final navigator = Navigator.of(context);
                navigator.popUntil((route) => route.isFirst);
                navigator.push(
                  MaterialPageRoute(builder: (_) => const OrdersScreen()),
                );
              },
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
              child: const Text("VIEW MY ORDERS"),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () =>
                  Navigator.popUntil(context, (route) => route.isFirst),
              style: TextButton.styleFrom(
                minimumSize: const Size(double.infinity, 44),
              ),
              child: const Text("BACK TO HOME"),
            ),
          ],
        ),
      ),
    );
  }
}
