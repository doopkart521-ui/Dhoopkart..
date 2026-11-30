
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
    return 'Date unavailable';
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
                child: Text('Unable to load orders: ${snapshot.error}'),
              ),
            );
          }

          final orders = snapshot.data?.docs ?? [];

          if (orders.isEmpty) {
            return const Center(
              child: Text(
                'No Orders Found',
                style: TextStyle(fontSize: 18),
              ),
            );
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

                final customerName =
                    order['customerName']?.toString() ?? 'Customer';

                final phone =
                    order['customerPhone']?.toString() ?? 'Not provided';

                final address =
                    order['deliveryAddress']?.toString() ?? 'Not provided';

                final total =
                    (order['totalAmount'] as num?)?.toDouble() ?? 0;

                final paymentStatus =
                    order['paymentStatus']?.toString() ?? 'Pending';

                final orderStatus =
                    order['orderStatus']?.toString() ?? 'Placed';

                final items = order['items'] is List
                    ? order['items'] as List
                    : [];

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
                      _info('Customer', customerName),
                      _info('Phone', phone),
                      _info('Delivery Address', address),
                      _info('Total Amount', '₹${total.toStringAsFixed(2)}'),
                      _info('Payment Method',
                          order['paymentMethod']?.toString() ?? 'COD'),
                      _info('Payment Status', paymentStatus),
                      _info('Order Status', orderStatus),
                      _info('Order Date', formatDate(order['createdAt'])),
                      const Divider(),

                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Order Items',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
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

                        final name =
                            item['productName']?.toString() ??
                            item['name']?.toString() ??
                            'Product';

                        final quantity =
                            item['quantity']?.toString() ?? '1';

                        final price =
                            (item['price'] as num?)?.toDouble() ?? 0;

                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(name),
                          subtitle: Text('Quantity: $quantity'),
                          trailing: Text(
                            '₹${price.toStringAsFixed(2)}',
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
