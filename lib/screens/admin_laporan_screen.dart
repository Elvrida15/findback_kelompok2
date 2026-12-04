import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AdminLaporanScreen extends StatelessWidget {
  const AdminLaporanScreen({super.key});

  // MENGUBAH STATUS LAPORAN
  Future<void> ubahStatus(
    BuildContext context,
    String id,
    String status,
  ) async {
    if (status == 'disetujui') {
      final konfirmasi = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Verifikasi Laporan'),
            content: const Text(
              'Pastikan kamu sudah memeriksa ciri rahasia barang '
              'dan informasi pelapor sebelum menyetujui laporan ini.',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext, false);
                },
                child: const Text('Periksa Lagi'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(dialogContext, true);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Ya, Setujui'),
              ),
            ],
          );
        },
      );

      if (konfirmasi != true) return;
    }

    try {
      await FirebaseFirestore.instance.collection('laporan').doc(id).update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Status laporan berhasil diubah menjadi $status.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengubah status: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // MELIHAT CIRI RAHASIA BARANG
  Future<void> lihatCiriRahasia(BuildContext context, String id) async {
    try {
      final dokumenRahasia = await FirebaseFirestore.instance
          .collection('laporan')
          .doc(id)
          .collection('verifikasi')
          .doc('rahasia')
          .get();

      if (!context.mounted) return;

      if (!dokumenRahasia.exists) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Data ciri rahasia belum ditemukan.'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      final dataRahasia = dokumenRahasia.data() ?? {};

      final ciriRahasia = dataRahasia['ciriRahasia']?.toString() ?? '-';

      final uid = dataRahasia['uid']?.toString() ?? '-';

      showDialog(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Row(
              children: [
                Icon(Icons.lock_outline, color: Colors.blue),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Ciri Khusus Barang',
                    style: TextStyle(fontSize: 18),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.blue.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      ciriRahasia,
                      style: const TextStyle(fontSize: 15, height: 1.5),
                    ),
                  ),
                  const SizedBox(height: 15),
                  const Text(
                    'UID Pemilik Laporan:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 5),
                  SelectableText(uid, style: const TextStyle(fontSize: 12)),
                  const SizedBox(height: 15),
                  const Text(
                    'Informasi ini bersifat rahasia. '
                    'Jangan tampilkan kepada pengguna lain.',
                    style: TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ],
              ),
            ),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                child: const Text('Tutup'),
              ),
            ],
          );
        },
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengambil ciri rahasia: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // MENGUBAH STATUS KLAIM
  Future<void> ubahStatusKlaim(
    BuildContext context,
    String laporanId,
    String userId,
    String status,
  ) async {
    final keputusan = status == 'disetujui' ? 'menyetujui' : 'menolak';

    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Konfirmasi Klaim'),
          content: Text('Apakah kamu yakin ingin $keputusan klaim ini?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: status == 'disetujui'
                    ? Colors.green
                    : Colors.red,
                foregroundColor: Colors.white,
              ),
              child: Text(status == 'disetujui' ? 'Setujui' : 'Tolak'),
            ),
          ],
        );
      },
    );

    if (konfirmasi != true) return;

    try {
      await FirebaseFirestore.instance
          .collection('laporan')
          .doc(laporanId)
          .collection('klaim')
          .doc(userId)
          .update({
            'status': status,
            'updatedAt': FieldValue.serverTimestamp(),
          });

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Klaim berhasil $keputusan.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengubah status klaim: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // WARNA STATUS
  Color warnaStatus(String status) {
    switch (status) {
      case 'menunggu':
      case 'menunggu_admin':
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

  // MENAMPILKAN DAFTAR KLAIM
  Widget daftarKlaim(BuildContext context, String laporanId) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('laporan')
          .doc(laporanId)
          .collection('klaim')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(12),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              'Gagal mengambil klaim: ${snapshot.error}',
              style: const TextStyle(color: Colors.red),
            ),
          );
        }

        final klaimList = snapshot.data?.docs ?? [];

        if (klaimList.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'Belum ada pengguna yang mengajukan klaim.',
              style: TextStyle(color: Colors.grey),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Jumlah klaim: ${klaimList.length}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            ...klaimList.map((klaimDoc) {
              final data = klaimDoc.data();

              final uid = data['uid']?.toString() ?? klaimDoc.id;
              final jawaban = data['jawaban']?.toString() ?? '-';
              final status = data['status']?.toString() ?? 'menunggu_admin';

              final waktu = data['createdAt'];
              final tanggal = waktu is Timestamp
                  ? waktu.toDate().toString().substring(0, 16)
                  : 'Belum tersedia';

              return Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.06),
                  border: Border.all(
                    color: Colors.orange.withValues(alpha: 0.3),
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.person_outline, color: Colors.orange),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Pengajuan Klaim',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: warnaStatus(status).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            status.toUpperCase(),
                            style: TextStyle(
                              color: warnaStatus(status),
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Jawaban ciri-ciri barang:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Text(jawaban, style: const TextStyle(height: 1.4)),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'UID Pengklaim: $uid',
                      style: const TextStyle(fontSize: 11),
                    ),
                    Text(
                      'Waktu pengajuan: $tanggal',
                      style: const TextStyle(fontSize: 11),
                    ),
                    const SizedBox(height: 10),

                    if (status == 'menunggu_admin' || status == 'menunggu')
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ElevatedButton.icon(
                            onPressed: () {
                              lihatCiriRahasia(context, laporanId);
                            },
                            icon: const Icon(Icons.lock_outline),
                            label: const Text('Bandingkan Ciri'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: () {
                              ubahStatusKlaim(
                                context,
                                laporanId,
                                klaimDoc.id,
                                'disetujui',
                              );
                            },
                            icon: const Icon(Icons.check),
                            label: const Text('Setujui Klaim'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: () {
                              ubahStatusKlaim(
                                context,
                                laporanId,
                                klaimDoc.id,
                                'ditolak',
                              );
                            },
                            icon: const Icon(Icons.close),
                            label: const Text('Tolak Klaim'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              );
            }),
          ],
        );
      },
    );
  }

  // TOMBOL STATUS LAPORAN
  Widget tombolStatus(BuildContext context, String id, String status) {
    if (status == 'menunggu') {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              ubahStatus(context, id, 'disetujui');
            },
            icon: const Icon(Icons.verified),
            label: const Text('Setujui / Verifikasi'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              ubahStatus(context, id, 'ditolak');
            },
            icon: const Icon(Icons.close),
            label: const Text('Tolak'),
          ),
        ],
      );
    }

    if (status == 'disetujui') {
      return ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
        ),
        onPressed: () {
          ubahStatus(context, id, 'selesai');
        },
        icon: const Icon(Icons.check_circle),
        label: const Text('Tandai Selesai'),
      );
    }

    if (status == 'ditolak') {
      return const Text(
        'Laporan telah ditolak.',
        style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
      );
    }

    return const Text(
      'Laporan telah selesai.',
      style: TextStyle(color: Colors.blue, fontWeight: FontWeight.w600),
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
              final kontak = data['kontakPelapor'] ?? '-';
              final lokasi = data['lokasi'] ?? '-';
              final deskripsi = data['deskripsi'] ?? '-';
              final kategori = data['kategori'] ?? '-';
              final tanggal = data['tanggalKejadian'] ?? '-';
              final status = data['status'] ?? 'menunggu';
              final fotoUrl = data['fotoUrl'] as String?;

              return Card(
                margin: const EdgeInsets.only(bottom: 18),
                clipBehavior: Clip.antiAlias,
                elevation: 3,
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
                      const SizedBox(height: 8),
                      Text('Jenis laporan: $jenis'),
                      Text('Pelapor / Penemu: $pelapor'),
                      Text('Nomor WhatsApp: $kontak'),
                      Text('Kategori: $kategori'),
                      Text('Lokasi: $lokasi'),
                      Text('Tanggal kejadian: $tanggal'),
                      Text('Deskripsi: $deskripsi'),
                      const SizedBox(height: 12),

                      // STATUS LAPORAN
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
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
                      const SizedBox(height: 15),

                      // TOMBOL LIHAT CIRI RAHASIA
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            lihatCiriRahasia(context, doc.id);
                          },
                          icon: const Icon(Icons.lock_outline),
                          label: const Text('Lihat Ciri Rahasia Barang'),
                        ),
                      ),
                      const SizedBox(height: 10),

                      // TOMBOL VERIFIKASI LAPORAN
                      tombolStatus(context, doc.id, status.toString()),

                      const SizedBox(height: 18),
                      const Divider(),

                      // BAGIAN KLAIM
                      const Row(
                        children: [
                          Icon(Icons.fact_check_outlined, color: Colors.blue),
                          SizedBox(width: 8),
                          Text(
                            'Pemeriksaan Klaim',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      daftarKlaim(context, doc.id),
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
