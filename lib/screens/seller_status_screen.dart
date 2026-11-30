
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/seller_model.dart';
import '../services/seller_service.dart';

class SellerStatusScreen extends StatelessWidget {
  const SellerStatusScreen({super.key});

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
        title: const Text('Seller Application'),
        backgroundColor: const Color(0xFFFFA726),
      ),
      body: StreamBuilder<SellerModel?>(
        stream: SellerService().streamSeller(user.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load application status.'),
            );
          }

          final seller = snapshot.data;

          if (seller == null) {
            return const Center(
              child: Text('No seller application found.'),
            );
          }

          final status = seller.status.toLowerCase();

          Color statusColor;
          IconData statusIcon;
          String message;

          if (status == 'approved') {
            statusColor = Colors.green;
            statusIcon = Icons.check_circle;
            message = 'Congratulations! Your shop has been approved.';
          } else if (status == 'rejected') {
            statusColor = Colors.red;
            statusIcon = Icons.cancel;
            message = 'Your application was rejected. Please contact support.';
          } else {
            statusColor = Colors.orange;
            statusIcon = Icons.hourglass_top;
            message = 'Your application is waiting for Admin approval.';
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 20),

                const Icon(
                  Icons.storefront,
                  size: 75,
                  color: Color(0xFFFF9800),
                ),

                const SizedBox(height: 20),

                const Text(
                  'Your Shop',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 25),

                Card(
                  elevation: 3,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Shop Name',
                          style: TextStyle(color: Colors.grey),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          seller.shopName,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const Divider(height: 30),

                        const Text(
                          'Owner Name',
                          style: TextStyle(color: Colors.grey),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          seller.ownerName,
                          style: const TextStyle(fontSize: 16),
                        ),

                        const Divider(height: 30),

                        const Text(
                          'Application Status',
                          style: TextStyle(color: Colors.grey),
                        ),
                        const SizedBox(height: 12),

                        Row(
                          children: [
                            Icon(statusIcon, color: statusColor, size: 30),
                            const SizedBox(width: 10),
                            Text(
                              status.toUpperCase(),
                              style: TextStyle(
                                color: statusColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 20,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 15),

                        Text(
                          message,
                          style: const TextStyle(fontSize: 15),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                if (status == 'approved')
                  const Card(
                    color: Color(0xFFE8F5E9),
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Your seller account is approved. You can now access seller features once Product Upload is connected.',
                        style: TextStyle(color: Colors.green),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
