import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/api_service.dart';
import '../../providers/barang_provider.dart';
import '../../widgets/common/app_drawer.dart';
import '../../widgets/barang/barang_card.dart';

/// Rekap data inventaris seluruh sekolah (OPS)
class OpsRekapScreen extends StatefulWidget {
  const OpsRekapScreen({super.key});

  @override
  State<OpsRekapScreen> createState() => _OpsRekapScreenState();
}

class _OpsRekapScreenState extends State<OpsRekapScreen> {
  String? _selectedKelasId;
  List<dynamic> _kelasList = [];
  List<dynamic> _kategoriList = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    context.read<BarangProvider>().fetchBarang();
    // Also load kelas and kategori lists
    try {
      final respKelas = await ApiService.get('/kelas');
      if (respKelas['success'] == true && mounted) {
        setState(() => _kelasList = respKelas['data'] as List);
      }
      final respKategori = await ApiService.get('/kategori');
      if (respKategori['success'] == true && mounted) {
        setState(() => _kategoriList = respKategori['data'] as List);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final barangProv = context.watch<BarangProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final archiveColor = isDark ? Colors.amber.shade300 : Colors.amber.shade800;
    final barangList = _selectedKelasId != null
        ? barangProv.getBarangByKelasFilter(_selectedKelasId)
        : barangProv.filteredBarang;

    return Scaffold(
      appBar: AppBar(
        leadingWidth: 88,
        leading: const AppBarBackAndMenu(fallbackRoute: '/ops/dashboard'),
        title: Text('Rekap Data'),
        actions: [
          IconButton(
            icon: Icon(Icons.archive_outlined, color: archiveColor),
            tooltip: 'Pengarsipan',
            onPressed: () => context.push('/archive'),
          ),
          IconButton(
            icon: Icon(
              barangProv.filterKondisi != null || barangProv.filterKategoriId != null
                  ? Icons.filter_alt
                  : Icons.filter_alt_outlined,
              color: barangProv.filterKondisi != null || barangProv.filterKategoriId != null
                  ? Theme.of(context).colorScheme.primary
                  : null,
            ),
            onPressed: () => _showFilterSheet(context, barangProv),
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: Column(
        children: [
          // Search
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TextField(
              onChanged: (v) => barangProv.setSearch(v),
              decoration: const InputDecoration(
                hintText: 'Cari barang...',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          // Kelas filter chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                _kelasChip(null, 'Semua'),
                ..._kelasList.map((k) => _kelasChip(k['id'], k['nama_kelas'] ?? 'Kelas')),
              ],
            ),
          ),
          // Count
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text(
                  '${barangList.length} barang ditemukan',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          // List
          Expanded(
            child: barangList.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off, size: 64, color: AppColors.textHint),
                        SizedBox(height: 16),
                        Text('Tidak ada data', style: Theme.of(context).textTheme.titleMedium),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(top: 8, bottom: 24),
                    itemCount: barangList.length,
                    itemBuilder: (_, i) {
                      final barang = barangList[i];
                      return BarangCard(
                        barang: barang,
                        showActions: true,
                        onTap: () {},
                        onEdit: () => context.go('/ops/rekap/edit/${barang.id}'),
                        onDelete: () => _showDeleteDialog(context, barangProv, barang.id, barang.namaBarang),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.go('/ops/rekap/tambah'),
        tooltip: 'Tambah Barang',
        child: Icon(Icons.add),
      ),
    );
  }

  Widget _kelasChip(String? kelasId, String label) {
    final isSelected = _selectedKelasId == kelasId;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(
          label,
          style: TextStyle(
            color: isSelected
                ? (isDark ? Colors.white : AppColors.primary)
                : Theme.of(context).colorScheme.onSurface,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
        selected: isSelected,
        backgroundColor: isDark ? const Color(0xFF262638) : null,
        selectedColor: isDark ? AppColors.primary : AppColors.primarySurface,
        checkmarkColor: isDark ? Colors.white : AppColors.primary,
        side: BorderSide(
          color: isSelected
              ? (isDark ? AppColors.primaryLight : AppColors.primary)
              : Theme.of(context).colorScheme.outline.withValues(alpha: 0.35),
        ),
        onSelected: (_) {
          setState(() => _selectedKelasId = kelasId);
        },
      ),
    );
  }

  void _showFilterSheet(BuildContext context, BarangProvider prov) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Filter', style: Theme.of(context).textTheme.titleLarge),
                  TextButton(
                    onPressed: () {
                      prov.resetFilters();
                      Navigator.pop(ctx);
                    },
                    child: Text('Reset'),
                  ),
                ],
              ),
              SizedBox(height: 16),
              Text('Kondisi', style: Theme.of(context).textTheme.titleSmall),
              SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: KondisiBarang.values.map((k) {
                  final selected = prov.filterKondisi == k;
                  final isDark = Theme.of(ctx).brightness == Brightness.dark;
                  return FilterChip(
                    label: Text(
                      k.label,
                      style: TextStyle(
                        color: selected
                            ? (isDark ? Colors.white : AppColors.primary)
                            : Theme.of(ctx).colorScheme.onSurface,
                      ),
                    ),
                    selected: selected,
                    selectedColor: isDark ? AppColors.primary : AppColors.primarySurface,
                    checkmarkColor: isDark ? Colors.white : AppColors.primary,
                    onSelected: (isSelected) {
                      prov.setFilterKondisi(isSelected ? k : null);
                      Navigator.pop(ctx);
                    },
                  );
                }).toList(),
              ),
              SizedBox(height: 16),
              Text('Kategori', style: Theme.of(context).textTheme.titleSmall),
              SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _kategoriList.map((k) {
                  final selected = prov.filterKategoriId == k['id'];
                  final isDark = Theme.of(ctx).brightness == Brightness.dark;
                  return FilterChip(
                    label: Text(
                      k['nama_kategori'] ?? 'Kategori',
                      style: TextStyle(
                        color: selected
                            ? (isDark ? Colors.white : AppColors.primary)
                            : Theme.of(ctx).colorScheme.onSurface,
                      ),
                    ),
                    selected: selected,
                    selectedColor: isDark ? AppColors.primary : AppColors.primarySurface,
                    checkmarkColor: isDark ? Colors.white : AppColors.primary,
                    onSelected: (isSelected) {
                      prov.setFilterKategori(isSelected ? k['id'] : null);
                      Navigator.pop(ctx);
                    },
                  );
                }).toList(),
              ),
              SizedBox(height: MediaQuery.of(ctx).padding.bottom + 16),
            ],
          ),
        );
      },
    );
  }

  void _showDeleteDialog(BuildContext context, BarangProvider prov, String id, String nama) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Arsipkan Barang'),
        content: Text('Apakah Anda yakin ingin mengarsipkan "$nama"? Barang akan disembunyikan dari daftar aktif.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final success = await prov.archiveBarang(id);
              if (context.mounted) {
                final err = prov.errorMessage;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(success
                        ? '"$nama" berhasil diarsipkan'
                        : (err != null && err.isNotEmpty
                            ? err
                            : 'Gagal mengarsipkan "$nama".')),
                    backgroundColor: success ? AppColors.success : AppColors.error,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.warning),
            child: Text('Arsipkan'),
          ),
        ],
      ),
    );
  }
}
