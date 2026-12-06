import 'package:flutter/material.dart';
import 'package:ecommerce/cart_service.dart';
import 'package:ecommerce/checkout_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final CartService _cartService = CartService();
  late Future<Map<String, dynamic>> _futureCart;
  final Set<String> _updatingProductIds = {};
  bool _isClearingCart = false;

  @override
  void initState() {
    super.initState();
    _futureCart = _cartService.getCart();
  }

  Future<void> _refreshCart() async {
    final future = _cartService.getCart();
    setState(() {
      _futureCart = future;
    });
    await future;
  }

  Future<void> _updateQuantity(String productId, int newCount) async {
    if (productId.isEmpty || _updatingProductIds.contains(productId)) return;

    setState(() => _updatingProductIds.add(productId));
    try {
      String message;
      if (newCount <= 0) {
        await _cartService.removeProductFromCart(productId);
        message = 'Item removed from cart';
      } else {
        await _cartService.updateProductQuantity(productId, newCount);
        message = 'Quantity updated';
      }
      await _refreshCart();

      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 1),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: Theme.of(context).colorScheme.error,
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _updatingProductIds.remove(productId));
      }
    }
  }

  Future<void> _confirmClearCart() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Clear Cart'),
        content: const Text('Remove all items from your shopping cart?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('CLEAR', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isClearingCart = true);
    try {
      await _cartService.clearCart();
      await _refreshCart();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cart cleared'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isClearingCart = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shopping Cart'),
        actions: [
          FutureBuilder<Map<String, dynamic>>(
            future: _futureCart,
            builder: (context, snapshot) {
              final items =
                  snapshot.data?['data']?['products'] as List<dynamic>? ?? [];
              if (items.isEmpty) return const SizedBox.shrink();
              return IconButton(
                icon: const Icon(Icons.delete_sweep_outlined),
                tooltip: 'Clear Cart',
                onPressed: _isClearingCart ? null : _confirmClearCart,
              );
            },
          ),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _futureCart,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting ||
              _isClearingCart) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 60,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Error: ${snapshot.error.toString().replaceAll('Exception: ', '')}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _refreshCart,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (snapshot.hasData) {
            final cartData = snapshot.data!;
            final cartItems =
                cartData['data']?['products'] as List<dynamic>? ?? [];
            final totalCartPrice =
                cartData['data']?['totalCartPrice'] as num? ?? 0;
            final numOfItems = cartData['numOfCartItems'] as int? ?? cartItems.length;

            if (cartItems.isEmpty) {
              return RefreshIndicator(
                onRefresh: _refreshCart,
                child: ListView(
                  children: [
                    SizedBox(height: MediaQuery.of(context).size.height * 0.3),
                    Icon(
                      Icons.shopping_cart_outlined,
                      size: 80,
                      color: Theme.of(context).disabledColor,
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: Text(
                        'Your cart is empty',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: Theme.of(context).hintColor,
                            ),
                      ),
                    ),
                  ],
                ),
              );
            }

            return Column(
              children: [
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _refreshCart,
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: cartItems.length,
                      itemBuilder: (context, index) {
                        final item = cartItems[index];
                        final rawProduct = item['product'];
                        final product = rawProduct is Map<String, dynamic>
                            ? rawProduct
                            : (rawProduct is Map
                                ? Map<String, dynamic>.from(rawProduct)
                                : <String, dynamic>{});
                        final productId = (product['id'] ??
                                product['_id'] ??
                                (rawProduct is String ? rawProduct : ''))
                            .toString();
                        final title =
                            product['title']?.toString() ?? 'Product';
                        final imageCover =
                            product['imageCover']?.toString() ?? '';
                        final count = item['count'] as int? ?? 1;
                        final price = item['price'] as num? ?? 0;
                        final isUpdating =
                            _updatingProductIds.contains(productId);

                        return CartItemCard(
                          productId: productId,
                          title: title,
                          imageCover: imageCover,
                          count: count,
                          price: price,
                          isUpdating: isUpdating,
                          onAdd: () => _updateQuantity(productId, count + 1),
                          onRemove: () => _updateQuantity(productId, count - 1),
                          onDelete: () => _updateQuantity(productId, 0),
                        );
                      },
                    ),
                  ),
                ),
                _buildCartFooter(context, numOfItems, totalCartPrice),
              ],
            );
          }

          return const Center(child: Text('Unexpected error retrieving cart.'));
        },
      ),
    );
  }

  Widget _buildCartFooter(
    BuildContext context,
    int numOfItems,
    num totalCartPrice,
  ) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            spreadRadius: 1,
            blurRadius: 8,
            offset: const Offset(0, -3),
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
                  'Total ($numOfItems ${numOfItems == 1 ? 'item' : 'items'}):',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  'EGP ${totalCartPrice.toStringAsFixed(2)}',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _updatingProductIds.isNotEmpty
                  ? null
                  : () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const CheckoutScreen(),
                        ),
                      );
                      if (mounted) _refreshCart();
                    },
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
              ),
              child: const Text(
                'PROCEED TO CHECKOUT',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CartItemCard extends StatelessWidget {
  final String productId;
  final String title;
  final String imageCover;
  final int count;
  final num price;
  final bool isUpdating;
  final VoidCallback onAdd;
  final VoidCallback onRemove;
  final VoidCallback onDelete;

  const CartItemCard({
    required this.productId,
    required this.title,
    required this.imageCover,
    required this.count,
    required this.price,
    required this.isUpdating,
    required this.onAdd,
    required this.onRemove,
    required this.onDelete,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lineTotal = price * count;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Card(
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8.0),
                child: imageCover.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: imageCover,
                        width: 75,
                        height: 75,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          width: 75,
                          height: 75,
                          color: theme.colorScheme.surfaceContainerHighest,
                          child: const Center(
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                        errorWidget: (context, error, stackTrace) => Container(
                          width: 75,
                          height: 75,
                          color: theme.colorScheme.surfaceContainerHighest,
                          child: const Icon(
                            Icons.broken_image,
                            color: Colors.grey,
                          ),
                        ),
                      )
                    : Container(
                        width: 75,
                        height: 75,
                        color: theme.colorScheme.surfaceContainerHighest,
                        child: const Icon(
                          Icons.broken_image,
                          color: Colors.grey,
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'EGP ${price.toStringAsFixed(2)} each',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.hintColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Subtotal: EGP ${lineTotal.toStringAsFixed(2)}',
                      style: TextStyle(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 20),
                    color: theme.colorScheme.error,
                    tooltip: 'Remove item',
                    onPressed: isUpdating ? null : onDelete,
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: isUpdating ? null : onRemove,
                      ),
                      isUpdating
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              '$count',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                      IconButton(
                        icon: Icon(
                          Icons.add_circle_outline,
                          color: theme.colorScheme.primary,
                        ),
                        onPressed: isUpdating ? null : onAdd,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
