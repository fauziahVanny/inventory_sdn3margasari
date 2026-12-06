import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/services/api_service.dart';
import '../../models/kelas_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/barang_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/common/app_drawer.dart';
import '../../widgets/common/stat_card.dart';

/// Dashboard OPS — ringkasan seluruh inventaris sekolah
class OpsDashboardScreen extends StatefulWidget {
  const OpsDashboardScreen({super.key});

  @override
  State<OpsDashboardScreen> createState() => _OpsDashboardScreenState();
}

class _OpsDashboardScreenState extends State<OpsDashboardScreen> {
  List<KelasModel> _kelasList = [];
  bool _isLoadingKelas = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final dashProv = context.read<DashboardProvider>();
    dashProv.fetchStatistikGlobal();
    dashProv.fetchLaporanStatistik();
    context.read<BarangProvider>().fetchBarang(includeArchived: true);
    
    // Fetch Kelas
    setState(() => _isLoadingKelas = true);
    try {
      final response = await ApiService.get('/kelas');
      if (response['success'] == true) {
        final List data = response['data'];
        setState(() {
          _kelasList = data.map((j) => KelasModel.fromJson(j)).toList();
        });
      }
    } catch (e) {
      // ignore
    }
    setState(() => _isLoadingKelas = false);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final barangProv = context.watch<BarangProvider>();
    final dashboardProv = context.watch<DashboardProvider>();
    final user = auth.currentUser;

    if (user == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final activeBarang = barangProv.activeBarang;
    final archivedBarang = barangProv.archivedBarang;
    final useActiveBarangStats = barangProv.errorMessage == null && !barangProv.isLoading;

    final stats = useActiveBarangStats || barangProv.allBarang.isNotEmpty
        ? {
            'total_diarsip': archivedBarang.length,
            'total_item': activeBarang.length,
            'total_layak': activeBarang.fold<int>(0, (acc, b) => acc + b.jumlahLayak),
            'total_rusak_sedang': activeBarang.fold<int>(0, (acc, b) => acc + b.jumlahRusakSedang),
            'total_rusak_berat': activeBarang.fold<int>(0, (acc, b) => acc + b.jumlahRusakBerat),
            'total_hilang': activeBarang.fold<int>(0, (acc, b) => acc + b.jumlahHilang),
          }
        : (dashboardProv.statistikGlobal?['ringkasan'] ??
            {
              'total_diarsip': 0,
              'total_item': 0,
              'total_layak': 0,
              'total_rusak_sedang': 0,
              'total_rusak_berat': 0,
              'total_hilang': 0,
            });
    final laporanStats = dashboardProv.laporanStatistik?['statistik'] ?? {
      'draft': 0, 'diajukan': 0, 'disetujui': 0, 'revisi': 0
    };

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final archiveColor = isDark ? Colors.amber.shade300 : Colors.amber.shade800;

    return Scaffold(
      appBar: AppBar(
        title: Text('Dashboard OPS'),
        actions: [
          Consumer<ThemeProvider>(
            builder: (context, themeProvider, _) => IconButton(
              tooltip: themeProvider.isDark ? 'Mode Terang' : 'Mode Gelap',
              icon: Icon(
                themeProvider.isDark ? Icons.wb_sunny_rounded : Icons.nightlight_round,
                color: themeProvider.isDark ? Colors.amber : Colors.indigo,
              ),
              onPressed: themeProvider.toggleTheme,
            ),
          ),
          SizedBox(width: 4),
        ],
      ),
      drawer: const AppDrawer(),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Greeting
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.secondary, Color(0xFF00695C)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.secondary.withValues(alpha: 0.3),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Halo, ${user.nama} 👋',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Operator Sekolah • SDN 3 Margasari',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.white.withValues(alpha: 0.75),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(Icons.admin_panel_settings, color: Colors.white, size: 28),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(height: 24),

              // Menu Cepat
              Text(
                'Menu Cepat',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _quickMenuCard(
                      context,
                      title: 'Data Master',
                      icon: Icons.storage_rounded,
                      color: isDark ? const Color(0xFFB39DDB) : const Color(0xFF5C35C9),
                      route: '/ops/master',
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _quickMenuCard(
                      context,
                      title: 'Buat Laporan',
                      icon: Icons.add_chart_rounded,
                      color: primaryColor,
                      route: '/ops/laporan', // Can adjust route later if there's a specific route for creating
                    ),
                  ),
                ],
              ),
              SizedBox(height: 24),

              // Statistik Inventaris
              Text(
                'Ringkasan Inventaris Sekolah',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 12),
              if (barangProv.isLoading && barangProv.allBarang.isEmpty && dashboardProv.isLoading)
                const Center(child: CircularProgressIndicator())
              else
                GridView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 180,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    mainAxisExtent: 120,
                  ),
                  children: [
                    StatCard(
                      icon: Icons.archive_outlined,
                      label: 'Diarsip',
                      value: '${stats['total_diarsip'] ?? archivedBarang.length}',
                      color: archiveColor,
                      onTap: () => context.push('/archive'),
                    ),
                    StatCard(
                      icon: Icons.inventory_2,
                      label: 'Total',
                      value: '${stats['total_item'] ?? 0}',
                      color: primaryColor,
                      onTap: () => context.go('/ops/rekap'),
                    ),
                    StatCard(
                      icon: Icons.check_circle,
                      label: 'Layak',
                      value: '${stats['total_layak'] ?? 0}',
                      color: AppColors.kondisiLayak,
                    ),
                    StatCard(
                      icon: Icons.warning_amber,
                      label: 'Rusak Sedang',
                      value: '${stats['total_rusak_sedang'] ?? 0}',
                      color: AppColors.kondisiRusakSedang,
                    ),
                    StatCard(
                      icon: Icons.error_outline,
                      label: 'Rusak Berat',
                      value: '${stats['total_rusak_berat'] ?? 0}',
                      color: AppColors.kondisiRusakBerat,
                    ),
                    StatCard(
                      icon: Icons.help_outline,
                      label: 'Hilang',
                      value: '${stats['total_hilang'] ?? 0}',
                      color: AppColors.kondisiHilang,
                    ),
                  ],
                ),
              SizedBox(height: 24),

              // Statistik Laporan
              Text(
                'Status Laporan',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 12),
              if (dashboardProv.isLoading)
                const Center(child: CircularProgressIndicator())
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _laporanStat(context, '${laporanStats['draft'] ?? 0}', 'Draft', AppColors.statusDraft),
                      _laporanStat(context, '${laporanStats['diajukan'] ?? 0}', 'Diajukan', AppColors.statusDiajukan),
                      _laporanStat(context, '${laporanStats['disetujui'] ?? 0}', 'Disetujui', AppColors.statusDisetujui),
                      _laporanStat(context, '${laporanStats['revisi'] ?? 0}', 'Revisi', AppColors.statusRevisi),
                    ],
                  ),
                ),
              SizedBox(height: 24),

              // Data Per Kelas
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Data Per Kelas',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  TextButton(
                    onPressed: () => context.go('/ops/rekap'),
                    child: Text('Lihat Semua'),
                  ),
                ],
              ),
              SizedBox(height: 8),
              if (_isLoadingKelas)
                const Center(child: CircularProgressIndicator())
              else if (_kelasList.isEmpty)
                const Center(child: Text('Belum ada kelas'))
              else
                ..._kelasList.map((kelas) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3)),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      leading: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: primaryColor.withValues(alpha: isDark ? 0.2 : 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Text(
                            kelas.namaKelas.replaceAll('Kelas ', ''),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: primaryColor,
                            ),
                          ),
                        ),
                      ),
                      title: Text(
                        kelas.namaKelas,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      subtitle: Text(
                        'Detail Kelas',
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      trailing: Icon(
                        Icons.chevron_right,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      onTap: () => context.go('/ops/kelas/${kelas.id}'),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _laporanStat(BuildContext context, String value, String label, Color color) {
    return Column(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ),
        SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
  Widget _quickMenuCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Color color,
    required String route,
  }) {
    return GestureDetector(
      onTap: () => context.go(route),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3)),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.12),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            SizedBox(height: 10),
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
