
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final Set<String> _savingOrders = {};

  static const List<String> orderStatuses = [
    'placed',
    'confirmed',
    'processing',
    'shipped',
    'delivered',
    'cancelled',
  ];

  static const List<String> paymentStatuses = [
    'pending',
    'paid',
    'failed',
    'refunded',
  ];

  Stream<QuerySnapshot<Map<String, dynamic>>> getOrders() {
    return _firestore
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

  Future<void> _updateOrderField({
    required String orderId,
    required String field,
    required String value,
  }) async {
    final key = '$orderId-$field';

    if (_savingOrders.contains(key)) return;

    setState(() => _savingOrders.add(key));

    try {
      await _firestore.collection('orders').doc(orderId).update({
        field: value,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Order updated successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Update failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _savingOrders.remove(key));
      }
    }
  }

  Widget _statusDropdown({
    required String orderId,
    required String field,
    required String currentValue,
    required List<String> options,
    required String label,
  }) {
    final key = '$orderId-$field';
    final safeValue =
        options.contains(currentValue) ? currentValue : options.first;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            key: ValueKey('$key-$safeValue'),
            initialValue: safeValue,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
            ),
            items: options.map((status) {
              return DropdownMenuItem(
                value: status,
                child: Text(status.toUpperCase()),
              );
            }).toList(),
            onChanged: _savingOrders.contains(key)
                ? null
                : (value) {
                    if (value == null || value == currentValue) return;

                    _updateOrderField(
                      orderId: orderId,
                      field: field,
                      value: value,
                    );
                  },
          ),
          if (_savingOrders.contains(key))
            const LinearProgressIndicator(),
        ],
      ),
    );
  }

  Widget _sellerStatuses(String orderId) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore
          .collection('orders')
          .doc(orderId)
          .collection('sellerOrders')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text('Unable to load seller statuses.');
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(8),
            child: CircularProgressIndicator(),
          );
        }

        final sellers = snapshot.data?.docs ?? [];

        if (sellers.isEmpty) {
          return const Text('No seller orders found.');
        }

        return Column(
          children: sellers.map((sellerDoc) {
            final seller = sellerDoc.data();

            return _info(
              'Seller ${sellerDoc.id}',
              read(seller['status'], 'placed'),
            );
          }).toList(),
        );
      },
    );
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

                final customerName =
                    read(order['customerName'], 'Customer');
                final phone = read(order['customerPhone']);
                final address = read(order['deliveryAddress']);
                final total = number(order['totalAmount']);
                final subtotal = number(order['subtotal']);
                final deliveryCharge = number(order['deliveryCharge']);

                final paymentMethod =
                    read(order['paymentMethod'], 'COD');
                final paymentStatus =
                    read(order['paymentStatus'], 'pending');
                final orderStatus =
                    read(order['orderStatus'], 'placed');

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
                      _info('Order ID', doc.id),
                      _info('Customer', customerName),
                      _info('Phone', phone),
                      _info('Delivery Address', address),
                      _info('Order Date', formatDate(order['createdAt'])),

                      const Divider(),

                      _info(
                        'Subtotal',
                        '₹${subtotal.toStringAsFixed(2)}',
                      ),
                      _info(
                        'Delivery Charge',
                        '₹${deliveryCharge.toStringAsFixed(2)}',
                      ),
                      _info(
                        'Total Amount',
                        '₹${total.toStringAsFixed(2)}',
                      ),
                      _info('Payment Method', paymentMethod),

                      const Divider(),

                      _statusDropdown(
                        orderId: doc.id,
                        field: 'orderStatus',
                        currentValue: orderStatus,
                        options: orderStatuses,
                        label: 'Manage Order Status',
                      ),

                      _statusDropdown(
                        orderId: doc.id,
                        field: 'paymentStatus',
                        currentValue: paymentStatus,
                        options: paymentStatuses,
                        label: 'Manage Payment Status',
                      ),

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

                      _sellerStatuses(doc.id),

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
                          leading: const Icon(
                            Icons.inventory_2_outlined,
                          ),
                          title: Text(name),
                          subtitle: Text(
                            'Seller: ${read(item['sellerId'])}\n'
                            'Quantity: ${quantity.toInt()}\n'
                            'Price: ₹${price.toStringAsFixed(2)}',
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
