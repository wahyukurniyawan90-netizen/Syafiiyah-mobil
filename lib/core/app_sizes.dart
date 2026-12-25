import 'package:flutter/material.dart';

/// TEMA UKURAN TERPUSAT — "CSS"-nya aplikasi (perintah Sandi
/// 2026-12-23: tombol/kotak kebesaran, kecilkan ±20%, seragam
/// semua halaman, satu tempat ubah).
///
/// CARA UBAH: cukup ubah angka di file INI saja. Semua halaman
/// yang memakai AppSizes / tema (app_theme.dart) / komponen
/// premium (premium_form.dart) ikut berubah sendiri, tidak perlu
/// mengedit halaman satu-satu.
///
/// Aturan untuk halaman baru / yang diubah:
/// - JANGAN menulis angka ukuran sendiri untuk tombol, kotak
///   isian, kartu, dan jarak. Pakai AppSizes.
/// - Tombol utama pakai PremiumPrimaryButton, tombol batal
///   PremiumCancelButton, isian premiumFieldDecoration atau
///   tema isian bawaan — ukurannya sudah dari sini.
/// - Halaman lama yang masih punya angka sendiri dikecilkan
///   bertahap saat halaman itu disentuh (tahap 1: tema global,
///   komponen premium, dan Buat Modul Ajar).
class AppSizes {
  AppSizes._();

  /// Pengali utama. 0.8 = 20% lebih kecil dari ukuran lama.
  /// Mau lebih kecil/besar lagi nanti: ubah angka ini saja,
  /// lalu sesuaikan batas aman tombol di bawah bila perlu.
  static const double skala = 0.8;

  // ---- Tombol -------------------------------------------------
  /// Tinggi tombol utama. Dulu 52, sekarang 44 (-15% tinggi,
  /// padding/font/ikon -20%) supaya tetap enak diketuk jari;
  /// tampilan keseluruhan terasa ±20% lebih kecil.
  static const double buttonHeight = 44;
  static const double buttonRadius = 16; // luwes modern (Sandi 2026-12-25: jangan kaku)
  static const double buttonFont = 13; // dulu 13.5
  static const double buttonIcon = 17; // dulu 19
  static const EdgeInsets buttonPadding =
      EdgeInsets.symmetric(horizontal: 14, vertical: 8); // dulu 16/12

  /// Tombol batal / teks. Dulu minimum 48.
  static const double cancelButtonHeight = 40;
  static const double cancelButtonFont = 12.5; // dulu 13

  // ---- Kotak isian (dropdown, judul, form) --------------------
  static const double inputRadius = 16; // luwes modern
  static const EdgeInsets inputPadding =
      EdgeInsets.symmetric(horizontal: 12, vertical: 9); // dulu 14/12
  static const double inputFont = 12.5;
  static const double inputLabelFont = 12; // dulu 12.5
  static const double inputIcon = 17; // dulu 19
  static const double fieldGap = 8; // jarak antar isian, dulu 10

  // ---- Kartu, dialog, lembar bawah ----------------------------
  static const double cardRadius = 20; // luwes modern
  static const double cardPadding = 10; // dulu 12
  static const double dialogRadius = 26; // luwes modern
  static const double sheetRadius = 26; // luwes modern
  static const EdgeInsets dialogInset =
      EdgeInsets.symmetric(horizontal: 16, vertical: 20); // dulu 20/24

  // ---- Jarak & halaman ----------------------------------------
  static const double sectionGap = 8; // dulu 9-10
  static const double pagePaddingH = 12; // dulu 14
  static const double tileIcon = 34; // dulu 38

  // ---- Kepala form & app bar ----------------------------------
  static const double formHeaderIconBox = 38; // dulu 44
  static const double formHeaderIcon = 20; // dulu 23
  static const double formHeaderTitle = 14.5; // dulu 15.5
  static const double formHeaderSubtitle = 11; // dulu 11.5
  static const double appBarTitle = 14.5; // dulu 15.5
  static const double appBarRadius = 18; // dulu 22

  // ---- Font satu kesatuan (Sandi 2026-12-25: jangan terlalu besar)
  static const double fontTitle = 14.5; // judul halaman/kartu besar
  static const double fontStepTitle = 16; // judul langkah wizard
  static const double fontCardTitle = 12.5; // judul kartu/baris
  static const double fontBody = 12; // isi
  static const double fontCaption = 10.5; // keterangan
  static const double fontSmall = 10; // chip/label kecil
  static const double fontBadge = 9.5; // lencana status
  static const double fontMicro = 9; // label sangat kecil, jangan di bawah ini

  // ---- SnackBar, pemilih tanggal/jam, loading ------------------
  static const double snackRadius = 16; // luwes, senada tombol
  static const double snackFont = fontBody;
  static const EdgeInsets snackPadding =
      EdgeInsets.symmetric(horizontal: 14, vertical: 11);
  static const EdgeInsets snackMargin =
      EdgeInsets.fromLTRB(12, 0, 12, 14);
  static const double pickerRadius = dialogRadius;
  static const double loadingSpinner = 22;
  static const double loadingIconBox = 44;

  // ---- Chip ----------------------------------------------------
  static const double chipFont = 11.5; // dulu 12
  static const EdgeInsets chipPadding =
      EdgeInsets.symmetric(horizontal: 9, vertical: 5);
  static const double chipMinHeight = 36;

  // ---- Menu bawah & ruang aman isi (tes Vivo 2026-12-25) -------
  /// Tinggi total menu bawah potret (lingkaran menonjol + bar +
  /// padding bawah). Isi gulir WAJIB menyisakan ruang ini + 16
  /// agar baris terakhir (mis. sakelar Mode Gelap di Profil)
  /// tidak tertutup menu bawah.
  static const double bottomNavHeight = 112;
  static const double bottomNavClearance = bottomNavHeight + 20;
  /// Landscape: menu bawah ramping dan TIDAK menimpa isi
  /// (extendBody mati), jadi ruang bawah cukup kecil.
  static const double bottomNavHeightLandscape = 72;
  static const double landscapeMaxHeight = 500;
  static const double premiumCardRadius = 22; // luwes modern, tidak kaku
  static const EdgeInsets premiumCardPadding = EdgeInsets.all(13);

  /// Gaya tombol Material bawaan (Elevated/Filled/Outlined/Text)
  /// supaya tombol polos di halaman mana pun ikut ukuran yang
  /// sama tanpa diubah satu-satu.
  static ButtonStyle materialButtonStyle({
    Color? background,
    Color? foreground,
  }) {
    return ButtonStyle(
      minimumSize:
          MaterialStateProperty.all(Size(0, buttonHeight)),
      padding: MaterialStateProperty.all(buttonPadding),
      textStyle: MaterialStateProperty.all(
        TextStyle(fontSize: buttonFont, fontWeight: FontWeight.w800),
      ),
      shape: MaterialStateProperty.all(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
        ),
      ),
      backgroundColor: background == null
          ? null
          : MaterialStateProperty.resolveWith(
              (states) => states.contains(MaterialState.disabled)
                  ? background.withOpacity(0.45)
                  : background),
      foregroundColor: foreground == null
          ? null
          : MaterialStateProperty.resolveWith(
              (states) => states.contains(MaterialState.disabled)
                  ? foreground.withOpacity(0.6)
                  : foreground),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}
