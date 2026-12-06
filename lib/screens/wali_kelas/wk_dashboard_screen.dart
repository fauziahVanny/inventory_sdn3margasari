import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../providers/barang_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/common/app_drawer.dart';
import '../../widgets/common/stat_card.dart';
import '../../widgets/barang/barang_card.dart';
import '../../utils/pdf_helper.dart';

/// Dashboard utama Wali Kelas
class WkDashboardScreen extends StatefulWidget {
  const WkDashboardScreen({super.key});

  @override
  State<WkDashboardScreen> createState() => _WkDashboardScreenState();
}

class _WkDashboardScreenState extends State<WkDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final auth = context.read<AuthProvider>();
    final user = auth.currentUser;
    if (user != null) {
      if (user.kelasId != null) {
        context.read<BarangProvider>().fetchBarangByKelas(user.kelasId!, includeArchived: true);
        context.read<DashboardProvider>().fetchStatistikKelas(user.kelasId!);
      } else {
        context.read<BarangProvider>().fetchBarang(includeArchived: true);
        context.read<DashboardProvider>().fetchStatistikGlobal();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final barangProv = context.watch<BarangProvider>();
    final dashboardProv = context.watch<DashboardProvider>();
    final user = auth.currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final archiveColor = isDark ? Colors.amber.shade300 : Colors.amber.shade800;

    if (user == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final allBarangKelas = barangProv.activeBarang;
    final archivedBarangKelas = barangProv.archivedBarang;

    final stats = {
      'total_diarsip': archivedBarangKelas.length,
      'total_item': allBarangKelas.length,
      'total_layak': allBarangKelas.fold<int>(0, (acc, b) => acc + b.jumlahLayak),
      'total_rusak_sedang': allBarangKelas.fold<int>(0, (acc, b) => acc + b.jumlahRusakSedang),
      'total_rusak_berat': allBarangKelas.fold<int>(0, (acc, b) => acc + b.jumlahRusakBerat),
      'total_hilang': allBarangKelas.fold<int>(0, (acc, b) => acc + b.jumlahHilang),
    };

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Dashboard'),
            Text(
              user.namaKelas ?? user.role.label,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w400, color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ],
        ),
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
          IconButton(
            icon: Icon(Icons.print, color: primaryColor),
            tooltip: 'Cetak Laporan PDF',
            onPressed: () => PdfHelper.generateAndDownloadWkPdf(context, allBarangKelas, user),
          ),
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
                    colors: [AppColors.primary, AppColors.primaryDark],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Selamat Datang! 👋',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      user.nama,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Wali ${user.namaKelas ?? ''} • SDN 3 Margasari',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 24),

              // Statistik
              Text(
                'Ringkasan Inventaris',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 12),
              if (barangProv.isLoading && barangProv.allBarang.isEmpty)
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
                      value: '${stats['total_diarsip'] ?? 0}',
                      color: archiveColor,
                      onTap: () => context.push('/archive'),
                    ),
                    StatCard(
                      icon: Icons.inventory_2,
                      label: 'Total',
                      value: '${stats['total_item'] ?? 0}',
                      color: primaryColor,
                      onTap: () => context.go('/wk/barang'),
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

              // Barang terbaru
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Barang Terbaru',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.go('/wk/barang'),
                    child: Text('Lihat Semua'),
                  ),
                ],
              ),
              SizedBox(height: 8),
              if (barangProv.isLoading)
                const Center(child: CircularProgressIndicator())
              else if (allBarangKelas.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Theme.of(context).colorScheme.outline),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.inventory_2_outlined, size: 48, color: AppColors.textHint),
                      SizedBox(height: 12),
                      Text(
                        'Belum ada data barang',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                )
              else
                ...allBarangKelas.take(3).map((barang) => Padding(
                  padding: const EdgeInsets.only(bottom: 0),
                  child: BarangCard(
                    barang: barang,
                    showActions: false,
                    onTap: () => context.go('/wk/barang/detail/${barang.id}'),
                  ),
                )),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go('/wk/barang/tambah'),
        icon: Icon(Icons.add),
        label: Text('Tambah Barang'),
      ),
    );
  }
}
