import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  // DAFTAR AKUN
  Future<void> daftar({
    required String nama,
    required String email,
    required String password,
    required String whatsapp,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;

    if (user == null) {
      throw Exception('Akun gagal dibuat.');
    }

    try {
      await user.updateDisplayName(nama.trim());

      await _firestore.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'nama': nama.trim(),
        'email': email.trim(),
        'whatsapp': whatsapp.trim(),
        'role': 'user',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      await user.delete();
      rethrow;
    }
  }

  // LOGIN
  Future<void> login({required String email, required String password}) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // LUPA PASSWORD
  Future<void> lupaPassword(String email) async {
    if (email.trim().isEmpty) {
      throw Exception('Masukkan email terlebih dahulu.');
    }

    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  // LOGOUT
  Future<void> logout() async {
    await _auth.signOut();
  }
}
