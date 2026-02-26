# BukuKu - Aplikasi Pembukuan Mobile

Aplikasi pembukuan lengkap untuk Android & iOS dengan Flutter. Simpan semua data di perangkat (offline), tidak perlu internet!

---

## ✨ Fitur Lengkap

### 🔐 Autentikasi
- Register & Login dengan email + password
- Password terenkripsi (SHA-256)
- Multi-user (beda akun bisa di perangkat yang sama)

### 📋 Penawaran (Quotation)
- Buat, edit, hapus penawaran
- Status: Draft → Terkirim → Diterima / Ditolak / Kadaluarsa
- Konversi penawaran → Invoice dengan 1 klik
- Export ke PDF (bisa print & share)
- Nomor otomatis: `PW-2025-0001`

### 🧾 Invoice
- Buat invoice manual atau dari penawaran
- Status otomatis: Belum Lunas / Sebagian / Lunas / Jatuh Tempo
- Catat pembayaran (bisa multiple payment per invoice)
- Riwayat pelunasan lengkap
- Export PDF & share
- Nomor otomatis: `INV-2025-0001`

### 📊 Laporan
- Rekap **bulanan**: total invoice, terkumpul, belum lunas
- Rekap **tahunan** dengan grafik bar chart
- Breakdown metode pembayaran
- Tabel rekap per bulan

### 👥 Manajemen Pelanggan
- Tambah, edit, hapus data pelanggan
- Nama, email, telepon, alamat

### 💾 Export & Import
- Export semua data ke file JSON (backup)
- Import/restore dari file JSON
- Share backup via WhatsApp, email, dll

---

## 🚀 Cara Menjalankan

### Persyaratan
- Flutter SDK 3.x ke atas
- Android Studio / VS Code
- Android SDK atau Xcode (untuk iOS)

### Langkah Setup

```bash
# 1. Masuk ke folder project
cd bukuku_app

# 2. Install dependencies
flutter pub get

# 3. Jalankan di emulator/device
flutter run

# 4. Build APK untuk Android
flutter build apk --release

# 5. Build untuk iOS
flutter build ios --release
```

### Instalasi APK
Setelah `flutter build apk --release`, file APK ada di:
```
build/app/outputs/flutter-apk/app-release.apk
```
Transfer ke HP dan install (aktifkan "Install dari sumber tidak dikenal").

---

## 📁 Struktur Project

```
lib/
├── main.dart                  # Entry point & navigasi utama
├── models/
│   └── models.dart            # Data models (User, Customer, Quotation, Invoice)
├── services/
│   ├── storage_service.dart   # Penyimpanan SharedPreferences
│   ├── app_provider.dart      # State management (Provider)
│   └── pdf_service.dart       # Generate & share PDF
├── screens/
│   ├── auth_screen.dart       # Login & Register
│   ├── dashboard_screen.dart  # Beranda
│   ├── quotation_screen.dart  # List, detail, form penawaran
│   ├── invoice_screen.dart    # List, detail, form invoice
│   ├── report_screen.dart     # Laporan bulanan & tahunan
│   └── profile_screen.dart    # Profil, pelanggan, export/import
├── widgets/
│   └── common_widgets.dart    # Widget reusable
└── utils/
    └── theme.dart             # Theme, warna, formatter
```

---

## 🗃️ Penyimpanan Data

Semua data disimpan di **memori internal HP** menggunakan `SharedPreferences` dalam format JSON.

- `users` - Data akun pengguna
- `customers` - Data pelanggan
- `quotations` - Data penawaran
- `invoices` - Data invoice + riwayat pembayaran
- `currentUser` - Session login aktif

---

## 📦 Dependencies Utama

| Package | Kegunaan |
|---------|----------|
| `provider` | State management |
| `shared_preferences` | Penyimpanan lokal |
| `pdf` + `printing` | Generate & print PDF |
| `fl_chart` | Grafik laporan |
| `google_fonts` | Tipografi (Plus Jakarta Sans) |
| `share_plus` | Share file |
| `file_picker` | Import file |
| `uuid` | Generate ID unik |
| `crypto` | Hash password |
| `intl` | Format tanggal & mata uang |

---

## 🎨 Design System

- **Warna Utama**: Biru `#1565C0`
- **Font**: Plus Jakarta Sans
- **Style**: Modern minimalis, clean & profesional
- **Tema**: Light mode

---

## 💡 Tips Penggunaan

1. **Buat pelanggan dulu** di tab Profil sebelum membuat invoice/penawaran
2. **Konversi penawaran** ke invoice dari halaman detail penawaran
3. **Catat pembayaran** dari halaman detail invoice (bisa cicil)
4. **Backup rutin** data lewat fitur Export di Profil
5. **Laporan bulanan** bisa dilihat di tab Laporan, pilih bulan & tahun

---

## 🔒 Keamanan

- Password dienkripsi SHA-256 sebelum disimpan
- Data tersimpan lokal di perangkat (tidak dikirim ke server)
- Backup JSON bisa diproteksi dengan password ZIP secara manual

---

*Dibuat dengan ❤️ menggunakan Flutter*
