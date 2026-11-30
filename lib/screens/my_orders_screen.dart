
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class MyOrdersScreen extends StatelessWidget {
  const MyOrdersScreen({super.key});

  Stream<QuerySnapshot<Map<String, dynamic>>> getMyOrders() {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Stream.empty();
    }

    return FirebaseFirestore.instance
        .collection('orders')
        .where('userId', isEqualTo: user.uid)
        .snapshots();
  }

  String formatDate(dynamic value) {
    if (value is Timestamp) {
      return value.toDate().toString().split('.').first;
    }
    return 'Not Available';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Orders'),
        backgroundColor: const Color(0xFFFFA726),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: getMyOrders(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Unable to load orders: ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final orders = snapshot.data?.docs ?? [];

          if (orders.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.shopping_bag_outlined,
                    size: 65,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'No Orders Yet',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text('Your orders will appear here.'),
                ],
              ),
            );
          }

          final sortedOrders = [...orders];

          sortedOrders.sort((a, b) {
            final aDate = a.data()['createdAt'];
            final bDate = b.data()['createdAt'];

            final aTime = aDate is Timestamp
                ? aDate.millisecondsSinceEpoch
                : 0;

            final bTime = bDate is Timestamp
                ? bDate.millisecondsSinceEpoch
                : 0;

            return bTime.compareTo(aTime);
          });

          return ListView(
            padding: const EdgeInsets.all(15),
            children: [
              Text(
                'My Orders: ${orders.length}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 15),

              ...sortedOrders.map((doc) {
                final order = doc.data();

                final items = order['items'] is List
                    ? order['items'] as List
                    : [];

                final total =
                    (order['totalAmount'] as num?)?.toDouble() ?? 0;

                final paymentStatus =
                    order['paymentStatus']?.toString() ?? 'Pending';

                final orderStatus =
                    order['orderStatus']?.toString() ?? 'Placed';

                final paymentMethod =
                    order['paymentMethod']?.toString() ?? 'COD';

                final date = formatDate(order['createdAt']);

                return Card(
                  margin: const EdgeInsets.only(bottom: 15),
                  child: ExpansionTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.receipt_long),
                    ),
                    title: Text(
                      'Order #${doc.id.substring(0, doc.id.length > 8 ? 8 : doc.id.length)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      '₹${total.toStringAsFixed(2)} • $orderStatus',
                    ),
                    childrenPadding: const EdgeInsets.all(14),
                    children: [
                      _info('Order Date', date),
                      _info('Total Amount', '₹${total.toStringAsFixed(2)}'),
                      _info('Payment Method', paymentMethod),
                      _info('Payment Status', paymentStatus),
                      _info('Order Status', orderStatus),
                      const Divider(),

                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Ordered Products',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      const SizedBox(height: 8),

                      if (items.isEmpty)
                        const Text('No product details available'),

                      ...items.map((item) {
                        if (item is! Map) {
                          return const SizedBox.shrink();
                        }

                        final name =
                            item['productName']?.toString() ??
                            item['name']?.toString() ??
                            'Product';

                        final quantity =
                            (item['quantity'] as num?)?.toInt() ?? 1;

                        final price =
                            (item['price'] as num?)?.toDouble() ?? 0;

                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(name),
                          subtitle: Text('Quantity: $quantity'),
                          trailing: Text(
                            '₹${(price * quantity).toStringAsFixed(2)}',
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
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
