
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'models/product_model.dart';
import 'models/cart_model.dart';

import 'services/product_service.dart';
import 'services/cart_service.dart';

import 'screens/login_screen.dart';
import 'screens/product_details_screen.dart';
import 'screens/checkout_screen.dart';
import 'screens/my_orders_screen.dart';
import 'screens/seller_dashboard_screen.dart';
import 'screens/seller_status_screen.dart';
import 'screens/product_upload_screen.dart';
import 'screens/admin_dashboard_screen.dart';

// COLORS
const Color saffron = Color(0xFFFF8A00);
const Color deepBrown = Color(0xFF45200E);
const Color gold = Color(0xFFFFC247);
const Color cream = Color(0xFFFFF7EC);
const Color lightBrown = Color(0xFFFFE8CC);

// MAIN
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const DhoopKartApp());
}

// APP
class DhoopKartApp extends StatelessWidget {
  const DhoopKartApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DhoopKart',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: cream,
        colorScheme: ColorScheme.fromSeed(
          seedColor: saffron,
          primary: saffron,
          secondary: deepBrown,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: cream,
          foregroundColor: deepBrown,
          elevation: 0,
        ),
      ),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          if (snapshot.hasData) {
            return const MainShell();
          }

          return LoginScreen(
            onLoginSuccess: () {},
          );
        },
      ),
    );
  }
}

// MAIN NAVIGATION
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const HomePage(),
      const SearchPage(),
      const CartPage(),
      const AccountPage(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        backgroundColor: Colors.white,
        indicatorColor: lightBrown,
        onDestinationSelected: (index) {
          setState(() {
            selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.search),
            label: 'Search',
          ),
          NavigationDestination(
            icon: Icon(Icons.shopping_cart_outlined),
            selectedIcon: Icon(Icons.shopping_cart),
            label: 'Cart',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Account',
          ),
        ],
      ),
    );
  }
}

// HOME PAGE
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  final List<String> categories = const [
    'Dhoop',
    'Agarbatti',
    'Puja Items',
    'Havan Samagri',
    'Camphor',
    'Other',
  ];

  void openProduct(BuildContext context, ProductModel product) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProductDetailsScreen(product: product),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.local_fire_department, color: saffron),
            SizedBox(width: 8),
            Text(
              'DhoopKart',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: deepBrown,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Aayushri',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AayushriPage(),
                ),
              );
            },
            icon: const Icon(
              Icons.spa_outlined,
              color: saffron,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // WELCOME BANNER
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [saffron, gold],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome to DhoopKart',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Har puja ko banaye aur bhi khaas.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                  ),
                ),
                SizedBox(height: 14),
                Text(
                  '🪔 Dhoop • Agarbatti • Puja Items',
                  style: TextStyle(
                    color: deepBrown,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          // AAYUSHRI BANNER
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AayushriPage(),
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: lightBrown,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: gold),
              ),
              child: const Row(
                children: [
                  Text('🌸', style: TextStyle(fontSize: 42)),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'AAYUSHRI',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                            color: deepBrown,
                          ),
                        ),
                        Text(
                          'Affordable Premium Dhoop Collection',
                          style: TextStyle(color: deepBrown),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.arrow_forward_ios, color: deepBrown),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          const SectionTitle(title: 'Shop by Category'),
          const SizedBox(height: 12),

          SizedBox(
            height: 100,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: categories.map((category) {
                return CategoryTile(
                  title: category,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CategoryProductsPage(
                          category: category,
                        ),
                      ),
                    );
                  },
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 24),

          const SectionTitle(title: 'Popular Products'),
          const SizedBox(height: 12),

          StreamBuilder<List<ProductModel>>(
            stream: ProductService().getApprovedProducts(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              if (snapshot.hasError) {
                return const Text('Unable to load products.');
              }

              final products = snapshot.data ?? [];

              if (products.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(25),
                    child: Text('Products will appear here soon.'),
                  ),
                );
              }

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: products.length,
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: .68,
                ),
                itemBuilder: (context, index) {
                  return ProductCard(
                    product: products[index],
                    onTap: () => openProduct(
                      context,
                      products[index],
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

// CATEGORY PRODUCTS PAGE
class CategoryProductsPage extends StatelessWidget {
  final String category;

  const CategoryProductsPage({
    super.key,
    required this.category,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(category)),
      body: StreamBuilder<List<ProductModel>>(
        stream: ProductService().getProductsByCategory(category),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load products.'),
            );
          }

          final products = snapshot.data ?? [];

          if (products.isEmpty) {
            return const Center(
              child: Text('No products available.'),
            );
          }

          return GridView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: products.length,
            gridDelegate:
                const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: .68,
            ),
            itemBuilder: (context, index) {
              return ProductCard(
                product: products[index],
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ProductDetailsScreen(
                        product: products[index],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

// SEARCH PAGE
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  String searchText = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Search Products')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              onChanged: (value) {
                setState(() {
                  searchText = value.trim().toLowerCase();
                });
              },
              decoration: InputDecoration(
                hintText: 'Search dhoop, agarbatti...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: StreamBuilder<List<ProductModel>>(
                stream: ProductService().getApprovedProducts(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  if (snapshot.hasError) {
                    return const Center(
                      child: Text('Unable to search products.'),
                    );
                  }

                  final allProducts = snapshot.data ?? [];

                  final results = allProducts.where((product) {
                    return product.name.toLowerCase().contains(searchText) ||
                        product.category.toLowerCase().contains(searchText);
                  }).toList();

                  if (results.isEmpty) {
                    return const Center(
                      child: Text('No products found.'),
                    );
                  }

                  return GridView.builder(
                    itemCount: results.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: .68,
                    ),
                    itemBuilder: (context, index) {
                      return ProductCard(
                        product: results[index],
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ProductDetailsScreen(
                                product: results[index],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// CART PAGE
class CartPage extends StatelessWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Please login first.')),
      );
    }

    final cartService = CartService();

    return Scaffold(
      appBar: AppBar(title: const Text('My Cart')),
      body: StreamBuilder<List<CartModel>>(
        stream: cartService.getCartItems(user.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return const Center(child: Text('Unable to load cart.'));
          }

          final items = snapshot.data ?? [];

          if (items.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.shopping_cart_outlined,
                    size: 75,
                    color: saffron,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Your cart is empty',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text('Add some products to continue.'),
                ],
              ),
            );
          }

          final total = cartService.calculateTotal(items);

          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];

                    return Card(
                      color: Colors.white,
                      child: ListTile(
                        leading: item.productImage.isNotEmpty
                            ? Image.network(
                                item.productImage,
                                width: 50,
                                height: 50,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                    const Icon(Icons.shopping_bag),
                              )
                            : const Icon(Icons.shopping_bag, size: 35),
                        title: Text(item.productName),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('₹${item.price.toStringAsFixed(2)}'),
                            Row(
                              children: [
                                IconButton(
                                  onPressed: () {
                                    cartService.decreaseQuantity(
                                      userId: user.uid,
                                      productId: item.productId,
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.remove_circle_outline,
                                  ),
                                ),
                                Text('${item.quantity}'),
                                IconButton(
                                  onPressed: () {
                                    cartService.increaseQuantity(
                                      userId: user.uid,
                                      productId: item.productId,
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.add_circle_outline,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.red,
                          ),
                          onPressed: () {
                            cartService.removeFromCart(
                              userId: user.uid,
                              productId: item.productId,
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.all(18),
                color: Colors.white,
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total Amount'),
                        Text(
                          '₹${total.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                            color: deepBrown,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: saffron,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.all(15),
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const CheckoutScreen(),
                            ),
                          );
                        },
                        child: const Text('Proceed to Checkout'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ACCOUNT PAGE
class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('My Account')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // PROFILE
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: lightBrown,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 38,
                  backgroundColor: saffron,
                  child: Icon(
                    Icons.person,
                    size: 45,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  user?.displayName ?? 'DhoopKart Customer',
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: deepBrown,
                  ),
                ),
                Text(user?.email ?? ''),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // MY ORDERS
          AccountItem(
            icon: Icons.receipt_long,
            title: 'My Orders',
            subtitle: 'Track your orders and order status',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const MyOrdersScreen(),
                ),
              );
            },
          ),

          // BECOME A SELLER
          AccountItem(
            icon: Icons.storefront_outlined,
            title: 'Become a Seller',
            subtitle: 'Register your shop on DhoopKart',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const SellerDashboardScreen(),
                ),
              );
            },
          ),

          // SELLER APPLICATION STATUS
          AccountItem(
            icon: Icons.pending_actions,
            title: 'Seller Application Status',
            subtitle: 'Check your seller approval status',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const SellerStatusScreen(),
                ),
              );
            },
          ),

          // SELLER DASHBOARD
          AccountItem(
            icon: Icons.dashboard_outlined,
            title: 'Seller Dashboard',
            subtitle: 'Manage your seller account',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const SellerDashboardScreen(),
                ),
              );
            },
          ),

          // UPLOAD PRODUCT
          AccountItem(
            icon: Icons.add_box_outlined,
            title: 'Upload a Product',
            subtitle: 'Add a new product to DhoopKart',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ProductUploadScreen(),
                ),
              );
            },
          ),

          // AAYUSHRI
          AccountItem(
            icon: Icons.spa_outlined,
            title: 'AAYUSHRI',
            subtitle: 'Explore our special dhoop collection',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AayushriPage(),
                ),
              );
            },
          ),

          // ADMIN DASHBOARD
          if (user != null)
            StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .snapshots(),
              builder: (context, snapshot) {
                final role = snapshot.data?.data()?['role'];

                if (role != 'admin') {
                  return const SizedBox.shrink();
                }

                return AccountItem(
                  icon: Icons.admin_panel_settings,
                  title: 'Admin Dashboard',
                  subtitle: 'Manage DhoopKart',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AdminDashboardScreen(),
                      ),
                    );
                  },
                );
              },
            ),

          // ABOUT
          AccountItem(
            icon: Icons.info_outline,
            title: 'About DhoopKart',
            subtitle: 'Online puja products marketplace',
            onTap: () {
              showAboutDialog(
                context: context,
                applicationName: 'DhoopKart',
                applicationVersion: '1.0.0',
                applicationLegalese: 'DhoopKart',
              );
            },
          ),

          // LOGOUT
          AccountItem(
            icon: Icons.logout,
            title: 'Logout',
            subtitle: 'Sign out of your account',
            onTap: () async {
              await FirebaseAuth.instance.signOut();
            },
          ),
        ],
      ),
    );
  }
}

// AAYUSHRI PAGE
class AayushriPage extends StatelessWidget {
  const AayushriPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AAYUSHRI'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(25),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [lightBrown, gold],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Column(
              children: [
                Text('🌸', style: TextStyle(fontSize: 55)),
                SizedBox(height: 12),
                Text(
                  'AAYUSHRI',
                  style: TextStyle(
                    fontSize: 29,
                    fontWeight: FontWeight.bold,
                    color: deepBrown,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Affordable Premium Dhoop',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: deepBrown,
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  'A special collection for your spiritual moments.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          const SectionTitle(title: 'Aayushri Products'),
          const SizedBox(height: 12),

          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('products')
                .where('brand', isEqualTo: 'Aayushri')
                .where('status', isEqualTo: 'approved')
                .where('isActive', isEqualTo: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              if (snapshot.hasError) {
                return const Center(
                  child: Text('Unable to load Aayushri products.'),
                );
              }

              final products = (snapshot.data?.docs ?? [])
                  .map((doc) {
                    return ProductModel.fromMap({
                      ...doc.data(),
                      'productId': doc.id,
                    });
                  })
                  .toList();

              if (products.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Icon(
                          Icons.spa_outlined,
                          size: 45,
                          color: saffron,
                        ),
                        SizedBox(height: 10),
                        Text(
                          'Aayushri products are coming soon.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              }

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: products.length,
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: .68,
                ),
                itemBuilder: (context, index) {
                  return ProductCard(
                    product: products[index],
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProductDetailsScreen(
                            product: products[index],
                          ),
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

// PRODUCT CARD
class ProductCard extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onTap;

  const ProductCard({
    super.key,
    required this.product,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 1,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: product.imageUrl.isNotEmpty
                  ? Image.network(
                      product.imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) {
                        return const ColoredBox(
                          color: lightBrown,
                          child: Icon(
                            Icons.image_not_supported_outlined,
                            size: 45,
                            color: deepBrown,
                          ),
                        );
                      },
                    )
                  : const ColoredBox(
                      color: lightBrown,
                      child: Icon(
                        Icons.spa_outlined,
                        size: 55,
                        color: deepBrown,
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 9, 10, 2),
              child: Text(
                product.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: deepBrown,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(
                product.category,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 5, 10, 10),
              child: Text(
                '₹${product.price.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: deepBrown,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// CATEGORY TILE
class CategoryTile extends StatelessWidget {
  final String title;
  final VoidCallback onTap;

  const CategoryTile({
    super.key,
    required this.title,
    required this.onTap,
  });

  IconData get categoryIcon {
    switch (title) {
      case 'Dhoop':
        return Icons.local_fire_department;
      case 'Agarbatti':
        return Icons.spa;
      case 'Puja Items':
        return Icons.temple_hindu;
      case 'Havan Samagri':
        return Icons.auto_awesome;
      case 'Camphor':
        return Icons.flare;
      default:
        return Icons.category;
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        width: 100,
        margin: const EdgeInsets.only(right: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              categoryIcon,
              color: saffron,
              size: 30,
            ),
            const SizedBox(height: 7),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: deepBrown,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// SECTION TITLE
class SectionTitle extends StatelessWidget {
  final String title;

  const SectionTitle({
    super.key,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.bold,
        color: deepBrown,
      ),
    );
  }
}

// ACCOUNT ITEM
class AccountItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const AccountItem({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: lightBrown,
          child: Icon(icon, color: deepBrown),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 16,
        ),
        onTap: onTap,
      ),
    );
  }
}
