import 'package:flutter/material.dart';
import 'package:ecommerce/order_service.dart';
import 'package:cached_network_image/cached_network_image.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final OrderService _orderService = OrderService();
  late Future<List<dynamic>> _ordersFuture;

  @override
  void initState() {
    super.initState();
    _ordersFuture = _orderService.fetchUserOrders();
  }

  Future<void> _handleRefresh() async {
    final future = _orderService.fetchUserOrders();
    setState(() {
      _ordersFuture = future;
    });
    await future;
  }

  String _formatDate(dynamic createdAt) {
    if (createdAt == null) return "Unknown Date";
    final raw = createdAt.toString();
    final parsed = DateTime.tryParse(raw);
    if (parsed != null) {
      final local = parsed.toLocal();
      final m = local.month.toString().padLeft(2, '0');
      final d = local.day.toString().padLeft(2, '0');
      return '${local.year}-$m-$d';
    }
    return raw.length >= 10 ? raw.substring(0, 10) : raw;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Orders'),
      ),
      body: RefreshIndicator(
        onRefresh: _handleRefresh,
        child: FutureBuilder<List<dynamic>>(
          future: _ordersFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return ListView(
                children: [
                  SizedBox(height: MediaQuery.of(context).size.height * 0.25),
                  Icon(
                    Icons.error_outline,
                    size: 60,
                    color: theme.colorScheme.error,
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0),
                      child: Text(
                        "Error: ${snapshot.error.toString().replaceAll('Exception: ', '')}",
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: ElevatedButton.icon(
                      onPressed: _handleRefresh,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ),
                ],
              );
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return ListView(
                children: [
                  SizedBox(height: MediaQuery.of(context).size.height * 0.25),
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 72,
                    color: theme.disabledColor,
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: Text(
                      "No orders yet",
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.hintColor,
                      ),
                    ),
                  ),
                ],
              );
            }

            final orders = snapshot.data!;

            return ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: orders.length,
              itemBuilder: (context, index) => _buildOrderCard(orders[index]),
            );
          },
        ),
      ),
    );
  }

  Widget _buildOrderCard(dynamic order) {
    final theme = Theme.of(context);
    final date = _formatDate(order['createdAt']);
    final orderId = (order['id'] ?? order['_id'] ?? 'N/A').toString();
    final isPaid = order['isPaid'] == true;
    final isDelivered = order['isDelivered'] == true;
    final paymentType =
        (order['paymentMethodType']?.toString() ?? 'cash').toUpperCase();
    final totalOrderPrice = order['totalOrderPrice'] as num? ?? 0;
    final cartItems = (order['cartItems'] as List?) ?? [];
    final shipping = order['shippingAddress'] is Map
        ? Map<String, dynamic>.from(order['shippingAddress'] as Map)
        : null;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 1,
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Text(
          "Order #$orderId",
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text("Placed on: $date • $paymentType"),
        trailing: _statusChip(isPaid, isDelivered),
        children: [
          const Divider(height: 1),
          _buildStatusTimeline(isPaid, isDelivered),
          if (shipping != null) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Icon(
                    Icons.local_shipping_outlined,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      [
                        shipping['city']?.toString(),
                        shipping['details']?.toString(),
                        shipping['phone']?.toString(),
                      ].where((s) => s != null && s.isNotEmpty).join(' • '),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const Divider(height: 1),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: cartItems.length,
            itemBuilder: (context, i) {
              final item = cartItems[i];
              final rawProduct = item['product'];
              final product = rawProduct is Map
                  ? Map<String, dynamic>.from(rawProduct)
                  : <String, dynamic>{};
              final imageCover = product['imageCover']?.toString() ?? '';
              final count = item['count'] as num? ?? 1;
              final price = item['price'] as num? ?? 0;

              return ListTile(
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
                ),
                subtitle: Text(
                  "Qty: $count × EGP ${price.toStringAsFixed(2)}",
                ),
                trailing: Text(
                  "EGP ${(price * count).toStringAsFixed(2)}",
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              );
            },
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest
                  .withValues(alpha: 0.5),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(14),
                bottomRight: Radius.circular(14),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Total Price",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  "EGP ${totalOrderPrice.toStringAsFixed(2)}",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                    fontSize: 17,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusTimeline(bool isPaid, bool isDelivered) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
      child: Row(
        children: [
          _timelineStep("Confirmed", true),
          _timelineConnector(isPaid || isDelivered),
          _timelineStep("Paid", isPaid),
          _timelineConnector(isDelivered),
          _timelineStep("Delivered", isDelivered),
        ],
      ),
    );
  }

  Widget _timelineStep(String label, bool isActive) {
    return Column(
      children: [
        Icon(
          isActive ? Icons.check_circle : Icons.radio_button_unchecked,
          color: isActive ? Colors.green : Colors.grey,
          size: 20,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: isActive ? null : Colors.grey,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    );
  }

  Widget _timelineConnector(bool isActive) {
    return Expanded(
      child: Container(
        height: 2,
        color: isActive ? Colors.green : Colors.grey.withValues(alpha: 0.3),
      ),
    );
  }

  Widget _statusChip(bool isPaid, bool isDelivered) {
    final String label =
        isDelivered ? "Delivered" : (isPaid ? "Paid" : "Processing");
    final Color color =
        isDelivered ? Colors.green : (isPaid ? Colors.blue : Colors.orange);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        border: Border.all(color: color.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
