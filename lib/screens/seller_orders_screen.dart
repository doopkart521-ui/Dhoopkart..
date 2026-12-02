
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class SellerOrdersScreen extends StatelessWidget {
  const SellerOrdersScreen({super.key});

  static const List<String> orderStatuses = [
    'placed',
    'confirmed',
    'processing',
    'shipped',
    'delivered',
    'cancelled',
  ];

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

  Future<void> _updateSellerStatus({
    required BuildContext context,
    required String orderId,
    required String sellerId,
    required String status,
  }) async {
    try {
      final orderRef = FirebaseFirestore.instance
          .collection('orders')
          .doc(orderId);

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final snapshot = await transaction.get(orderRef);

        if (!snapshot.exists) {
          throw Exception('Order not found.');
        }

        final data = snapshot.data() ?? {};

        final existingStatuses =
            data['sellerOrderStatuses'] is Map
                ? Map<String, dynamic>.from(
                    data['sellerOrderStatuses'] as Map,
                  )
                : <String, dynamic>{};

        existingStatuses[sellerId] = status;

        transaction.update(orderRef, {
          'sellerOrderStatuses': existingStatuses,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Order status updated to ${status.toUpperCase()}',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to update status: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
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

          if (sellerId == null) {
            return const Center(
              child: Text('Please login again.'),
            );
          }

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

                final sellerStatuses =
                    order['sellerOrderStatuses'] is Map
                        ? Map<String, dynamic>.from(
                            order['sellerOrderStatuses'] as Map,
                          )
                        : <String, dynamic>{};

                final currentStatus =
                    sellerStatuses[sellerId]?.toString() ??
                    order['orderStatus']?.toString() ??
                    'placed';

                final selectedStatus =
                    orderStatuses.contains(currentStatus)
                        ? currentStatus
                        : 'placed';

                final createdAt = order['createdAt'];

                String date = 'Not Available';

                if (createdAt is Timestamp) {
                  date = createdAt
                      .toDate()
                      .toString()
                      .split('.')
                      .first;
                }

                var newStatus = selectedStatus;
                var isSaving = false;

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
                      _info(
                        'Your Status',
                        selectedStatus.toUpperCase(),
                      ),

                      const Divider(),

                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Update Order Status',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      const SizedBox(height: 10),

                      StatefulBuilder(
                        builder: (context, setLocalState) {
                          return Column(
                            children: [
                              DropdownButtonFormField<String>(
                                value: newStatus,
                                decoration: const InputDecoration(
                                  labelText: 'Select New Status',
                                  border: OutlineInputBorder(),
                                ),
                                items: orderStatuses.map((status) {
                                  return DropdownMenuItem<String>(
                                    value: status,
                                    child: Text(
                                      status.toUpperCase(),
                                    ),
                                  );
                                }).toList(),
                                onChanged: isSaving
                                    ? null
                                    : (value) {
                                        if (value != null) {
                                          setLocalState(() {
                                            newStatus = value;
                                          });
                                        }
                                      },
                              ),

                              const SizedBox(height: 12),

                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: isSaving ||
                                          newStatus == selectedStatus
                                      ? null
                                      : () async {
                                          setLocalState(() {
                                            isSaving = true;
                                          });

                                          await _updateSellerStatus(
                                            context: context,
                                            orderId: doc.id,
                                            sellerId: sellerId,
                                            status: newStatus,
                                          );

                                          setLocalState(() {
                                            isSaving = false;
                                          });
                                        },
                                  icon: isSaving
                                      ? const SizedBox(
                                          height: 18,
                                          width: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(Icons.save),
                                  label: Text(
                                    isSaving
                                        ? 'Updating...'
                                        : 'Update Status',
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),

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
