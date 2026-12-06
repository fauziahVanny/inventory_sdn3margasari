import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/barang_provider.dart';

/// Detail satu barang inventaris
class WkDetailBarangScreen extends StatelessWidget {
  final String barangId;

  const WkDetailBarangScreen({super.key, required this.barangId});

  @override
  Widget build(BuildContext context) {
    final barangProv = context.watch<BarangProvider>();
    final barang = barangProv.allBarang.where((b) => b.id == barangId).firstOrNull;

    if (barang == null) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: Icon(Icons.arrow_back),
            onPressed: () => context.go('/wk/barang'),
          ),
          title: Text('Detail Barang'),
        ),
        body: const Center(child: Text('Barang tidak ditemukan')),
      );
    }

    final dateFormat = DateFormat('dd MMMM yyyy', 'id');

    return Scaffold(
      appBar: AppBar(
        title: Text('Detail Barang'),
        leading: IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: () => context.go('/wk/barang'),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.edit_outlined),
            onPressed: () => context.go('/wk/barang/edit/${barang.id}'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.primary, AppColors.primaryDark],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          barang.namaBarang,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      barang.kodeBarang,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.white.withValues(alpha: 0.95),
                      ),
                    ),
                  ),
                  SizedBox(height: 16),
                  Row(
                    children: [
                      _statBubble('Jumlah Awal', '${barang.jumlahAwal}'),
                      SizedBox(width: 12),
                      _statBubble('Jumlah Sekarang', '${barang.jumlahSekarang}'),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 20),

            // Rincian Kondisi
            _buildSection(context, 'Rincian Kondisi', [
              _infoRow(context, 'Layak', '${barang.jumlahLayak} unit', Icons.check_circle_outline, color: AppColors.success),
              _infoRow(context, 'Rusak Sedang', '${barang.jumlahRusakSedang} unit', Icons.build_outlined, color: AppColors.warning),
              _infoRow(context, 'Rusak Berat', '${barang.jumlahRusakBerat} unit', Icons.error_outline, color: AppColors.error),
              _infoRow(
                context,
                'Hilang',
                '${barang.jumlahHilang} unit',
                Icons.help_outline,
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.grey.shade400
                    : Colors.grey.shade700,
              ),
            ]),
            SizedBox(height: 20),

            // Detail khusus Buku jika ada
            if (barang.judulBuku != null || barang.pengarang != null || barang.penerbit != null || barang.isbn != null) ...[
              _buildSection(context, 'Detail Informasi Buku', [
                if (barang.judulBuku != null && barang.judulBuku!.isNotEmpty)
                  _infoRow(context, 'Judul Buku', barang.judulBuku!, Icons.menu_book),
                if (barang.pengarang != null && barang.pengarang!.isNotEmpty)
                  _infoRow(context, 'Pengarang', barang.pengarang!, Icons.person_outline),
                if (barang.penerbit != null && barang.penerbit!.isNotEmpty)
                  _infoRow(context, 'Penerbit', barang.penerbit!, Icons.business_outlined),
                if (barang.kotaTerbit != null && barang.kotaTerbit!.isNotEmpty)
                  _infoRow(context, 'Kota Terbit', barang.kotaTerbit!, Icons.location_city_outlined),
                if (barang.cetakanEdisi != null && barang.cetakanEdisi!.isNotEmpty)
                  _infoRow(context, 'Cetakan / Edisi', barang.cetakanEdisi!, Icons.layers_outlined),
                if (barang.tahunTerbit != null)
                  _infoRow(context, 'Tahun Terbit', '${barang.tahunTerbit}', Icons.date_range_outlined),
                if (barang.jumlahHalaman != null)
                  _infoRow(context, 'Jumlah Halaman', '${barang.jumlahHalaman} hlm', Icons.auto_stories_outlined),
                if (barang.ilustrasi != null)
                  _infoRow(context, 'Ilustrasi', barang.ilustrasi! ? 'Ya (Ada Gambar)' : 'Tidak', Icons.image_outlined),
                if (barang.ukuranBuku != null && barang.ukuranBuku!.isNotEmpty)
                  _infoRow(context, 'Ukuran Buku', barang.ukuranBuku!, Icons.straighten_outlined),
                if (barang.isbn != null && barang.isbn!.isNotEmpty)
                  _infoRow(context, 'ISBN', barang.isbn!, Icons.qr_code_2_outlined),
              ]),
              SizedBox(height: 20),
            ],

            // Detail info
            _buildSection(context, 'Informasi Barang', [
              if (barang.merek != null && barang.merek!.isNotEmpty)
                _infoRow(context, 'Merek', barang.merek!, Icons.branding_watermark_outlined),
              _infoRow(context, 'Kategori', barang.namaKategori ?? '-', Icons.category_outlined),
              _infoRow(context, 'Ruangan', barang.namaRuangan ?? '-', Icons.room_outlined),
              _infoRow(context, 'Sumber Dana', barang.sumberDana.label, Icons.account_balance_wallet_outlined),
              _infoRow(context, 'Tanggal Perolehan', dateFormat.format(barang.tanggalPerolehan), Icons.calendar_today_outlined),
              if (barang.keteranganTambahan != null && barang.keteranganTambahan!.isNotEmpty) ...[
                Divider(height: 24),
                _infoRow(context, 'Keterangan Tambahan', barang.keteranganTambahan!, Icons.info_outline),
              ],
            ]),
            SizedBox(height: 16),
            _buildSection(context, 'Informasi Pencatatan', [
              _infoRow(context, 'Dicatat Oleh', barang.namaPencatat ?? '-', Icons.person_outline),
              _infoRow(context, 'Terakhir Diperbarui', dateFormat.format(barang.updatedAt), Icons.update),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _statBubble(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(BuildContext context, String title, List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _infoRow(BuildContext context, String label, String value, IconData icon, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color ?? Theme.of(context).colorScheme.onSurfaceVariant),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
                ),
                Text(
                  value,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
