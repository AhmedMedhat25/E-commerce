import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:ecommerce/auth_storage.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  late Future<List<dynamic>> _ordersFuture;

  @override
  void initState() {
    super.initState();
    _ordersFuture = _fetchUserOrders();
  }

  // Improved Fetch Logic
  Future<List<dynamic>> _fetchUserOrders() async {
    try {
      final token = await AuthStorage.getToken();
      if (token == null) throw Exception("User not authenticated");

      // Note: In some RouteMisr versions, you might need /api/v1/orders/user/YOUR_ID
      // But usually, the token identifies the user.
      final response = await http.get(
        Uri.parse("https://ecommerce.routemisr.com/api/v1/orders/"),
        headers: {'token': token},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        // Ensure we return a list even if the API structure varies
        if (data is List) return data;
        if (data['data'] != null) return data['data'];
        return [];
      } else {
        throw Exception('Server returned ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Failed to load orders: $e');
    }
  }

  Future<void> _handleRefresh() async {
    setState(() {
      _ordersFuture = _fetchUserOrders();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Orders', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.indigoAccent,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: _handleRefresh,
        color: Colors.indigoAccent,
        child: FutureBuilder<List<dynamic>>(
          future: _ordersFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return ListView(
                children: [
                  SizedBox(height: MediaQuery.of(context).size.height * 0.3),
                  const Icon(Icons.error_outline, size: 60, color: Colors.redAccent),
                  Center(child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text("Error: ${snapshot.error}", textAlign: TextAlign.center),
                  )),
                ],
              );
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return ListView(
                children: [
                  SizedBox(height: MediaQuery.of(context).size.height * 0.3),
                  const Center(child: Icon(Icons.receipt_long_outlined, size: 80, color: Colors.grey)),
                  const SizedBox(height: 10),
                  const Center(child: Text("No orders found", style: TextStyle(fontSize: 18, color: Colors.grey))),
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
    // Robust date parsing
    String date = "Unknown Date";
    if (order['createdAt'] != null) {
      date = order['createdAt'].toString().substring(0, 10);
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      elevation: 3,
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Text("Order #${order['id'] ?? 'N/A'}", style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text("Placed on: $date"),
        trailing: _statusChip(order['isPaid'] ?? false, order['isDelivered'] ?? false),
        children: [
          const Divider(),
          _buildStatusTimeline(order['isPaid'] ?? false, order['isDelivered'] ?? false),
          const Divider(),
          // Items List
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: (order['cartItems'] as List).length,
            itemBuilder: (context, i) {
              final item = order['cartItems'][i];
              final product = item['product'] ?? {};
              return ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    product['imageCover'] ?? '',
                    width: 50, height: 50, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported),
                  ),
                ),
                title: Text(product['title'] ?? 'Product', maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text("Qty: ${item['count']} | Price: EGP ${item['price']}"),
              );
            },
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(15), bottomRight: Radius.circular(15)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Total Price", style: TextStyle(fontWeight: FontWeight.bold)),
                Text("EGP ${order['totalOrderPrice']}",
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue, fontSize: 18)),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildStatusTimeline(bool isPaid, bool isDelivered) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
      child: Row(
        children: [
          _timelineStep("Confirmed", true),
          _timelineConnector(isPaid),
          _timelineStep("Paid", isPaid),
          _timelineConnector(isDelivered),
          _timelineStep("Shipped", isDelivered),
        ],
      ),
    );
  }

  Widget _timelineStep(String label, bool isActive) {
    return Column(
      children: [
        Icon(isActive ? Icons.check_circle : Icons.radio_button_unchecked,
            color: isActive ? Colors.green : Colors.grey, size: 20),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 10, color: isActive ? Colors.black : Colors.grey, fontWeight: isActive ? FontWeight.bold : FontWeight.normal)),
      ],
    );
  }

  Widget _timelineConnector(bool isActive) {
    return Expanded(
      child: Container(height: 2, color: isActive ? Colors.green : Colors.grey.shade300),
    );
  }

  Widget _statusChip(bool isPaid, bool isDelivered) {
    String label = isDelivered ? "Delivered" : (isPaid ? "Paid" : "Processing");
    Color color = isDelivered ? Colors.green : (isPaid ? Colors.blue : Colors.orange);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
    );
  }
}