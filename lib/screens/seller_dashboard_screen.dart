
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/seller_model.dart';
import '../services/seller_service.dart';

import 'seller_register_screen.dart';
import 'seller_status_screen.dart';
import 'product_upload_screen.dart';
import 'my_products_screen.dart';
import 'seller_orders_screen.dart';

class SellerDashboardScreen extends StatelessWidget {
  const SellerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Please login first')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Seller Dashboard'),
        backgroundColor: const Color(0xFFFFA726),
      ),
      body: StreamBuilder<SellerModel?>(
        stream: SellerService().streamSeller(user.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'Unable to load seller dashboard.',
              ),
            );
          }

          final seller = snapshot.data;

          if (seller == null) {
            return _buildNoApplication(context);
          }

          final status = seller.status.toLowerCase();
          final isApproved =
              status == 'approved' && seller.isActive;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 10),

                const Icon(
                  Icons.storefront,
                  size: 75,
                  color: Color(0xFFFF9800),
                ),

                const SizedBox(height: 12),

                Text(
                  seller.shopName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 20),

                _statusCard(status, seller.isActive),

                const SizedBox(height: 25),

                const Text(
                  'Seller Controls',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 15),

                // Application Status
                _dashboardTile(
                  context,
                  icon: Icons.assignment,
                  title: 'Application Status',
                  subtitle:
                      'Check your seller application',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            const SellerStatusScreen(),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 12),

                // Upload Product
                _dashboardTile(
                  context,
                  icon: Icons.add_box,
                  title: 'Upload Product',
                  subtitle: isApproved
                      ? 'Add a new product to DhoopKart'
                      : 'Available after seller approval',
                  enabled: isApproved,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            const ProductUploadScreen(),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 12),

                // My Products
                _dashboardTile(
                  context,
                  icon: Icons.inventory_2,
                  title: 'My Products',
                  subtitle: isApproved
                      ? 'Manage products, price and stock'
                      : 'Available after seller approval',
                  enabled: isApproved,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            const MyProductsScreen(),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 12),

                // Seller Orders
                _dashboardTile(
                  context,
                  icon: Icons.receipt_long,
                  title: 'Seller Orders',
                  subtitle: isApproved
                      ? 'View and manage customer orders'
                      : 'Available after seller approval',
                  enabled: isApproved,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            const SellerOrdersScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildNoApplication(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.storefront,
              size: 70,
              color: Colors.orange,
            ),

            const SizedBox(height: 15),

            const Text(
              'Become a DhoopKart Seller',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 10),

            const Text(
              'Submit your shop details to start your seller application.',
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        const SellerRegisterScreen(),
                  ),
                );
              },
              child: const Text('Register as Seller'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusCard(String status, bool isActive) {
    Color color;
    String message;

    if (status == 'approved' && isActive) {
      color = Colors.green;
      message = 'Your seller account is approved.';
    } else if (status == 'rejected') {
      color = Colors.red;
      message = 'Your application has been rejected.';
    } else if (status == 'approved' && !isActive) {
      color = Colors.red;
      message =
          'Your seller account is currently suspended.';
    } else {
      color = Colors.orange;
      message = 'Waiting for Admin approval.';
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Text(
              'SELLER STATUS',
              style: TextStyle(
                color: Colors.grey.shade700,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            Text(
              status.toUpperCase(),
              style: TextStyle(
                color: color,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              message,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _dashboardTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool enabled = true,
  }) {
    return Card(
      child: ListTile(
        enabled: enabled,
        leading: Icon(
          icon,
          color: enabled ? Colors.orange : Colors.grey,
          size: 30,
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 16,
        ),
        onTap: enabled ? onTap : null,
      ),
    );
  }
}
