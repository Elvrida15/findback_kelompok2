import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AdminLaporanScreen extends StatelessWidget {
  const AdminLaporanScreen({super.key});

  Future<void> ubahStatus(
    BuildContext context,
    String id,
    String status,
  ) async {
    try {
      await FirebaseFirestore.instance.collection('laporan').doc(id).update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Status laporan berhasil diubah menjadi $status.'),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal mengubah status: $e')));
    }
  }

  Color warnaStatus(String status) {
    switch (status) {
      case 'menunggu':
        return Colors.orange;
      case 'disetujui':
        return Colors.green;
      case 'ditolak':
        return Colors.red;
      case 'selesai':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  Widget tombolStatus(BuildContext context, String id, String status) {
    if (status == 'menunggu') {
      return Wrap(
        spacing: 8,
        children: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            onPressed: () => ubahStatus(context, id, 'disetujui'),
            child: const Text('Setujui'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => ubahStatus(context, id, 'ditolak'),
            child: const Text('Tolak'),
          ),
        ],
      );
    }

    if (status == 'disetujui') {
      return ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
        ),
        onPressed: () => ubahStatus(context, id, 'selesai'),
        child: const Text('Tandai Selesai'),
      );
    }

    return const Text(
      'Tidak ada tindakan',
      style: TextStyle(color: Colors.grey),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Laporan'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('laporan').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Gagal mengambil laporan: ${snapshot.error}'),
            );
          }

          final dokumen = snapshot.data?.docs ?? [];

          if (dokumen.isEmpty) {
            return const Center(
              child: Text('Belum ada laporan dari pengguna.'),
            );
          }

          dokumen.sort((a, b) {
            final waktuA = a.data()['createdAt'];
            final waktuB = b.data()['createdAt'];

            final tanggalA = waktuA is Timestamp
                ? waktuA.toDate()
                : DateTime(2000);

            final tanggalB = waktuB is Timestamp
                ? waktuB.toDate()
                : DateTime(2000);

            return tanggalB.compareTo(tanggalA);
          });

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: dokumen.length,
            itemBuilder: (context, index) {
              final doc = dokumen[index];
              final data = doc.data();

              final namaBarang = data['namaBarang'] ?? '-';
              final jenis = data['jenisLaporan'] ?? '-';
              final pelapor = data['namaPelapor'] ?? '-';
              final lokasi = data['lokasi'] ?? '-';
              final deskripsi = data['deskripsi'] ?? '-';
              final kategori = data['kategori'] ?? '-';
              final status = data['status'] ?? 'menunggu';
              final fotoUrl = data['fotoUrl'] as String?;

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (fotoUrl != null && fotoUrl.isNotEmpty)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            fotoUrl,
                            height: 180,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) {
                              return Container(
                                height: 100,
                                color: Colors.grey.shade200,
                                child: const Center(
                                  child: Text('Foto tidak dapat ditampilkan'),
                                ),
                              );
                            },
                          ),
                        ),

                      const SizedBox(height: 12),

                      Text(
                        namaBarang.toString(),
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 6),
                      Text('Jenis laporan: $jenis'),
                      Text('Pelapor: $pelapor'),
                      Text('Kategori: $kategori'),
                      Text('Lokasi: $lokasi'),
                      Text('Deskripsi: $deskripsi'),

                      const SizedBox(height: 12),

                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: warnaStatus(status.toString())
                              .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Status: ${status.toString().toUpperCase()}',
                          style: TextStyle(
                            color: warnaStatus(status.toString()),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      tombolStatus(context, doc.id, status.toString()),
                    ],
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
