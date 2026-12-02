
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

  final Map<String, String> _selectedStatuses = {};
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

  String _formatStatus(String status) {
    return status
        .split('_')
        .map((word) =>
            word.isEmpty ? word : word[0].toUpperCase() +
                word.substring(1))
        .join(' ');
  }

  Future<void> _updateStatus({
    required String orderId,
    required String sellerId,
    required String status,
  }) async {
    if (_savingOrders.contains(orderId)) return;

    setState(() {
      _savingOrders.add(orderId);
    });

    try {
      await _orderService.updateSellerOrderStatus(
        orderId: orderId,
        sellerId: sellerId,
        status: status,
      );

      if (!mounted) return;

      setState(() {
        _selectedStatuses.remove(orderId);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Order status updated successfully'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Status update failed: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _savingOrders.remove(orderId);
        });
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
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _firestore
            .collection('orders')
            .where('sellerIds', arrayContains: sellerId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Error: ${snapshot.error}'),
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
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

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: sortedDocuments.length,
            itemBuilder: (context, index) {
              final doc = sortedDocuments[index];
              final data = doc.data();

              final allItems = data['items'] is List
                  ? List<Map<String, dynamic>>.from(
                      (data['items'] as List).map(
                        (item) => Map<String, dynamic>.from(item),
                      ),
                    )
                  : <Map<String, dynamic>>[];

              final sellerItems = allItems.where((item) {
                return item['sellerId'] == sellerId;
              }).toList();

              if (sellerItems.isEmpty) {
                return const SizedBox.shrink();
              }

              final statuses =
                  data['sellerOrderStatuses'] is Map
                      ? Map<String, dynamic>.from(
                          data['sellerOrderStatuses'])
                      : <String, dynamic>{};

              final currentStatus =
                  statuses[sellerId]?.toString() ??
                  data['orderStatus']?.toString() ??
                  'placed';

              final nextStatuses =
                  _nextStatuses(currentStatus);

              final selectedStatus =
                  _selectedStatuses[doc.id] ?? currentStatus;

              final sellerTotal = sellerItems.fold<double>(
                0,
                (total, item) {
                  final price =
                      (item['price'] as num?)?.toDouble() ?? 0;
                  final quantity =
                      (item['quantity'] as num?)?.toInt() ?? 1;
                  return total + price * quantity;
                },
              );

              final isSaving =
                  _savingOrders.contains(doc.id);

              return Card(
                margin: const EdgeInsets.only(bottom: 14),
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Order ID: ${doc.id}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Divider(),

                      Text(
                        'Customer: ${data['customerName'] ?? 'N/A'}',
                      ),
                      Text(
                        'Phone: ${data['customerPhone'] ?? 'N/A'}',
                      ),
                      Text(
                        'Address: ${data['deliveryAddress'] ?? 'N/A'}',
                      ),

                      const SizedBox(height: 12),
                      const Text(
                        'Your Products',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),

                      ...sellerItems.map((item) {
                        final price =
                            (item['price'] as num?)?.toDouble() ?? 0;
                        final quantity =
                            (item['quantity'] as num?)?.toInt() ?? 1;

                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            item['productName']?.toString() ??
                                'Product',
                          ),
                          subtitle: Text(
                            'Quantity: $quantity',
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
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        'Your Order Status: ${_formatStatus(currentStatus)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      if (nextStatuses.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          value: nextStatuses.contains(selectedStatus)
                              ? selectedStatus
                              : null,
                          decoration: const InputDecoration(
                            labelText: 'Update Order Status',
                            border: OutlineInputBorder(),
                          ),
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

                                  setState(() {
                                    _selectedStatuses[doc.id] = value;
                                  });

                                  _updateStatus(
                                    orderId: doc.id,
                                    sellerId: sellerId,
                                    status: value,
                                  );
                                },
                        ),
                      ] else
                        const Text(
                          'This order has reached its final status.',
                        ),

                      if (isSaving)
                        const Padding(
                          padding: EdgeInsets.only(top: 10),
                          child: LinearProgressIndicator(),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
