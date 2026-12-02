import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart'; // Tambahan untuk lokasi

import '../core/app_colors.dart';
import '../services/report_service.dart';
import 'pilih_lokasi_screen.dart'; // Import file peta yang baru dibuat

class ReportFormScreen extends StatefulWidget {
  final bool isLost;

  const ReportFormScreen({super.key, required this.isLost});

  @override
  State<ReportFormScreen> createState() => _ReportFormScreenState();
}

class _ReportFormScreenState extends State<ReportFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final ImagePicker _picker = ImagePicker();
  final ReportService _reportService = ReportService();

  final namaController = TextEditingController();
  final lokasiController = TextEditingController();
  final deskripsiController = TextEditingController();
  final tanggalController = TextEditingController();

  // Controller informasi pelapor
  final pelaporController = TextEditingController();
  final kontakController = TextEditingController();

  String? kategori;

  Uint8List? imageBytes;
  String? imageName;

  // Variabel untuk menyimpan koordinat yang dipilih dari peta
  LatLng? _selectedLatLng;

  bool sedangMengirim = false;

  Color get reportColor => widget.isLost ? AppColors.red : AppColors.green;

  String get reportTitle =>
      widget.isLost ? 'Laporan Barang Hilang' : 'Laporan Barang Ditemukan';

  String get namaLabel => widget.isLost ? 'Nama Pelapor *' : 'Nama Penemu *';

  @override
  void dispose() {
    namaController.dispose();
    lokasiController.dispose();
    deskripsiController.dispose();
    tanggalController.dispose();
    pelaporController.dispose();
    kontakController.dispose();
    super.dispose();
  }

  // MEMILIH FOTO
  Future<void> pilihFoto(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        imageQuality: 75,
        maxWidth: 1200,
      );

      if (pickedFile != null) {
        final bytes = await pickedFile.readAsBytes();

        if (!mounted) return;

        setState(() {
          imageBytes = bytes;
          imageName = pickedFile.name;
        });
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal mengambil foto: $e')));
    }
  }

  // PILIH SUMBER FOTO
  void tampilkanPilihanFoto() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Pilih Foto Barang',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                ListTile(
                  leading: const Icon(
                    Icons.camera_alt,
                    color: AppColors.primary,
                  ),
                  title: const Text('Ambil dari Kamera'),
                  onTap: () {
                    Navigator.pop(context);
                    pilihFoto(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.photo_library,
                    color: AppColors.primary,
                  ),
                  title: const Text('Pilih dari Galeri'),
                  onTap: () {
                    Navigator.pop(context);
                    pilihFoto(ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // PILIH TANGGAL
  Future<void> pilihTanggal() async {
    final DateTime? selectedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (selectedDate != null && mounted) {
      setState(() {
        tanggalController.text =
            '${selectedDate.day.toString().padLeft(2, '0')}/'
            '${selectedDate.month.toString().padLeft(2, '0')}/'
            '${selectedDate.year}';
      });
    }
  }

  // FUNGSI MEMBUKA PETA & MEMILIH LOKASI
  Future<void> pilihLokasiDiPeta() async {
    final LatLng? pickedLocation = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const PilihLokasiScreen()),
    );

    if (pickedLocation != null && mounted) {
      setState(() {
        _selectedLatLng = pickedLocation;
        // Tampilkan koordinat di kolom form (bisa diganti dengan alamat jika pakai Geocoding)
        lokasiController.text =
            '${pickedLocation.latitude.toStringAsFixed(5)}, ${pickedLocation.longitude.toStringAsFixed(5)}';
      });
    }
  }

  // KIRIM LAPORAN KE FIREBASE
  Future<void> kirimLaporan() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (imageBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan upload foto barang terlebih dahulu.'),
          backgroundColor: AppColors.red,
        ),
      );
      return;
    }

    if (sedangMengirim) return;

    setState(() {
      sedangMengirim = true;
    });

    try {
      await _reportService.simpanLaporan(
        jenisLaporan: widget.isLost ? 'hilang' : 'ditemukan',
        namaBarang: namaController.text.trim(),
        namaPelapor: pelaporController.text.trim(),
        kontakPelapor: kontakController.text.trim(),
        kategori: kategori!,
        lokasi: lokasiController.text.trim(),
        tanggalKejadian: tanggalController.text.trim(),
        deskripsi: deskripsiController.text.trim(),
        fotoNama: imageName ?? '',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Laporan berhasil disimpan ke Firebase!'),
          backgroundColor: AppColors.green,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan laporan: $e'),
          backgroundColor: AppColors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          sedangMengirim = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          reportTitle,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.isLost
                    ? 'Laporkan Barang Hilang'
                    : 'Laporkan Barang Ditemukan',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.dark,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.isLost
                    ? 'Berikan informasi barang yang kamu kehilangan.'
                    : 'Berikan informasi barang yang kamu temukan.',
                style: const TextStyle(fontSize: 14, color: AppColors.grey),
              ),
              const SizedBox(height: 25),

              // FOTO BARANG
              const Text(
                'Foto Barang *',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: tampilkanPilihanFoto,
                child: Container(
                  width: double.infinity,
                  height: 190,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: imageBytes == null
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.add_a_photo_outlined,
                              size: 45,
                              color: AppColors.primary,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Tambah Foto Barang',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 5),
                            const Text(
                              'Klik untuk mengambil atau memilih foto',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.grey,
                              ),
                            ),
                          ],
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.memory(
                            imageBytes!,
                            width: double.infinity,
                            height: 190,
                            fit: BoxFit.cover,
                          ),
                        ),
                ),
              ),

              if (imageBytes != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        imageName ?? 'Foto barang',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.grey,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: tampilkanPilihanFoto,
                      icon: const Icon(Icons.edit, size: 16),
                      label: const Text('Ganti'),
                    ),
                    IconButton(
                      onPressed: () {
                        setState(() {
                          imageBytes = null;
                          imageName = null;
                        });
                      },
                      icon: const Icon(
                        Icons.delete_outline,
                        color: AppColors.red,
                      ),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 25),

              // NAMA BARANG
              const Text(
                'Nama Barang *',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 9),
              TextFormField(
                controller: namaController,
                decoration: inputDecoration(
                  'Contoh: Dompet, HP, Kunci Motor',
                  Icons.inventory_2_outlined,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nama barang wajib diisi';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 20),

              // KATEGORI
              const Text(
                'Kategori Barang *',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 9),
              DropdownButtonFormField<String>(
                initialValue: kategori,
                isExpanded: true,
                decoration: inputDecoration(
                  'Pilih kategori barang',
                  Icons.category_outlined,
                ),
                items:
                    const [
                      'Elektronik',
                      'Dompet dan Uang',
                      'Dokumen',
                      'Aksesoris',
                      'Kendaraan',
                      'Pakaian',
                      'Lainnya',
                    ].map((item) {
                      return DropdownMenuItem<String>(
                        value: item,
                        child: Text(item),
                      );
                    }).toList(),
                onChanged: (value) {
                  setState(() {
                    kategori = value;
                  });
                },
                validator: (value) {
                  if (value == null) {
                    return 'Silakan pilih kategori';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 20),

              // LOKASI (DIUBAH MENJADI INTERAKTIF PETA)
              const Text(
                'Lokasi Kejadian *',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 9),
              InkWell(
                onTap: pilihLokasiDiPeta,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _selectedLatLng != null
                          ? AppColors.primary
                          : AppColors.border,
                      width: _selectedLatLng != null ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        color: _selectedLatLng != null
                            ? AppColors.primary
                            : AppColors.grey,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          lokasiController.text.isEmpty
                              ? 'Pilih lokasi di peta...'
                              : lokasiController.text,
                          style: TextStyle(
                            color: lokasiController.text.isEmpty
                                ? AppColors.grey
                                : Colors.black87,
                            fontSize: 16,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const Icon(Icons.map_outlined, color: AppColors.primary),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // TANGGAL
              const Text(
                'Tanggal Kejadian *',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 9),
              TextFormField(
                controller: tanggalController,
                readOnly: true,
                onTap: pilihTanggal,
                decoration: inputDecoration(
                  'Pilih tanggal kejadian',
                  Icons.calendar_month_outlined,
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Tanggal wajib dipilih';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 20),

              // DESKRIPSI
              const Text(
                'Deskripsi Barang *',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 9),
              TextFormField(
                controller: deskripsiController,
                maxLines: 4,
                decoration: inputDecoration(
                  'Jelaskan ciri-ciri barang secara detail...',
                  Icons.description_outlined,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Deskripsi wajib diisi';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 25),

              // INFORMASI PELAPOR / PENEMU
              Text(
                widget.isLost ? 'Informasi Pelapor' : 'Informasi Penemu',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.dark,
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                'Informasi ini membantu orang lain menghubungi kamu.',
                style: TextStyle(fontSize: 13, color: AppColors.grey),
              ),

              const SizedBox(height: 15),

              // NAMA PELAPOR
              Text(
                namaLabel,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 9),
              TextFormField(
                controller: pelaporController,
                keyboardType: TextInputType.name,
                textCapitalization: TextCapitalization.words,
                decoration: inputDecoration(
                  'Masukkan nama lengkap',
                  Icons.person_outline,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nama wajib diisi';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 20),

              // NOMOR WHATSAPP
              const Text(
                'Nomor WhatsApp *',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 9),
              TextFormField(
                controller: kontakController,
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-\s]')),
                ],
                decoration: inputDecoration(
                  'Contoh: 081234567890',
                  Icons.phone_android_outlined,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nomor WhatsApp wajib diisi';
                  }

                  final angka = value.replaceAll(RegExp(r'[^0-9]'), '');

                  if (angka.length < 10 || angka.length > 15) {
                    return 'Masukkan nomor yang valid (10-15 digit)';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 30),

              // TOMBOL KIRIM
              SizedBox(
                width: double.infinity,
                height: 53,
                child: ElevatedButton(
                  onPressed: sedangMengirim ? null : kirimLaporan,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: reportColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: sedangMengirim
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Kirim Laporan',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 25),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration inputDecoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: AppColors.grey),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );
  }
}
