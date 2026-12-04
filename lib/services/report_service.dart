
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class ReportService {
  final CollectionReference<Map<String, dynamic>> laporan =
      FirebaseFirestore.instance.collection('laporan');

  // KONFIGURASI CLOUDINARY
  static const String cloudName = 's5qhshl7';
  static const String uploadPreset = 'findback_upload';

  // UPLOAD FOTO KE CLOUDINARY
  Future<String> uploadFoto({
    required Uint8List fotoBytes,
    required String fotoNama,
  }) async {
    if (fotoBytes.isEmpty) {
      throw Exception('Foto belum dipilih.');
    }

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
    );

    try {
      final request = http.MultipartRequest('POST', uri);

      request.fields['upload_preset'] = uploadPreset;

      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          fotoBytes,
          filename: fotoNama.isNotEmpty
              ? fotoNama
              : 'foto_barang.jpg',
        ),
      );

      final streamedResponse = await request.send();

      final response = await http.Response.fromStream(
        streamedResponse,
      );

      final dynamic result = jsonDecode(response.body);

      if (response.statusCode != 200) {
        String pesan = 'Upload foto gagal.';

        if (result is Map && result['error'] is Map) {
          pesan =
              result['error']['message']?.toString() ?? pesan;
        }

        throw Exception(pesan);
      }

      if (result is! Map || result['secure_url'] == null) {
        throw Exception(
          'Cloudinary tidak memberikan URL foto.',
        );
      }

      final String fotoUrl = result['secure_url'].toString();

      if (fotoUrl.isEmpty) {
        throw Exception('URL foto kosong.');
      }

      return fotoUrl;
    } catch (e) {
      throw Exception('Gagal mengunggah foto: $e');
    }
  }

  // SIMPAN LAPORAN DAN DATA RAHASIA
  Future<void> simpanLaporan({
    required String jenisLaporan,
    required String namaBarang,
    required String namaPelapor,
    required String kontakPelapor,
    required String kategori,
    required String lokasi,
    required String tanggalKejadian,
    required String deskripsi,
    required Uint8List fotoBytes,
    String fotoNama = '',

    // CIRI KHUSUS YANG HANYA UNTUK VERIFIKASI ADMIN
    String ciriRahasia = '',
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    if (fotoBytes.isEmpty) {
      throw Exception('Foto barang belum dipilih.');
    }

    // UPLOAD FOTO KE CLOUDINARY
    final String fotoUrl = await uploadFoto(
      fotoBytes: fotoBytes,
      fotoNama: fotoNama,
    );

    try {
      // BUAT ID LAPORAN
      final documentRef = laporan.doc();

      // LOKASI PENYIMPANAN DATA RAHASIA
      final rahasiaRef = documentRef
          .collection('verifikasi')
          .doc('rahasia');

      // SIMPAN KEDUA DOKUMEN DALAM SATU BATCH
      final batch = FirebaseFirestore.instance.batch();

      // DATA LAPORAN UTAMA
      batch.set(documentRef, {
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
        'fotoUrl': fotoUrl,
        'status': 'menunggu',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // DATA RAHASIA UNTUK VERIFIKASI ADMIN
      batch.set(rahasiaRef, {
        'uid': user.uid,
        'ciriRahasia': ciriRahasia.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();
    } catch (e) {
      throw Exception(
        'Foto berhasil diunggah, tetapi gagal menyimpan laporan ke Firestore: $e',
      );
    }
  }
}
