
import 'package:flutter/material.dart';

import '../models/seller_model.dart';
import '../services/seller_service.dart';

class AdminSellersScreen extends StatefulWidget {
  const AdminSellersScreen({super.key});

  @override
  State<AdminSellersScreen> createState() =>
      _AdminSellersScreenState();
}

class _AdminSellersScreenState extends State<AdminSellersScreen> {
  final SellerService _sellerService = SellerService();

  late Stream<List<SellerModel>> pendingSellers;

  @override
  void initState() {
    super.initState();
    loadSellers();
  }

  void loadSellers() {
    pendingSellers = _sellerService.getPendingSellers();
  }

  Future<void> refreshSellers() async {
    setState(() {
      loadSellers();
    });

    // StreamBuilder automatically receives the new stream.
    await Future<void>.delayed(
      const Duration(milliseconds: 300),
    );
  }

  void showSellerDetails(SellerModel seller) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Seller Details',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  detail('Shop Name', seller.shopName),
                  detail('Owner Name', seller.ownerName),
                  detail('Email', seller.email),
                  detail('Phone', seller.phone),
                  detail('Address', seller.address),
                  detail('City', seller.city),
                  detail('State', seller.state),
                  detail('PIN Code', seller.pincode),
                  detail('Description', seller.description),
                  detail('Application Status', seller.status),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Close'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget detail(String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value.isEmpty ? 'Not provided' : value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget sellerCard(SellerModel seller) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFFFFE0B2),
                  child: Icon(
                    Icons.store,
                    color: Colors.deepOrange,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        seller.shopName,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        seller.ownerName,
                        style: const TextStyle(
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.hourglass_top,
                  color: Colors.orange,
                ),
              ],
            ),
            const Divider(height: 25),
            Text('Phone: ${seller.phone}'),
            const SizedBox(height: 5),
            Text('Email: ${seller.email}'),
            const SizedBox(height: 5),
            Text('City: ${seller.city}'),
            const SizedBox(height: 15),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => showSellerDetails(seller),
                    child: const Text('View Details'),
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: ElevatedButton(
                    onPressed: null,
                    child: Text('Review Pending'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Seller Management'),
        backgroundColor: const Color(0xFFFFA726),
        actions: [
          IconButton(
            onPressed: refreshSellers,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: StreamBuilder<List<SellerModel>>(
        stream: pendingSellers,
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Unable to load sellers: ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final sellers = snapshot.data ?? [];

          if (sellers.isEmpty) {
            return RefreshIndicator(
              onRefresh: refreshSellers,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 150),
                  Icon(
                    Icons.store_outlined,
                    size: 65,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 15),
                  Center(
                    child: Text(
                      'No Pending Seller Applications',
                      style: TextStyle(fontSize: 17),
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: refreshSellers,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Pending Applications: ${sellers.length}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 15),
                ...sellers.map(sellerCard),
              ],
            ),
          );
        },
      ),
    );
  }
}
