import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/api_service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/barang_provider.dart';
import '../../providers/laporan_provider.dart';
import '../../widgets/common/app_drawer.dart';
import '../../widgets/common/empty_state.dart';
import '../../models/barang_model.dart';
import '../../models/laporan_model.dart';

/// Halaman Pengarsipan — menampilkan data yang diarsipkan (isHidden / unseen).
/// Tab yang ditampilkan bergantung pada role pengguna:
///  • Wali Kelas  : Barang, Laporan
///  • Operator    : Barang, Laporan, Data Master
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
      context.read<BarangProvider>().fetchBarang();
    } else if (kelasId != null) {
      context.read<BarangProvider>().fetchBarangByKelas(kelasId);
    } else {
      context.read<BarangProvider>().fetchBarang();
    }

    context.read<LaporanProvider>().fetchLaporan();
  }

  List<Tab> _buildTabs(UserRole? role) {
    if (role == UserRole.ops) {
      return const [
        Tab(text: 'Barang'),
        Tab(text: 'Laporan'),
        Tab(text: 'Data Master'),
      ];
    }
    return const [
      Tab(text: 'Barang'),
      Tab(text: 'Laporan'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final role = auth.currentRole;
    final tabs = _buildTabs(role);

    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Pengarsipan'),
          bottom: TabBar(
            tabs: tabs,
            indicatorColor: AppColors.primary,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
          ),
        ),
        drawer: const AppDrawer(),
        body: TabBarView(
          children: [
            _ArchivedBarangTab(onRefresh: _loadData),
            _ArchivedLaporanTab(onRefresh: _loadData),
            if (role == UserRole.ops) _ArchivedDataMasterTab(),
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
                                color: AppColors.primary,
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
                      const Icon(Icons.category_outlined, size: 14, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Text(barang.namaKategori ?? '-',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
                    ],
                  ),
                  const SizedBox(width: 16),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.room_outlined, size: 14, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Text(barang.namaRuangan ?? '-',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    '${barang.jumlahSekarang}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppColors.primary,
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

// ─── Tab 2: Laporan yang diarsipkan ────────────────────────────────────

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
                              color: AppColors.textSecondary,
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
                const Icon(Icons.person_outline, size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Text(
                  laporan.namaPengaju ?? '-',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(width: 16),
                const Icon(Icons.calendar_today_outlined, size: 14, color: AppColors.textSecondary),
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

// ─── Tab 3: Data Master yang diarsipkan (hanya OPS) ────────────────────

class _ArchivedMasterItem {
  final String id;
  final String tipe; // Kategori, Ruangan, Kelas, Pengguna
  final String endpoint;
  final String judul;
  final String subjudul;
  final IconData icon;
  final Color color;

  const _ArchivedMasterItem({
    required this.id,
    required this.tipe,
    required this.endpoint,
    required this.judul,
    required this.subjudul,
    required this.icon,
    required this.color,
  });
}

class _ArchivedDataMasterTab extends StatefulWidget {
  @override
  State<_ArchivedDataMasterTab> createState() => _ArchivedDataMasterTabState();
}

class _ArchivedDataMasterTabState extends State<_ArchivedDataMasterTab> {
  List<_ArchivedMasterItem> _items = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadArchivedMaster();
  }

  bool _isArchived(Map<String, dynamic> item) {
    return item['is_hidden'] == true ||
        item['status'] == 'unseen' ||
        item['status_data'] == 'unseen';
  }

  Future<List<dynamic>> _safeGetList(String endpoint) async {
    try {
      final res = await ApiService.get(endpoint);
      if (res['success'] == true && res['data'] is List) {
        return res['data'] as List;
      }
    } catch (_) {}
    return [];
  }

  Future<void> _loadArchivedMaster() async {
    if (mounted) setState(() => _isLoading = true);

    final results = await Future.wait([
      _safeGetList('/kategori'),
      _safeGetList('/ruangan'),
      _safeGetList('/kelas'),
      _safeGetList('/users'),
    ]);

    final loaded = <_ArchivedMasterItem>[];

    for (final raw in results[0]) {
      final item = raw as Map<String, dynamic>;
      if (_isArchived(item)) {
        loaded.add(_ArchivedMasterItem(
          id: item['id'] ?? '',
          tipe: 'Kategori',
          endpoint: '/kategori',
          judul: item['nama_kategori'] ?? '-',
          subjudul: 'Kode: ${item['kode_kategori'] ?? '-'}',
          icon: Icons.category_outlined,
          color: const Color(0xFF1565C0),
        ));
      }
    }

    for (final raw in results[1]) {
      final item = raw as Map<String, dynamic>;
      if (_isArchived(item)) {
        loaded.add(_ArchivedMasterItem(
          id: item['id'] ?? '',
          tipe: 'Ruangan',
          endpoint: '/ruangan',
          judul: item['nama_ruangan'] ?? '-',
          subjudul: 'Kode: ${item['kode_ruangan'] ?? '-'}',
          icon: Icons.meeting_room_outlined,
          color: const Color(0xFF00897B),
        ));
      }
    }

    for (final raw in results[2]) {
      final item = raw as Map<String, dynamic>;
      if (_isArchived(item)) {
        loaded.add(_ArchivedMasterItem(
          id: item['id'] ?? '',
          tipe: 'Kelas',
          endpoint: '/kelas',
          judul: item['nama_kelas'] ?? '-',
          subjudul: 'Wali Kelas: ${item['wali_kelas_nama'] ?? '-'}',
          icon: Icons.class_outlined,
          color: const Color(0xFFE65100),
        ));
      }
    }

    for (final raw in results[3]) {
      final item = raw as Map<String, dynamic>;
      if (_isArchived(item)) {
        loaded.add(_ArchivedMasterItem(
          id: item['id'] ?? '',
          tipe: 'Pengguna',
          endpoint: '/users',
          judul: item['nama'] ?? '-',
          subjudul: '@${item['username'] ?? '-'} • ${item['role'] ?? '-'}',
          icon: Icons.person_outline,
          color: const Color(0xFF6A1B9A),
        ));
      }
    }

    if (mounted) {
      setState(() {
        _items = loaded;
        _isLoading = false;
      });
    }
  }

  Future<void> _restoreMasterItem(_ArchivedMasterItem item) async {
    final confirm = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text('Pulihkan ${item.tipe}'),
            content: Text(
              'Apakah Anda yakin ingin memulihkan "${item.judul}"? Data akan dikembalikan ke daftar aktif.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Batal'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
                child: const Text('Pulihkan'),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirm || !mounted) return;

    try {
      await ApiService.put('${item.endpoint}/${item.id}', {
        'is_hidden': false,
        'status': 'seen',
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('"${item.judul}" berhasil dipulihkan'),
            backgroundColor: AppColors.success,
          ),
        );
        await _loadArchivedMaster();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memulihkan "${item.judul}": $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_items.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadArchivedMaster,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 80),
            EmptyState(
              icon: Icons.storage_outlined,
              title: 'Tidak Ada Data Master Diarsipkan',
              subtitle: 'Data master (Kategori, Ruangan, Kelas, Pengguna) yang Anda arsipkan akan muncul di sini.',
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadArchivedMaster,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 8, bottom: 24),
        itemCount: _items.length,
        itemBuilder: (_, i) {
          final item = _items[i];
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
                          color: item.color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(item.icon, color: item.color, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.judul,
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.subjudul,
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.amber.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          item.tipe,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.amber.shade800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton.icon(
                      onPressed: () => _restoreMasterItem(item),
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
        },
      ),
    );
  }
}
