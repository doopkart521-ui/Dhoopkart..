
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/order_service.dart';

class SellerOrdersScreen extends StatefulWidget {
  const SellerOrdersScreen({super.key});

  @override
  State<SellerOrdersScreen> createState() =>
      _SellerOrdersScreenState();
}

class _SellerOrdersScreenState extends State<SellerOrdersScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;
  final OrderService _orderService = OrderService();

  final Set<String> _savingOrders = {};

  List<String> _nextStatuses(String status) {
    switch (status) {
      case 'placed':
        return ['confirmed', 'cancelled'];
      case 'confirmed':
        return ['processing', 'cancelled'];
      case 'processing':
        return ['shipped', 'cancelled'];
      case 'shipped':
        return ['delivered'];
      default:
        return [];
    }
  }

  String _read(dynamic value, [String fallback = 'N/A']) {
    if (value == null || value.toString().trim().isEmpty) {
      return fallback;
    }
    return value.toString();
  }

  double _number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _formatStatus(String status) {
    return status
        .split('_')
        .map((word) => word.isEmpty
            ? word
            : word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }

  String _formatDate(dynamic value) {
    DateTime? date;

    if (value is Timestamp) {
      date = value.toDate();
    } else if (value is DateTime) {
      date = value;
    }

    if (date == null) return 'Date unavailable';

    return '${date.day}/${date.month}/${date.year} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _updateStatus({
    required String orderId,
    required String sellerId,
    required String status,
  }) async {
    if (_savingOrders.contains(orderId)) return;

    setState(() => _savingOrders.add(orderId));

    try {
      await _orderService.updateSellerOrderStatus(
        orderId: orderId,
        sellerId: sellerId,
        status: status,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Order status updated successfully'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Status update failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _savingOrders.remove(orderId));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Please login first')),
      );
    }

    final sellerId = user.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Seller Orders'),
        backgroundColor: const Color(0xFFFFA726),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _firestore
            .collection('orders')
            .where('sellerIds', arrayContains: sellerId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text('Unable to load orders:\n${snapshot.error}'),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final documents = snapshot.data?.docs ?? [];

          if (documents.isEmpty) {
            return const Center(
              child: Text('No orders found'),
            );
          }

          final sortedDocuments = [...documents];

          sortedDocuments.sort((a, b) {
            final aDate = a.data()['createdAt'];
            final bDate = b.data()['createdAt'];

            final aTime = aDate is Timestamp
                ? aDate.toDate()
                : DateTime(2000);

            final bTime = bDate is Timestamp
                ? bDate.toDate()
                : DateTime(2000);

            return bTime.compareTo(aTime);
          });

          final orderCards = <Widget>[];

          for (final doc in sortedDocuments) {
            final data = doc.data();

            final rawItems = data['items'] is List
                ? data['items'] as List
                : [];

            final allItems = rawItems
                .whereType<Map>()
                .map((item) => Map<String, dynamic>.from(item))
                .toList();

            final sellerItems = allItems.where((item) {
              return item['sellerId']?.toString() == sellerId;
            }).toList();

            if (sellerItems.isEmpty) continue;

            final rawStatuses = data['sellerOrderStatuses'];

            final statuses = rawStatuses is Map
                ? Map<String, dynamic>.from(rawStatuses)
                : <String, dynamic>{};

            final currentStatus =
                statuses[sellerId]?.toString() ??
                data['orderStatus']?.toString() ??
                'placed';

            final nextStatuses = _nextStatuses(currentStatus);
            final isSaving = _savingOrders.contains(doc.id);

            final sellerTotal = sellerItems.fold<double>(
              0,
              (total, item) {
                return total +
                    _number(item['price']) *
                    _number(item['quantity']);
              },
            );

            orderCards.add(
              Card(
                margin: const EdgeInsets.only(bottom: 14),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Order ID: ${doc.id}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text('Date: ${_formatDate(data['createdAt'])}'),
                      const Divider(),

                      Text('Customer: ${_read(data['customerName'])}'),
                      Text('Phone: ${_read(data['customerPhone'])}'),
                      Text('Address: ${_read(data['deliveryAddress'])}'),

                      const SizedBox(height: 12),

                      const Text(
                        'Your Products',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),

                      ...sellerItems.map((item) {
                        final price = _number(item['price']);
                        final quantity = _number(item['quantity']);

                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            _read(
                              item['productName'] ??
                              item['name'] ??
                              item['title'],
                              'Product',
                            ),
                          ),
                          subtitle: Text(
                            'Quantity: ${quantity.toInt()}',
                          ),
                          trailing: Text(
                            '₹${(price * quantity).toStringAsFixed(2)}',
                          ),
                        );
                      }),

                      const Divider(),

                      Text(
                        'Your Total: ₹${sellerTotal.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),

                      const SizedBox(height: 10),

                      Text(
                        'Your Order Status: ${_formatStatus(currentStatus)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      if (nextStatuses.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          key: ValueKey('${doc.id}-$currentStatus'),
                          initialValue: null,
                          decoration: const InputDecoration(
                            labelText: 'Update Order Status',
                            border: OutlineInputBorder(),
                          ),
                          hint: const Text('Select new status'),
                          items: nextStatuses.map((status) {
                            return DropdownMenuItem<String>(
                              value: status,
                              child: Text(_formatStatus(status)),
                            );
                          }).toList(),
                          onChanged: isSaving
                              ? null
                              : (value) {
                                  if (value == null) return;

                                  _updateStatus(
                                    orderId: doc.id,
                                    sellerId: sellerId,
                                    status: value,
                                  );
                                },
                        ),
                      ] else
                        const Text('This order has reached its final status.'),

                      if (isSaving)
                        const Padding(
                          padding: EdgeInsets.only(top: 10),
                          child: LinearProgressIndicator(),
                        ),
                    ],
                  ),
                ),
              ),
            );
          }

          if (orderCards.isEmpty) {
            return const Center(
              child: Text(
                'Orders exist, but no matching products were found for this seller.',
                textAlign: TextAlign.center,
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(12),
            children: orderCards,
          );
        },
      ),
    );
  }
}
