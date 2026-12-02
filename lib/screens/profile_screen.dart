import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final namaController = TextEditingController();
  final whatsappController = TextEditingController();

  bool loading = false;
  bool initialized = false;
  bool sedangLogout = false;

  @override
  void dispose() {
    namaController.dispose();
    whatsappController.dispose();
    super.dispose();
  }

  // SIMPAN PERUBAHAN PROFIL
  Future<void> simpanProfil(String uid) async {
    if (namaController.text.trim().isEmpty ||
        whatsappController.text.trim().length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Periksa kembali nama dan nomor WhatsApp.'),
        ),
      );
      return;
    }

    setState(() => loading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('Akun belum login.');
      }

      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'nama': namaController.text.trim(),
        'whatsapp': whatsappController.text.trim(),
      });

      await user.updateDisplayName(namaController.text.trim());

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil berhasil diperbarui.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memperbarui profil: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  // LOGOUT TANPA AKSES FIRESTORE
  Future<void> logout() async {
    if (sedangLogout) return;

    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar Akun'),
        content: const Text('Apakah kamu yakin ingin keluar dari akun?'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (konfirmasi != true || !mounted) return;

    setState(() => sedangLogout = true);

    try {
      // Keluar langsung dari Firebase Authentication.
      // Tidak memerlukan izin membaca atau menulis Firestore.
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      // Kembali ke halaman utama aplikasi.
      // AuthGate akan menampilkan LoginScreen setelah logout.
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      if (!mounted) return;

      setState(() => sedangLogout = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal keluar dari akun: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // TAMPILAN ERROR PROFIL
  Widget tampilanError(String pesan) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 60),
            const SizedBox(height: 15),
            const Text(
              'Gagal mengambil data profil.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              pesan,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 25),
            ElevatedButton.icon(
              onPressed: sedangLogout ? null : logout,
              icon: const Icon(Icons.logout),
              label: Text(
                sedangLogout ? 'Sedang keluar...' : 'Keluar dari Akun',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.all(14),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Silakan login terlebih dahulu.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil Saya'),
        backgroundColor: const Color(0xFF1976D2),
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return tampilanError(snapshot.error.toString());
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return tampilanError('Data profil tidak ditemukan.');
          }

          final data = snapshot.data!.data();

          if (data == null) {
            return tampilanError('Data profil kosong.');
          }

          if (!initialized) {
            namaController.text = (data['nama'] ?? '').toString();

            whatsappController.text = (data['whatsapp'] ?? '').toString();

            initialized = true;
          }

          final email = (data['email'] ?? user.email ?? '-').toString();

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 15),

                const CircleAvatar(
                  radius: 48,
                  backgroundColor: Color(0xFFE3F2FD),
                  child: Icon(Icons.person, size: 55, color: Color(0xFF1976D2)),
                ),

                const SizedBox(height: 12),

                Text(
                  namaController.text.isEmpty
                      ? 'Pengguna FindBack'
                      : namaController.text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  email,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.grey),
                ),

                const SizedBox(height: 30),

                const Text(
                  'Informasi Akun',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 18),

                TextField(
                  controller: namaController,
                  onChanged: (_) {
                    setState(() {});
                  },
                  decoration: const InputDecoration(
                    labelText: 'Nama Lengkap',
                    prefixIcon: Icon(Icons.person_outline),
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 15),

                TextFormField(
                  key: ValueKey(email),
                  initialValue: email,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 15),

                TextField(
                  controller: whatsappController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Nomor WhatsApp',
                    prefixIcon: Icon(Icons.phone),
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 25),

                ElevatedButton.icon(
                  onPressed: loading || sedangLogout
                      ? null
                      : () => simpanProfil(user.uid),
                  icon: const Icon(Icons.save),
                  label: loading
                      ? const Text('Menyimpan...')
                      : const Text('Simpan Perubahan'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1976D2),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.all(15),
                  ),
                ),

                const SizedBox(height: 15),

                OutlinedButton.icon(
                  onPressed: sedangLogout ? null : logout,
                  icon: const Icon(Icons.logout, color: Colors.red),
                  label: Text(
                    sedangLogout ? 'Sedang keluar...' : 'Keluar dari Akun',
                    style: const TextStyle(color: Colors.red),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.all(15),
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
