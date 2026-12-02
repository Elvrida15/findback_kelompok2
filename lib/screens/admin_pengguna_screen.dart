import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AdminPenggunaScreen extends StatelessWidget {
  const AdminPenggunaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Pengguna'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('users').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Gagal mengambil data pengguna: ${snapshot.error}'),
            );
          }

          final pengguna = snapshot.data?.docs ?? [];

          if (pengguna.isEmpty) {
            return const Center(child: Text('Belum ada pengguna terdaftar.'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: pengguna.length,
            itemBuilder: (context, index) {
              final data = pengguna[index].data();

              final nama = data['nama'] ?? 'Tanpa nama';
              final email = data['email'] ?? '-';
              final whatsapp = data['whatsapp'] ?? '-';
              final role = data['role'] ?? 'user';

              final isAdmin = role == 'admin';

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  leading: CircleAvatar(
                    radius: 25,
                    backgroundColor: isAdmin ? Colors.orange : Colors.green,
                    child: Icon(
                      isAdmin ? Icons.admin_panel_settings : Icons.person,
                      color: Colors.white,
                    ),
                  ),
                  title: Text(
                    nama.toString(),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Email: $email'),
                        Text('WhatsApp: $whatsapp'),
                        const SizedBox(height: 6),
                        Text(
                          'Role: ${role.toString().toUpperCase()}',
                          style: TextStyle(
                            color: isAdmin ? Colors.orange : Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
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
