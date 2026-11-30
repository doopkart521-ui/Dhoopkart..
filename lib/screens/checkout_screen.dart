
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/cart_model.dart';
import '../models/order_model.dart';
import '../models/product_model.dart';
import '../services/cart_service.dart';
import '../services/order_service.dart';
import '../services/product_service.dart';
import 'my_orders_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();

  final CartService _cartService = CartService();
  final ProductService _productService = ProductService();
  final OrderService _orderService = OrderService();

  bool _placingOrder = false;
  bool _loadingProfile = true;

  String? get _userId => FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      _nameController.text = user.displayName ?? '';
      _phoneController.text = '';
    }

    if (mounted) {
      setState(() => _loadingProfile = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _placeOrder(List<CartModel> cartItems) async {
    if (_placingOrder) return;

    if (!_formKey.currentState!.validate()) return;

    final userId = _userId;

    if (userId == null) {
      _showMessage('Please login again.');
      return;
    }

    if (cartItems.isEmpty) {
      _showMessage('Your cart is empty.');
      return;
    }

    setState(() => _placingOrder = true);

    try {
      final verifiedItems = <Map<String, dynamic>>[];
      final sellerIds = <String>{};
      double subtotal = 0;

      // Verify every cart item against the current Firestore product.
      for (final cartItem in cartItems) {
        final ProductModel? product =
            await _productService.getProduct(cartItem.productId);

        if (product == null ||
            product.status != 'approved' ||
            !product.isActive) {
          throw Exception(
            '${cartItem.productName} is currently unavailable.',
          );
        }

        if (cartItem.quantity <= 0 || product.stock < cartItem.quantity) {
          throw Exception(
            'Insufficient stock for ${product.name}.',
          );
        }

        if (product.sellerId.isEmpty) {
          throw Exception('Seller information missing for ${product.name}.');
        }

        final itemTotal = product.price * cartItem.quantity;
        subtotal += itemTotal;
        sellerIds.add(product.sellerId);

        verifiedItems.add({
          'productId': product.productId,
          'sellerId': product.sellerId,
          'productName': product.name,
          'productImage': product.imageUrl,
          'price': product.price,
          'quantity': cartItem.quantity,
          'totalPrice': itemTotal,
        });
      }

      const deliveryCharge = 0.0;

      final order = OrderModel(
        orderId: '',
        userId: userId,
        customerName: _nameController.text.trim(),
        customerPhone: _phoneController.text.trim(),
        deliveryAddress: _addressController.text.trim(),
        items: verifiedItems,
        subtotal: subtotal,
        deliveryCharge: deliveryCharge,
        totalAmount: subtotal + deliveryCharge,
        paymentMethod: 'cod',
        paymentStatus: 'pending',
        orderStatus: 'placed',
      );

      // Create the order with seller IDs for Seller Orders.
      final orderId = await FirebaseFirestore.instance
          .collection('orders')
          .doc()
          .id;

      final orderWithId = OrderModel(
        orderId: orderId,
        userId: order.userId,
        customerName: order.customerName,
        customerPhone: order.customerPhone,
        deliveryAddress: order.deliveryAddress,
        items: order.items,
        subtotal: order.subtotal,
        deliveryCharge: order.deliveryCharge,
        totalAmount: order.totalAmount,
        paymentMethod: order.paymentMethod,
        paymentStatus: order.paymentStatus,
        orderStatus: order.orderStatus,
      );

      await FirebaseFirestore.instance
          .collection('orders')
          .doc(orderId)
          .set({
        ...orderWithId.toMap(),
        'sellerIds': sellerIds.toList(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await _cartService.clearCart(userId);

      if (!mounted) return;

      setState(() => _placingOrder = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Order placed successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const MyOrdersScreen(),
        ),
        (route) => route.isFirst,
      );
    } catch (e) {
      if (!mounted) return;

      setState(() => _placingOrder = false);

      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userId = _userId;

    if (userId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Checkout')),
        body: const Center(child: Text('Please login to continue.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout'),
      ),
      body: _loadingProfile
          ? const Center(child: CircularProgressIndicator())
          : StreamBuilder<List<CartModel>>(
              stream: _cartService.getCartItems(userId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Unable to load cart.'),
                  );
                }

                final cartItems = snapshot.data ?? [];

                if (cartItems.isEmpty) {
                  return const Center(
                    child: Text('Your cart is empty.'),
                  );
                }

                final total = _cartService.calculateTotal(cartItems);

                return Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      const Text(
                        'Delivery Details',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),

                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Full Name',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().length < 2) {
                            return 'Enter your full name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),

                      TextFormField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        maxLength: 10,
                        decoration: const InputDecoration(
                          labelText: 'Mobile Number',
                          border: OutlineInputBorder(),
                          counterText: '',
                        ),
                        validator: (value) {
                          if (value == null ||
                              !RegExp(r'^[6-9][0-9]{9}$')
                                  .hasMatch(value.trim())) {
                            return 'Enter a valid 10-digit mobile number';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),

                      TextFormField(
                        controller: _addressController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Complete Delivery Address',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().length < 10) {
                            return 'Enter your complete address';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 24),

                      const Text(
                        'Order Summary',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),

                      ...cartItems.map((item) {
                        return Card(
                          child: ListTile(
                            title: Text(item.productName),
                            subtitle: Text(
                              '₹${item.price.toStringAsFixed(2)} × ${item.quantity}',
                            ),
                            trailing: Text(
                              '₹${item.totalPrice.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        );
                      }),

                      const SizedBox(height: 12),

                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              _priceRow('Cart Total', total),
                              _priceRow('Delivery Charge', 0),
                              const Divider(),
                              _priceRow(
                                'Total Amount',
                                total,
                                bold: true,
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      const Text(
                        'Payment Method',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),

                      Card(
                        child: const ListTile(
                          leading: Icon(Icons.payments_outlined),
                          title: Text('Cash on Delivery'),
                          subtitle: Text(
                            'Pay when your order is delivered.',
                          ),
                          trailing: Icon(
                            Icons.check_circle,
                            color: Colors.green,
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),

                      SizedBox(
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _placingOrder
                              ? null
                              : () => _placeOrder(cartItems),
                          child: _placingOrder
                              ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                              : const Text(
                                  'Place Order',
                                  style: TextStyle(fontSize: 17),
                                ),
                        ),
                      ),

                      const SizedBox(height: 20),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Widget _priceRow(String title, double amount, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              fontSize: bold ? 17 : 15,
            ),
          ),
          Text(
            '₹${amount.toStringAsFixed(2)}',
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              fontSize: bold ? 17 : 15,
            ),
          ),
        ],
      ),
    );
  }
}
