
const {onCall, HttpsError} = require("firebase-functions/v2/https");
const {initializeApp} = require("firebase-admin/app");
const {getFirestore, FieldValue} = require("firebase-admin/firestore");

initializeApp();

const db = getFirestore();

/**
 * Menormalisasi teks untuk pencocokan jawaban klaim.
 * @param {string} teks Teks yang akan dinormalisasi.
 * @return {string} Hasil normalisasi.
 */
function normalisasi(teks) {
  return teks
      .toString()
      .toLowerCase()
      .normalize("NFD")
      .replace(/[\u0300-\u036f]/g, "")
      .replace(/[^\p{L}\p{N}]/gu, "");
}

exports.verifikasiKlaim = onCall(async (request) => {
  // 1. Pastikan pengguna sudah login.
  if (!request.auth) {
    throw new HttpsError(
        "unauthenticated",
        "Silakan login terlebih dahulu.",
    );
  }

  const uid = request.auth.uid;
  const laporanId = request.data.laporanId;
  const jawaban = request.data.jawaban;

  if (
    typeof laporanId !== "string" ||
    laporanId.trim() === "" ||
    typeof jawaban !== "string" ||
    jawaban.trim() === ""
  ) {
    throw new HttpsError(
        "invalid-argument",
        "Data klaim belum lengkap.",
    );
  }

  const laporanRef = db.collection("laporan").doc(laporanId);
  const rahasiaRef = laporanRef
      .collection("verifikasi")
      .doc("rahasia");
  const klaimRef = laporanRef
      .collection("klaim")
      .doc(uid);

  try {
    const hasil = await db.runTransaction(async (transaction) => {
      // 2. Ambil data laporan, rahasia, dan riwayat klaim.
      const laporanDoc = await transaction.get(laporanRef);
      const rahasiaDoc = await transaction.get(rahasiaRef);
      const klaimDoc = await transaction.get(klaimRef);

      if (!laporanDoc.exists) {
        throw new HttpsError(
            "not-found",
            "Laporan tidak ditemukan.",
        );
      }

      const laporan = laporanDoc.data();

      // 3. Klaim hanya untuk barang ditemukan yang disetujui.
      if (
        laporan.jenisLaporan !== "ditemukan" ||
        laporan.status !== "disetujui"
      ) {
        throw new HttpsError(
            "failed-precondition",
            "Laporan belum tersedia untuk klaim.",
        );
      }

      // Pemilik laporan tidak boleh mengklaim laporannya sendiri.
      if (laporan.uid === uid) {
        throw new HttpsError(
            "permission-denied",
            "Kamu tidak dapat mengklaim laporan sendiri.",
        );
      }

      if (!rahasiaDoc.exists) {
        throw new HttpsError(
            "failed-precondition",
            "Data verifikasi rahasia belum tersedia.",
        );
      }

      const ciriRahasia = rahasiaDoc.data().ciriRahasia;

      if (
        typeof ciriRahasia !== "string" ||
        ciriRahasia.trim() === ""
      ) {
        throw new HttpsError(
            "failed-precondition",
            "Ciri rahasia belum diisi.",
        );
      }

      const dataKlaim = klaimDoc.exists ? klaimDoc.data() : {};
      const percobaan = dataKlaim.jumlahPercobaan || 0;

      // 4. Jika sudah cocok, pengguna tidak perlu mengulang.
      if (
        dataKlaim.status === "menunggu_admin" ||
        dataKlaim.status === "disetujui_admin"
      ) {
        return {
          cocok: true,
          status: dataKlaim.status,
          pesan: "Klaim kamu sudah diteruskan untuk pemeriksaan admin.",
        };
      }

      // 5. Batasi maksimal tiga kali percobaan.
      if (percobaan >= 3) {
        throw new HttpsError(
            "resource-exhausted",
            "Kesempatan klaim sudah habis.",
        );
      }

      const jawabanCocok =
          normalisasi(jawaban) === normalisasi(ciriRahasia);

      const jumlahBaru = percobaan + 1;

      if (jawabanCocok) {
        transaction.set(klaimRef, {
          uid: uid,
          status: "menunggu_admin",
          jumlahPercobaan: jumlahBaru,
          createdAt: dataKlaim.createdAt ||
              FieldValue.serverTimestamp(),
          updatedAt: FieldValue.serverTimestamp(),
        }, {merge: true});

        return {
          cocok: true,
          status: "menunggu_admin",
          pesan: "Jawaban cocok. Klaim diteruskan kepada admin.",
        };
      }

      const terkunci = jumlahBaru >= 3;

      transaction.set(klaimRef, {
        uid: uid,
        status: terkunci ? "terkunci" : "belum_cocok",
        jumlahPercobaan: jumlahBaru,
        createdAt: dataKlaim.createdAt ||
            FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      }, {merge: true});

      return {
        cocok: false,
        status: terkunci ? "terkunci" : "belum_cocok",
        sisaPercobaan: 3 - jumlahBaru,
        pesan: terkunci ?
    "Kesempatan klaim habis. Hubungi admin." :
    "Jawaban belum cocok. Silakan periksa kembali.",
      };
    });

    return hasil;
  } catch (error) {
    if (error instanceof HttpsError) {
      throw error;
    }

    console.error("Kesalahan verifikasi klaim:", error);

    throw new HttpsError(
        "internal",
        "Terjadi kesalahan saat memeriksa klaim.",
    );
  }
});
