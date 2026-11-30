
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AdminUsersScreen extends StatelessWidget {
  const AdminUsersScreen({super.key});

  Stream<QuerySnapshot<Map<String, dynamic>>> getUsers() {
    return FirebaseFirestore.instance
        .collection('users')
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('User Management'),
        backgroundColor: const Color(0xFFFFA726),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: getUsers(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text('Unable to load users: ${snapshot.error}'),
              ),
            );
          }

          final users = snapshot.data?.docs ?? [];

          if (users.isEmpty) {
            return const Center(
              child: Text(
                'No Registered Users Found',
                style: TextStyle(fontSize: 18),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Total Users: ${users.length}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 15),

              ...users.map((doc) {
                final user = doc.data();

                final name =
                    user['name']?.toString() ?? 'Unknown User';

                final email =
                    user['email']?.toString() ?? 'No Email';

                final role =
                    user['role']?.toString() ?? 'customer';

                final phone =
                    user['phone']?.toString() ?? 'Not Provided';

                final isActive =
                    user['isActive'] is bool
                        ? user['isActive'] as bool
                        : true;

                final createdAt = user['createdAt'];

                String date = 'Not Available';

                if (createdAt is Timestamp) {
                  date = createdAt
                      .toDate()
                      .toString()
                      .split('.')
                      .first;
                }

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(12),
                    leading: CircleAvatar(
                      backgroundColor: Colors.orange.shade100,
                      child: const Icon(
                        Icons.person,
                        color: Colors.deepOrange,
                      ),
                    ),
                    title: Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(email),
                          Text('Phone: $phone'),
                          Text('Role: ${role.toUpperCase()}'),
                          Text('Joined: $date'),
                          const SizedBox(height: 5),
                          Row(
                            children: [
                              Icon(
                                isActive
                                    ? Icons.check_circle
                                    : Icons.cancel,
                                size: 16,
                                color: isActive
                                    ? Colors.green
                                    : Colors.red,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                isActive ? 'Active' : 'Inactive',
                                style: TextStyle(
                                  color: isActive
                                      ? Colors.green
                                      : Colors.red,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    trailing: const Icon(
                      Icons.keyboard_arrow_right,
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
}
