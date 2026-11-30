
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class SellerOrdersScreen extends StatelessWidget {
  const SellerOrdersScreen({super.key});

  Stream<QuerySnapshot<Map<String, dynamic>>> getSellerOrders() {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Stream.empty();
    }

    return FirebaseFirestore.instance
        .collection('orders')
        .where('sellerIds', arrayContains: user.uid)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Seller Orders'),
        backgroundColor: const Color(0xFFFFA726),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: getSellerOrders(),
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
                  Text('Your customer orders will appear here.'),
                ],
              ),
            );
          }

          final sellerId = FirebaseAuth.instance.currentUser?.uid;

          return ListView(
            padding: const EdgeInsets.all(15),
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

                final items = order['items'] is List
                    ? order['items'] as List
                    : [];

                final sellerItems = items.where((item) {
                  if (item is! Map) return false;
                  return item['sellerId']?.toString() == sellerId;
                }).toList();

                final total = sellerItems.fold<double>(
                  0,
                  (sum, item) {
                    final price =
                        (item['price'] as num?)?.toDouble() ?? 0;
                    final quantity =
                        (item['quantity'] as num?)?.toInt() ?? 1;
                    return sum + (price * quantity);
                  },
                );

                final customer =
                    order['customerName']?.toString() ?? 'Customer';

                final phone =
                    order['customerPhone']?.toString() ?? 'Not Provided';

                final address =
                    order['deliveryAddress']?.toString() ?? 'Not Provided';

                final status =
                    order['orderStatus']?.toString() ?? 'Placed';

                final createdAt = order['createdAt'];

                String date = 'Not Available';

                if (createdAt is Timestamp) {
                  date = createdAt
                      .toDate()
                      .toString()
                      .split('.')
                      .first;
                }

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
                      '$customer • ₹${total.toStringAsFixed(2)}',
                    ),
                    childrenPadding: const EdgeInsets.all(14),
                    children: [
                      _info('Customer', customer),
                      _info('Phone', phone),
                      _info('Address', address),
                      _info('Order Date', date),
                      _info('Order Status', status),
                      const Divider(),

                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Your Products',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      const SizedBox(height: 8),

                      ...sellerItems.map((item) {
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
            width: 110,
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
