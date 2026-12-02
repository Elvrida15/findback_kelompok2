import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController searchController = TextEditingController();

  String selectedType = 'Semua';

  final CollectionReference<Map<String, dynamic>> laporan = FirebaseFirestore
      .instance
      .collection('laporan');

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cari Barang'),
        backgroundColor: const Color(0xFF1976D2),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Cari nama barang, lokasi, kategori...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  onPressed: () {
                    searchController.clear();
                    setState(() {});
                  },
                  icon: const Icon(Icons.close),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),

          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: ['Semua', 'hilang', 'ditemukan'].map((type) {
                final selected = selectedType == type;

                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(
                      type == 'Semua'
                          ? 'Semua'
                          : type == 'hilang'
                          ? 'Barang Hilang'
                          : 'Barang Ditemukan',
                    ),
                    selected: selected,
                    onSelected: (_) {
                      setState(() {
                        selectedType = type;
                      });
                    },
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 10),

          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: laporan.snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Gagal mengambil data laporan.'),
                  );
                }

                final docs = snapshot.data?.docs ?? [];

                final keyword = searchController.text.trim().toLowerCase();

                final results = docs.where((doc) {
                  final data = doc.data();

                  final nama = (data['namaBarang'] ?? '')
                      .toString()
                      .toLowerCase();

                  final lokasi = (data['lokasi'] ?? '')
                      .toString()
                      .toLowerCase();

                  final kategori = (data['kategori'] ?? '')
                      .toString()
                      .toLowerCase();

                  final jenis = (data['jenisLaporan'] ?? '')
                      .toString()
                      .toLowerCase();

                  final cocokKeyword =
                      keyword.isEmpty ||
                      nama.contains(keyword) ||
                      lokasi.contains(keyword) ||
                      kategori.contains(keyword) ||
                      jenis.contains(keyword);

                  final cocokJenis =
                      selectedType == 'Semua' || jenis == selectedType;

                  return cocokKeyword && cocokJenis;
                }).toList();

                results.sort((a, b) {
                  final aTime = a.data()['createdAt'] as Timestamp?;
                  final bTime = b.data()['createdAt'] as Timestamp?;

                  return (bTime?.millisecondsSinceEpoch ?? 0).compareTo(
                    aTime?.millisecondsSinceEpoch ?? 0,
                  );
                });

                if (results.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.search_off, size: 60, color: Colors.grey),
                        SizedBox(height: 10),
                        Text('Barang tidak ditemukan.'),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: results.length,
                  itemBuilder: (context, index) {
                    final data = results[index].data();

                    final nama = (data['namaBarang'] ?? '-').toString();
                    final lokasi = (data['lokasi'] ?? '-').toString();
                    final kategori = (data['kategori'] ?? '-').toString();
                    final jenis = (data['jenisLaporan'] ?? '').toString();
                    final fotoUrl = (data['fotoUrl'] ?? '').toString();
                    final status = (data['status'] ?? 'menunggu').toString();

                    final isLost = jenis == 'hilang';
                    final color = isLost ? Colors.red : Colors.green;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: fotoUrl.isNotEmpty
                                  ? Image.network(
                                      fotoUrl,
                                      width: 80,
                                      height: 80,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) =>
                                          _placeholder(color),
                                    )
                                  : _placeholder(color),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    nama,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    isLost
                                        ? 'Barang Hilang'
                                        : 'Barang Ditemukan',
                                    style: TextStyle(
                                      color: color,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text('Kategori: $kategori'),
                                  Text('Lokasi: $lokasi'),
                                  const SizedBox(height: 5),
                                  Text(
                                    'Status: ${status.toUpperCase()}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.orange,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _placeholder(Color color) {
    return Container(
      width: 80,
      height: 80,
      color: color.withValues(alpha: 0.12),
      child: Icon(Icons.inventory_2_outlined, color: color, size: 35),
    );
  }
}
