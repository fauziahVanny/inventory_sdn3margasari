import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/laporan_provider.dart';
import '../../models/laporan_model.dart';
import '../../core/services/api_service.dart';
import '../../models/kelas_model.dart';
import '../../widgets/common/app_drawer.dart';
import '../../widgets/laporan/laporan_card.dart';
import 'package:uuid/uuid.dart';

/// Manajemen laporan (OPS)
class OpsLaporanScreen extends StatefulWidget {
  const OpsLaporanScreen({super.key});

  @override
  State<OpsLaporanScreen> createState() => _OpsLaporanScreenState();
}

class _OpsLaporanScreenState extends State<OpsLaporanScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<KelasModel> _kelasList = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LaporanProvider>().fetchLaporan();
    });
    _loadKelas();
  }

  Future<void> _loadKelas() async {
    try {
      final res = await ApiService.get('/kelas');
      if (mounted) {
        setState(() {
          _kelasList = (res['data'] as List).map((e) => KelasModel.fromJson(e)).toList();
        });
      }
    } catch (e) {
      // ignore
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final laporanProv = context.watch<LaporanProvider>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = theme.colorScheme.primary;
    final archiveColor = isDark ? Colors.amber.shade300 : Colors.amber.shade800;

    return Scaffold(
      appBar: AppBar(
        leadingWidth: 88,
        leading: const AppBarBackAndMenu(fallbackRoute: '/ops/dashboard'),
        title: Text('Laporan'),
        actions: [
          IconButton(
            icon: Icon(Icons.archive_outlined, color: archiveColor),
            tooltip: 'Pengarsipan',
            onPressed: () => context.push('/archive'),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: primaryColor,
          unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
          indicatorColor: primaryColor,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: [
            Tab(text: 'Semua (${laporanProv.activeLaporan.length})'),
            Tab(text: 'Diajukan (${laporanProv.getLaporanByStatus(StatusLaporan.diajukan).length})'),
            Tab(text: 'Disetujui (${laporanProv.getLaporanByStatus(StatusLaporan.disetujui).length})'),
            Tab(text: 'Revisi (${laporanProv.getLaporanByStatus(StatusLaporan.revisi).length})'),
          ],
        ),
      ),
      drawer: const AppDrawer(),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildLaporanList(laporanProv.activeLaporan),
          _buildLaporanList(laporanProv.getLaporanByStatus(StatusLaporan.diajukan)),
          _buildLaporanList(laporanProv.getLaporanByStatus(StatusLaporan.disetujui)),
          _buildLaporanList(laporanProv.getLaporanByStatus(StatusLaporan.revisi)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateLaporanDialog(context),
        icon: Icon(Icons.add),
        label: Text('Buat Laporan'),
      ),
    );
  }

  Widget _buildLaporanList(List<LaporanModel> list) {
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.description_outlined, size: 64, color: AppColors.textHint),
            SizedBox(height: 16),
            Text('Belum ada laporan', style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(top: 12, bottom: 100),
      itemCount: list.length,
      itemBuilder: (_, i) => LaporanCard(
        laporan: list[i],
        onTap: () => context.go('/ops/laporan/detail/${list[i].id}'),
      ),
    );
  }

  void _showCreateLaporanDialog(BuildContext context) {
    JenisLaporan selectedJenis = JenisLaporan.gabunganSekolah;
    String? selectedKelasId;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Text('Buat Laporan Baru'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Jenis Laporan', style: Theme.of(context).textTheme.titleSmall),
                  SizedBox(height: 8),
                  DropdownButtonFormField<JenisLaporan>(
                    initialValue: selectedJenis,
                    items: JenisLaporan.values.map((j) {
                      return DropdownMenuItem(value: j, child: Text(j.label));
                    }).toList(),
                    onChanged: (v) {
                      setDialogState(() {
                        selectedJenis = v!;
                        if (v == JenisLaporan.gabunganSekolah) selectedKelasId = null;
                      });
                    },
                  ),
                  if (selectedJenis == JenisLaporan.perKelas) ...[
                    SizedBox(height: 16),
                    Text('Pilih Kelas', style: Theme.of(context).textTheme.titleSmall),
                    SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: selectedKelasId,
                      decoration: const InputDecoration(hintText: 'Pilih kelas'),
                      items: _kelasList.map((k) {
                        return DropdownMenuItem(value: k.id, child: Text(k.namaKelas));
                      }).toList(),
                      onChanged: (v) => setDialogState(() => selectedKelasId = v),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (selectedJenis == JenisLaporan.perKelas && selectedKelasId == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Silakan pilih kelas terlebih dahulu untuk laporan per kelas.'),
                          backgroundColor: AppColors.warning,
                        ),
                      );
                      return;
                    }
                    
                    final laporanProv = context.read<LaporanProvider>();
                    final success = await laporanProv.addLaporan(LaporanModel(
                      id: const Uuid().v4(),
                      jenis: selectedJenis,
                      status: StatusLaporan.draft,
                      diajukanOleh: context.read<AuthProvider>().currentUser!.id,
                      tanggalPengajuan: DateTime.now(),
                      kelasId: selectedKelasId,
                    ));
                    if (context.mounted) {
                      Navigator.pop(ctx);
                      final err = laporanProv.errorMessage;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(success
                              ? 'Laporan berhasil dibuat'
                              : (err != null && err.isNotEmpty
                                  ? err
                                  : 'Gagal membuat laporan. Periksa koneksi ke server.')),
                          backgroundColor: success ? AppColors.success : AppColors.error,
                        ),
                      );
                    }
                  },
                  child: Text('Buat'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
