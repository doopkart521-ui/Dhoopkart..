import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AdminOrdersScreen extends StatelessWidget {
  const AdminOrdersScreen({super.key});

  Stream<QuerySnapshot<Map<String, dynamic>>> getOrders() {
    return FirebaseFirestore.instance
        .collection('orders')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  String formatDate(dynamic value) {
    if (value is Timestamp) {
      return value.toDate().toString().split('.').first;
    }
    if (value is DateTime) {
      return value.toString().split('.').first;
    }
    return 'Date unavailable';
  }

  double number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String read(dynamic value, [String fallback = 'Not provided']) {
    if (value == null || value.toString().trim().isEmpty) {
      return fallback;
    }
    return value.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Management'),
        backgroundColor: const Color(0xFFFFA726),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: getOrders(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Unable to load orders:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final orders = snapshot.data?.docs ?? [];

          if (orders.isEmpty) {
            return const Center(child: Text('No Orders Found'));
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Total Orders: ${orders.length}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 15),

              ...orders.map((doc) {
                final order = doc.data();

                final customerName = read(order['customerName'], 'Customer');
                final phone = read(order['customerPhone']);
                final address = read(order['deliveryAddress']);
                final total = number(order['totalAmount']);
                final subtotal = number(order['subtotal']);
                final deliveryCharge = number(order['deliveryCharge']);

                final paymentMethod = read(order['paymentMethod'], 'COD');
                final paymentStatus = read(order['paymentStatus'], 'Pending');
                final orderStatus = read(order['orderStatus'], 'Placed');

                final items = order['items'] is List
                    ? order['items'] as List
                    : [];

                final sellerStatuses =
                    order['sellerOrderStatuses'] is Map
                        ? Map<String, dynamic>.from(
                            order['sellerOrderStatuses'])
                        : <String, dynamic>{};

                return Card(
                  margin: const EdgeInsets.only(bottom: 14),
                  child: ExpansionTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.shopping_bag_outlined),
                    ),
                    title: Text(
                      'Order #${doc.id.substring(0, doc.id.length > 8 ? 8 : doc.id.length)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      '$customerName • ₹${total.toStringAsFixed(2)}',
                    ),
                    childrenPadding: const EdgeInsets.all(14),
                    children: [
                      _info('Order ID', doc.id),
                      _info('Customer', customerName),
                      _info('Phone', phone),
                      _info('Delivery Address', address),
                      _info('Order Date', formatDate(order['createdAt'])),

                      const Divider(),

                      _info('Subtotal', '₹${subtotal.toStringAsFixed(2)}'),
                      _info(
                        'Delivery Charge',
                        '₹${deliveryCharge.toStringAsFixed(2)}',
                      ),
                      _info('Total Amount', '₹${total.toStringAsFixed(2)}'),
                      _info('Payment Method', paymentMethod),
                      _info('Payment Status', paymentStatus),
                      _info('Order Status', orderStatus),

                      if (sellerStatuses.isNotEmpty) ...[
                        const Divider(),
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Seller Order Status',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...sellerStatuses.entries.map(
                          (entry) => _info(
                            'Seller ${entry.key}',
                            entry.value.toString(),
                          ),
                        ),
                      ],

                      const Divider(),

                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Order Items',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 17,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),

                      if (items.isEmpty)
                        const Text('No item details available'),

                      ...items.map((item) {
                        if (item is! Map) {
                          return const SizedBox.shrink();
                        }

                        final name = read(
                          item['productName'] ?? item['name'],
                          'Product',
                        );

                        final quantity = number(item['quantity']);
                        final price = number(item['price']);
                        final itemTotal = price * quantity;

                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.inventory_2_outlined),
                          title: Text(name),
                          subtitle: Text(
                            'Quantity: ${quantity.toInt()}'
                            '\nPrice: ₹${price.toStringAsFixed(2)}',
                          ),
                          isThreeLine: true,
                          trailing: Text(
                            '₹${itemTotal.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }

  Widget _info(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 125,
            child: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
