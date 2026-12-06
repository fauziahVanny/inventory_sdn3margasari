import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/barang_provider.dart';
import '../../providers/laporan_provider.dart';
import '../../widgets/common/app_drawer.dart';
import '../../widgets/common/empty_state.dart';
import '../../models/barang_model.dart';
import '../../models/laporan_model.dart';

/// Halaman Pengarsipan — menampilkan data yang diarsipkan (isHidden / unseen).
///  • Wali Kelas        : Hanya arsip Data Barang
///  • Operator Sekolah  : Tab Barang dan tab Laporan
class ArchiveScreen extends StatefulWidget {
  const ArchiveScreen({super.key});

  @override
  State<ArchiveScreen> createState() => _ArchiveScreenState();
}

class _ArchiveScreenState extends State<ArchiveScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final auth = context.read<AuthProvider>();
    final role = auth.currentRole;
    final kelasId = auth.currentUser?.kelasId;

    if (role == UserRole.ops || role == UserRole.kepalaSekolah) {
      await context.read<BarangProvider>().fetchBarang(includeArchived: true);
    } else if (kelasId != null) {
      await context.read<BarangProvider>().fetchBarangByKelas(kelasId, includeArchived: true);
    } else {
      await context.read<BarangProvider>().fetchBarang(includeArchived: true);
    }

    if (mounted && role == UserRole.ops) {
      await context.read<LaporanProvider>().fetchLaporan(includeArchived: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final role = auth.currentRole;
    final isOps = role == UserRole.ops;
    final homeRoute = isOps
        ? '/ops/dashboard'
        : (role == UserRole.kepalaSekolah ? '/ks/dashboard' : '/wk/dashboard');

    if (!isOps) {
      // Wali Kelas: hanya arsip data barang
      return Scaffold(
        appBar: AppBar(
          leadingWidth: 88,
          leading: AppBarBackAndMenu(fallbackRoute: homeRoute),
          title: const Text('Pengarsipan Barang'),
        ),
        drawer: const AppDrawer(),
        body: _ArchivedBarangTab(onRefresh: _loadData),
      );
    }

    // Operator Sekolah: arsip data barang & arsip laporan
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          leadingWidth: 88,
          leading: AppBarBackAndMenu(fallbackRoute: homeRoute),
          title: const Text('Pengarsipan'),
          bottom: TabBar(
            tabs: const [
              Tab(text: 'Barang'),
              Tab(text: 'Laporan'),
            ],
            indicatorColor: primaryColor,
            labelColor: primaryColor,
            unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        drawer: const AppDrawer(),
        body: TabBarView(
          children: [
            _ArchivedBarangTab(onRefresh: _loadData),
            _ArchivedLaporanTab(onRefresh: _loadData),
          ],
        ),
      ),
    );
  }
}

// ─── Tab 1: Barang yang diarsipkan ─────────────────────────────────────

class _ArchivedBarangTab extends StatelessWidget {
  final Future<void> Function() onRefresh;
  const _ArchivedBarangTab({required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final barangProv = context.watch<BarangProvider>();
    final archivedList = barangProv.archivedBarang;

    if (barangProv.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (barangProv.errorMessage != null && archivedList.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 80),
            EmptyState(
              icon: Icons.error_outline,
              title: 'Gagal Memuat Arsip Barang',
              subtitle: barangProv.errorMessage!,
              buttonLabel: 'Coba Lagi',
              onButtonPressed: () => onRefresh(),
            ),
          ],
        ),
      );
    }

    if (archivedList.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 80),
            EmptyState(
              icon: Icons.archive_outlined,
              title: 'Tidak Ada Barang Diarsipkan',
              subtitle: 'Barang yang Anda arsipkan akan muncul di sini.',
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 8, bottom: 24),
        itemCount: archivedList.length,
        itemBuilder: (_, i) {
          final barang = archivedList[i];
          return _ArchivedBarangCard(barang: barang);
        },
      ),
    );
  }
}

class _ArchivedBarangCard extends StatelessWidget {
  final BarangModel barang;
  const _ArchivedBarangCard({required this.barang});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.35),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.archive_rounded, color: Colors.amber, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        barang.namaBarang,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          barang.kodeBarang,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.primary,
                                fontSize: 11,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.category_outlined, size: 14, color: Theme.of(context).colorScheme.onSurfaceVariant),
                      const SizedBox(width: 4),
                      Text(barang.namaKategori ?? '-',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
                    ],
                  ),
                  const SizedBox(width: 16),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.room_outlined, size: 14, color: Theme.of(context).colorScheme.onSurfaceVariant),
                      const SizedBox(width: 4),
                      Text(barang.namaRuangan ?? '-',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    '${barang.jumlahSekarang}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: () => _showRestoreDialog(context, barang),
                icon: const Icon(Icons.restore, size: 18),
                label: const Text('Pulihkan'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
                  foregroundColor: Colors.white,
                  textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showRestoreDialog(BuildContext context, BarangModel barang) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pulihkan Barang'),
        content: Text(
          'Apakah Anda yakin ingin memulihkan "${barang.namaBarang}"? Barang akan dikembalikan ke daftar aktif.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final prov = context.read<BarangProvider>();
              final success = await prov.restoreBarang(barang.id);
              if (context.mounted) {
                final err = prov.errorMessage;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(success
                        ? '"${barang.namaBarang}" berhasil dipulihkan'
                        : (err != null && err.isNotEmpty
                            ? err
                            : 'Gagal memulihkan "${barang.namaBarang}"')),
                    backgroundColor: success ? AppColors.success : AppColors.error,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
            child: const Text('Pulihkan'),
          ),
        ],
      ),
    );
  }
}

// ─── Tab 2: Laporan yang diarsipkan (hanya OPS) ────────────────────────

class _ArchivedLaporanTab extends StatelessWidget {
  final Future<void> Function() onRefresh;
  const _ArchivedLaporanTab({required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final laporanProv = context.watch<LaporanProvider>();
    final archivedList = laporanProv.archivedLaporan;

    if (laporanProv.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (laporanProv.errorMessage != null && archivedList.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 80),
            EmptyState(
              icon: Icons.error_outline,
              title: 'Gagal Memuat Arsip Laporan',
              subtitle: laporanProv.errorMessage!,
              buttonLabel: 'Coba Lagi',
              onButtonPressed: () => onRefresh(),
            ),
          ],
        ),
      );
    }

    if (archivedList.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 80),
            EmptyState(
              icon: Icons.archive_outlined,
              title: 'Tidak Ada Laporan Diarsipkan',
              subtitle: 'Laporan yang Anda arsipkan akan muncul di sini.',
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 8, bottom: 24),
        itemCount: archivedList.length,
        itemBuilder: (_, i) {
          final laporan = archivedList[i];
          return _ArchivedLaporanCard(laporan: laporan);
        },
      ),
    );
  }
}

class _ArchivedLaporanCard extends StatelessWidget {
  final LaporanModel laporan;
  const _ArchivedLaporanCard({required this.laporan});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.35),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.description_rounded, color: Colors.amber, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Laporan ${laporan.jenis.label}',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        laporan.namaKelas ?? 'Gabungan Sekolah',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                _statusChip(context, laporan.status),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.person_outline, size: 14, color: Theme.of(context).colorScheme.onSurfaceVariant),
                const SizedBox(width: 4),
                Text(
                  laporan.namaPengaju ?? '-',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(width: 16),
                Icon(Icons.calendar_today_outlined, size: 14, color: Theme.of(context).colorScheme.onSurfaceVariant),
                const SizedBox(width: 4),
                Text(
                  '${laporan.tanggalPengajuan.day}/${laporan.tanggalPengajuan.month}/${laporan.tanggalPengajuan.year}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: () => _showRestoreDialog(context, laporan),
                icon: const Icon(Icons.restore, size: 18),
                label: const Text('Pulihkan'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
                  foregroundColor: Colors.white,
                  textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusChip(BuildContext context, StatusLaporan status) {
    Color color;
    switch (status) {
      case StatusLaporan.draft:
        color = AppColors.statusDraft;
        break;
      case StatusLaporan.diajukan:
        color = AppColors.statusDiajukan;
        break;
      case StatusLaporan.disetujui:
        color = AppColors.statusDisetujui;
        break;
      case StatusLaporan.revisi:
        color = AppColors.statusRevisi;
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }

  void _showRestoreDialog(BuildContext context, LaporanModel laporan) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pulihkan Laporan'),
        content: Text(
          'Apakah Anda yakin ingin memulihkan laporan "${laporan.jenis.label}"? Laporan akan dikembalikan ke daftar aktif.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final prov = context.read<LaporanProvider>();
              final success = await prov.restoreLaporan(laporan.id);
              if (context.mounted) {
                final err = prov.errorMessage;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(success
                        ? 'Laporan berhasil dipulihkan'
                        : (err != null && err.isNotEmpty
                            ? err
                            : 'Gagal memulihkan laporan')),
                    backgroundColor: success ? AppColors.success : AppColors.error,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
            child: const Text('Pulihkan'),
          ),
        ],
      ),
    );
  }
}
