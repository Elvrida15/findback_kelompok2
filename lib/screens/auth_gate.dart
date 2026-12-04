
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:findback/screens/login_screen.dart';
import 'package:findback/screens/home_screen.dart';
import 'package:findback/screens/admin_dashboard.dart';

import '../services/auth_service.dart';

class AuthGate extends StatelessWidget {
  AuthGate({super.key});

  final AuthService _auth = AuthService();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _auth.authStateChanges,
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (authSnapshot.hasError) {
          return const Scaffold(
            body: Center(
              child: Text('Gagal memeriksa status login.'),
            ),
          );
        }

        final user = authSnapshot.data;

        if (user == null) {
          return const LoginScreen();
        }

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .snapshots(),
          builder: (context, profileSnapshot) {
            if (profileSnapshot.connectionState ==
                ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            if (profileSnapshot.hasError) {
              return const Scaffold(
                body: Center(
                  child: Text('Gagal mengambil data akun.'),
                ),
              );
            }

            if (!profileSnapshot.hasData ||
                !profileSnapshot.data!.exists) {
              return _errorScreen(
                'Data profil tidak ditemukan.',
              );
            }

            final data = profileSnapshot.data!.data();

            if (data == null) {
              return _errorScreen('Data profil kosong.');
            }

            final String role =
                (data['role'] ?? '').toString().toLowerCase();

            // ADMIN
            if (role == 'admin') {
              return const AdminDashboard();
            }

            // PELAPOR
            if (role == 'pelapor') {
              return const HomeScreen();
            }

            // PENEMU
            if (role == 'penemu') {
              return const HomeScreen();
            }

            // INFORMAN
            if (role == 'informan') {
              return const HomeScreen();
            }

            // AKUN LAMA
            if (role == 'user') {
              return const HomeScreen();
            }

            return _errorScreen(
              'Role akun tidak dikenali: $role',
            );
          },
        );
      },
    );
  }

  Widget _errorScreen(String pesan) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              pesan,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => _auth.logout(),
              child: const Text('Keluar dari Akun'),
            ),
          ],
        ),
      ),
    );
  }
}
