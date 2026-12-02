import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ReportService {
  final CollectionReference<Map<String, dynamic>> laporan = FirebaseFirestore
      .instance
      .collection('laporan');

  Future<void> simpanLaporan({
    required String jenisLaporan,
    required String namaBarang,
    required String namaPelapor,
    required String kontakPelapor,
    required String kategori,
    required String lokasi,
    required String tanggalKejadian,
    required String deskripsi,
    String fotoNama = '',
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    await laporan.add({
      'uid': user.uid,
      'jenisLaporan': jenisLaporan,
      'namaBarang': namaBarang,
      'namaPelapor': namaPelapor,
      'kontakPelapor': kontakPelapor,
      'kategori': kategori,
      'lokasi': lokasi,
      'tanggalKejadian': tanggalKejadian,
      'deskripsi': deskripsi,
      'fotoNama': fotoNama,
      'fotoUrl': '',
      'status': 'menunggu',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
