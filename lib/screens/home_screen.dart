import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/app_colors.dart';
import 'report_form_screen.dart';
import 'search_screen.dart';
import 'notification_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController searchController = TextEditingController();

  final CollectionReference<Map<String, dynamic>> laporan = FirebaseFirestore
      .instance
      .collection('laporan');

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void openReportForm(bool isLost) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => ReportFormScreen(isLost: isLost)),
    );
  }

  void openSearch() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const SearchScreen()),
    );
  }

  void openNotification() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const NotificationScreen()),
    );
  }

  void openProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ProfileScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,

      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'FindBack',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: openNotification,
            icon: const Icon(Icons.notifications_none, size: 27),
          ),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Halo, Selamat Datang!',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.dark,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Temukan barang yang hilang bersama FindBack.',
              style: TextStyle(fontSize: 14, color: AppColors.grey),
            ),

            const SizedBox(height: 25),

            // SEARCH DI HOME
            TextField(
              controller: searchController,
              onChanged: (value) {
                setState(() {});
              },
              decoration: InputDecoration(
                hintText: 'Cari barang...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  onPressed: () {
                    searchController.clear();
                    setState(() {});
                  },
                  icon: const Icon(Icons.close),
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),

            const SizedBox(height: 28),

            const Text(
              'Buat Laporan',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: AppColors.dark,
              ),
            ),

            const SizedBox(height: 15),

            Row(
              children: [
                Expanded(
                  child: reportButton(
                    icon: Icons.search_off,
                    title: 'Barang Hilang',
                    color: AppColors.red,
                    onTap: () => openReportForm(true),
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: reportButton(
                    icon: Icons.inventory_2_outlined,
                    title: 'Barang Ditemukan',
                    color: AppColors.green,
                    onTap: () => openReportForm(false),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 30),

            const Text(
              'Laporan Terbaru',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: AppColors.dark,
              ),
            ),

            const SizedBox(height: 15),

            // LAPORAN DARI FIRESTORE
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: laporan
                  .orderBy('createdAt', descending: true)
                  .snapshots(),

              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(30),
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: AppColors.red,
                            size: 40,
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Gagal mengambil laporan dari Firebase.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${snapshot.error}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final allReports = snapshot.data?.docs ?? [];

                final keyword = searchController.text.toLowerCase().trim();

                final filteredReports = allReports.where((doc) {
                  final data = doc.data();

                  final nama = (data['namaBarang'] ?? '')
                      .toString()
                      .toLowerCase();

                  final lokasi = (data['lokasi'] ?? '')
                      .toString()
                      .toLowerCase();

                  final jenis = (data['jenisLaporan'] ?? '')
                      .toString()
                      .toLowerCase();

                  final kategori = (data['kategori'] ?? '')
                      .toString()
                      .toLowerCase();

                  return nama.contains(keyword) ||
                      lokasi.contains(keyword) ||
                      jenis.contains(keyword) ||
                      kategori.contains(keyword);
                }).toList();

                if (filteredReports.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(25),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.inventory_2_outlined,
                            size: 55,
                            color: AppColors.grey,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            allReports.isEmpty
                                ? 'Belum ada laporan barang.'
                                : 'Barang tidak ditemukan.',
                            style: const TextStyle(
                              color: AppColors.grey,
                              fontSize: 14,
                            ),
                          ),
                          if (allReports.isEmpty) ...[
                            const SizedBox(height: 5),
                            const Text(
                              'Silakan buat laporan barang hilang '
                              'atau ditemukan.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.grey,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }

                return Column(
                  children: filteredReports.map((doc) {
                    final data = doc.data();

                    final nama = (data['namaBarang'] ?? 'Tanpa Nama')
                        .toString();

                    final jenis = (data['jenisLaporan'] ?? '').toString();

                    final lokasi = (data['lokasi'] ?? '-').toString();

                    final kategori = (data['kategori'] ?? '-').toString();

                    final namaPelapor = (data['namaPelapor'] ?? '-').toString();

                    final tanggal = (data['tanggalKejadian'] ?? '-').toString();

                    final status = (data['status'] ?? 'menunggu').toString();

                    final fotoUrl = (data['fotoUrl'] ?? '').toString();

                    final isLost = jenis == 'hilang';

                    final color = isLost ? AppColors.red : AppColors.green;

                    return reportCard(
                      name: nama,
                      type: isLost ? 'Barang Hilang' : 'Barang Ditemukan',
                      location: lokasi,
                      kategori: kategori,
                      pelapor: namaPelapor,
                      tanggal: tanggal,
                      status: status,
                      fotoUrl: fotoUrl,
                      color: color,
                      icon: isLost
                          ? Icons.search_off
                          : Icons.inventory_2_outlined,
                    );
                  }).toList(),
                );
              },
            ),

            const SizedBox(height: 25),
          ],
        ),
      ),

      // BOTTOM NAVIGATION
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: 0,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.grey,

        onTap: (index) {
          switch (index) {
            case 0:
              // Tetap di Home
              break;

            case 1:
              openSearch();
              break;

            case 2:
              openReportForm(true);
              break;

            case 3:
              openNotification();
              break;

            case 4:
              openProfile();
              break;
          }
        },

        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            label: 'Home',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Cari'),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_circle_outline),
            label: 'Lapor',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.notifications_none),
            label: 'Notifikasi',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Profil',
          ),
        ],
      ),
    );
  }

  // TOMBOL LAPORAN
  Widget reportButton({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 8),
          child: Column(
            children: [
              Icon(icon, color: color, size: 32),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // KARTU LAPORAN FIRESTORE
  Widget reportCard({
    required String name,
    required String type,
    required String location,
    required String kategori,
    required String pelapor,
    required String tanggal,
    required String status,
    required String fotoUrl,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: fotoUrl.isNotEmpty
                ? Image.network(
                    fotoUrl,
                    width: 75,
                    height: 75,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        width: 75,
                        height: 75,
                        color: color.withValues(alpha: 0.12),
                        child: Icon(icon, color: color, size: 30),
                      );
                    },
                  )
                : Container(
                    width: 75,
                    height: 75,
                    color: color.withValues(alpha: 0.12),
                    child: Icon(icon, color: color, size: 30),
                  ),
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.dark,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  type,
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 7),

                Text(
                  'Kategori: $kategori',
                  style: const TextStyle(fontSize: 12, color: AppColors.grey),
                ),

                const SizedBox(height: 3),

                Text(
                  'Lokasi: $location',
                  style: const TextStyle(fontSize: 12, color: AppColors.grey),
                ),

                const SizedBox(height: 3),

                Text(
                  '${type == 'Barang Hilang' ? 'Pelapor' : 'Penemu'}: $pelapor',
                  style: const TextStyle(fontSize: 12, color: AppColors.grey),
                ),

                const SizedBox(height: 3),

                Text(
                  'Tanggal: $tanggal',
                  style: const TextStyle(fontSize: 12, color: AppColors.grey),
                ),

                const SizedBox(height: 7),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 10,
                      color: Colors.orange,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
