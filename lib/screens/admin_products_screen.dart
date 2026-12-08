
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AdminProductsScreen extends StatefulWidget {
  const AdminProductsScreen({super.key});

  @override
  State<AdminProductsScreen> createState() =>
      _AdminProductsScreenState();
}

class _AdminProductsScreenState
    extends State<AdminProductsScreen> {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final Set<String> _processing = {};

  Future<void> updateProductStatus(
    String productId,
    String status,
  ) async {
    if (_processing.contains(productId)) return;

    setState(() => _processing.add(productId));

    try {
      await _firestore
          .collection('products')
          .doc(productId)
          .update({
        'status': status,
        'isActive': status == 'approved',
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'approved'
                ? 'Product approved successfully!'
                : 'Product rejected successfully!',
          ),
          backgroundColor:
              status == 'approved' ? Colors.green : Colors.red,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _processing.remove(productId));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Product Management'),
        backgroundColor: const Color(0xFFFFA726),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _firestore
            .collection('products')
            .where('status', isEqualTo: 'pending')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load products.'),
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return const Center(
              child: Text(
                'No pending products!',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Pending Products: ${docs.length}',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),

              ...docs.map((doc) {
                final data = doc.data();
                final productId = doc.id;
                final name = data['name'] ?? 'Unnamed Product';
                final category = data['category'] ?? '';
                final description =
                    data['description'] ?? '';
                final price = data['price'] ?? 0;
                final stock = data['stock'] ?? 0;
                final imageUrl = data['imageUrl'] ?? '';
                final isProcessing =
                    _processing.contains(productId);

                return Card(
                  margin: const EdgeInsets.only(bottom: 18),
                  color: const Color(0xFFFFF0E8),
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius:
                                  BorderRadius.circular(10),
                              child: imageUrl.toString().isNotEmpty
                                  ? Image.network(
                                      imageUrl.toString(),
                                      width: 90,
                                      height: 90,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (_, __, ___) =>
                                              _imagePlaceholder(),
                                    )
                                  : _imagePlaceholder(),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name.toString(),
                                    style: const TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text('Category: $category'),
                                  Text('Price: ₹$price'),
                                  Text('Stock: $stock'),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 28),
                        Text(description.toString()),
                        const SizedBox(height: 12),
                        Text(
                          'Seller ID: ${data['sellerId'] ?? 'N/A'}',
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 18),

                        if (isProcessing)
                          const Center(
                            child: CircularProgressIndicator(),
                          )
                        else
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () =>
                                      updateProductStatus(
                                    productId,
                                    'approved',
                                  ),
                                  icon: const Icon(Icons.check),
                                  label: const Text('Approve'),
                                  style:
                                      ElevatedButton.styleFrom(
                                    backgroundColor: Colors.green,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () =>
                                      updateProductStatus(
                                    productId,
                                    'rejected',
                                  ),
                                  icon: const Icon(Icons.close),
                                  label: const Text('Reject'),
                                  style:
                                      ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      width: 90,
      height: 90,
      color: Colors.orange.shade100,
      child: const Icon(
        Icons.image,
        size: 40,
        color: Colors.orange,
      ),
    );
  }
}
