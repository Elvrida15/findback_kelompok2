import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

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
        title: const Text('Notifikasi'),
        backgroundColor: const Color(0xFF1976D2),
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('laporan')
            .where('uid', isEqualTo: user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return const Center(child: Text('Gagal mengambil notifikasi.'));
          }

          final docs = snapshot.data?.docs ?? [];

          final sortedDocs = docs.toList()
            ..sort((a, b) {
              final aTime = a.data()['createdAt'] as Timestamp?;
              final bTime = b.data()['createdAt'] as Timestamp?;

              return (bTime?.millisecondsSinceEpoch ?? 0).compareTo(
                aTime?.millisecondsSinceEpoch ?? 0,
              );
            });

          if (sortedDocs.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.notifications_off_outlined,
                    size: 65,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Belum ada notifikasi.',
                    style: TextStyle(color: Colors.grey),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Notifikasi laporan akan muncul di sini.',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: sortedDocs.length,
            itemBuilder: (context, index) {
              final data = sortedDocs[index].data();

              final nama = (data['namaBarang'] ?? '-').toString();
              final jenis = (data['jenisLaporan'] ?? '').toString();
              final status = (data['status'] ?? 'menunggu').toString();

              final isLost = jenis == 'hilang';

              Color statusColor;
              IconData statusIcon;
              String pesan;

              switch (status.toLowerCase()) {
                case 'disetujui':
                  statusColor = Colors.green;
                  statusIcon = Icons.check_circle_outline;
                  pesan = 'Laporan barang kamu telah disetujui.';
                  break;

                case 'ditolak':
                  statusColor = Colors.red;
                  statusIcon = Icons.cancel_outlined;
                  pesan = 'Laporan barang kamu ditolak.';
                  break;

                case 'selesai':
                  statusColor = Colors.blue;
                  statusIcon = Icons.task_alt;
                  pesan = 'Laporan barang kamu telah selesai.';
                  break;

                default:
                  statusColor = Colors.orange;
                  statusIcon = Icons.hourglass_empty;
                  pesan = 'Laporan barang kamu sedang menunggu pemeriksaan.';
              }

              final timestamp = data['createdAt'] as Timestamp?;
              final tanggal = timestamp == null
                  ? 'Waktu belum tersedia'
                  : _formatDate(timestamp.toDate());

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  leading: CircleAvatar(
                    backgroundColor: statusColor.withValues(alpha: 0.12),
                    child: Icon(statusIcon, color: statusColor),
                  ),
                  title: Text(
                    nama,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(isLost ? 'Barang Hilang' : 'Barang Ditemukan'),
                        const SizedBox(height: 4),
                        Text(pesan),
                        const SizedBox(height: 5),
                        Text(
                          tanggal,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  trailing: Icon(Icons.circle, size: 10, color: statusColor),
                ),
              );
            },
          );
        },
      ),
    );
  }

  static String _formatDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d-$m-${date.year}';
  }
}
