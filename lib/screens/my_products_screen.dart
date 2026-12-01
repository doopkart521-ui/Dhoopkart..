
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/product_model.dart';
import '../services/product_service.dart';

class MyProductsScreen extends StatelessWidget {
  const MyProductsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Please login first.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Products'),
        backgroundColor: const Color(0xFFFFA726),
      ),
      body: StreamBuilder<List<ProductModel>>(
        stream: ProductService().getSellerProducts(user.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load your products.'),
            );
          }

          final products = snapshot.data ?? [];

          if (products.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'You have not uploaded any products yet.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16),
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: products.length,
            itemBuilder: (context, index) {
              final product = products[index];

              return _ProductCard(
                product: product,
                sellerId: user.uid,
              );
            },
          );
        },
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final ProductModel product;
  final String sellerId;

  const _ProductCard({
    required this.product,
    required this.sellerId,
  });

  Color get _statusColor {
    switch (product.status.toLowerCase()) {
      case 'approved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = ProductService();

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _productImage(),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text('Category: ${product.category}'),
                      const SizedBox(height: 5),
                      Text(
                        '₹${product.price.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 17,
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text('Stock: ${product.stock}'),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Chip(
                  label: Text(product.status.toUpperCase()),
                  backgroundColor: _statusColor.withValues(alpha: 0.12),
                  labelStyle: TextStyle(
                    color: _statusColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Chip(
                  label: Text(
                    product.isActive ? 'ACTIVE' : 'INACTIVE',
                  ),
                  backgroundColor: product.isActive
                      ? Colors.green.withValues(alpha: 0.12)
                      : Colors.grey.withValues(alpha: 0.15),
                ),
              ],
            ),

            const Divider(),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _editPrice(context, service),
                  icon: const Icon(Icons.currency_rupee),
                  label: const Text('Edit Price'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _editStock(context, service),
                  icon: const Icon(Icons.inventory),
                  label: const Text('Edit Stock'),
                ),
                if (product.status.toLowerCase() == 'approved')
                  OutlinedButton.icon(
                    onPressed: () => _toggleActive(context, service),
                    icon: Icon(
                      product.isActive
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),
                    label: Text(
                      product.isActive ? 'Deactivate' : 'Activate',
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _productImage() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: product.imageUrl.isNotEmpty
          ? Image.network(
              product.imageUrl,
              width: 85,
              height: 85,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _imagePlaceholder(),
            )
          : _imagePlaceholder(),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      width: 85,
      height: 85,
      color: Colors.orange.shade50,
      child: const Icon(
        Icons.inventory_2,
        size: 35,
        color: Colors.orange,
      ),
    );
  }

  Future<void> _editPrice(
    BuildContext context,
    ProductService service,
  ) async {
    final controller = TextEditingController(
      text: product.price.toString(),
    );

    final value = await showDialog<double>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Update Product Price'),
          content: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
            ),
            decoration: const InputDecoration(
              labelText: 'New price (₹)',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final price = double.tryParse(controller.text.trim());

                if (price == null || price < 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Enter a valid price.'),
                    ),
                  );
                  return;
                }

                Navigator.pop(dialogContext, price);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (value == null) return;

    await _saveChange(
      context,
      () => service.updateSellerProduct(
        productId: product.productId,
        sellerId: sellerId,
        price: value,
      ),
    );
  }

  Future<void> _editStock(
    BuildContext context,
    ProductService service,
  ) async {
    final controller = TextEditingController(
      text: product.stock.toString(),
    );

    final value = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Update Product Stock'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Available quantity',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final stock = int.tryParse(controller.text.trim());

                if (stock == null || stock < 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Enter a valid stock quantity.'),
                    ),
                  );
                  return;
                }

                Navigator.pop(dialogContext, stock);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (value == null) return;

    await _saveChange(
      context,
      () => service.updateSellerProduct(
        productId: product.productId,
        sellerId: sellerId,
        stock: value,
      ),
    );
  }

  Future<void> _toggleActive(
    BuildContext context,
    ProductService service,
  ) async {
    final newValue = !product.isActive;

    await _saveChange(
      context,
      () => service.updateSellerProduct(
        productId: product.productId,
        sellerId: sellerId,
        isActive: newValue,
      ),
    );
  }

  Future<void> _saveChange(
    BuildContext context,
    Future<void> Function() update,
  ) async {
    try {
      await update();

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Product updated successfully.'),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Update failed: $e'),
        ),
      );
    }
  }
}
