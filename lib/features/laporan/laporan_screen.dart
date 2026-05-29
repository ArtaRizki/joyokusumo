import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/data_provider.dart';

class LaporanScreen extends StatefulWidget {
  const LaporanScreen({super.key});

  @override
  State<LaporanScreen> createState() => _LaporanScreenState();
}

class _LaporanScreenState extends State<LaporanScreen> {
  List<Map<String, dynamic>> _records = [];
  bool _loading = true;
  String? _statusFilter;
  String? _kompiFilter;

  final _statusOptions = ['Semua', 'Hadir', 'Terlambat', 'Izin'];
  final _kompiOptions = ['Semua', 'Markas', 'Senapan A', 'Senapan B', 'Senapan C', 'Bantuan'];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final dp = context.read<DataProvider>();
    final data = await dp.getLaporan(
      statusFilter: _statusFilter == 'Semua' ? null : _statusFilter,
      kompiFilter: _kompiFilter == 'Semua' ? null : _kompiFilter,
    );
    if (mounted) {
      setState(() {
        _records = data;
        _loading = false;
      });
    }
  }

  Future<void> _deleteRecord(String model, int id) async {
    final dp = context.read<DataProvider>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus Data'),
        content: const Text('Apakah Anda yakin ingin menghapus data ini?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await dp.deleteRecord(model, id);
      _loadData();
    }
  }

  Future<void> _deleteAll() async {
    final dp = context.read<DataProvider>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus Semua Data'),
        content: const Text(
            'Apakah Anda yakin ingin menghapus SEMUA data laporan? Aksi ini tidak dapat dibatalkan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Hapus Semua'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await dp.deleteAllRecords();
      _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        // Filters
        Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _filterDropdown(
                      'Status',
                      _statusFilter ?? 'Semua',
                      _statusOptions,
                      (v) {
                        _statusFilter = v;
                        _loadData();
                      },
                      isDark,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _filterDropdown(
                      'Kompi',
                      _kompiFilter ?? 'Semua',
                      _kompiOptions,
                      (v) {
                        _kompiFilter = v;
                        _loadData();
                      },
                      isDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkCard : Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isDark ? AppColors.darkBorder : Colors.grey.shade200,
                        ),
                      ),
                      child: Text(
                        'Total: ${_records.length} data',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isDark ? AppColors.darkText : AppColors.navy800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  TextButton.icon(
                    onPressed: _deleteAll,
                    icon: const Icon(Icons.delete_forever, color: AppColors.danger, size: 18),
                    label: Text(
                      'Hapus Semua',
                      style: GoogleFonts.plusJakartaSans(
                        color: AppColors.danger,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Records list
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _records.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.inbox_outlined, size: 48, color: AppColors.navy200),
                          const SizedBox(height: 12),
                          Text(
                            'Tidak ada data',
                            style: GoogleFonts.plusJakartaSans(
                              color: AppColors.navy400,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadData,
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        itemCount: _records.length,
                        itemBuilder: (_, i) => _recordCard(_records[i], isDark),
                      ),
                    ),
        ),
      ],
    );
  }

  Widget _filterDropdown(String label, String value, List<String> items,
      ValueChanged<String> onChanged, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : Colors.grey.shade200,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: value,
          hint: Text(label),
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: isDark ? AppColors.darkText : AppColors.navy800,
          ),
          dropdownColor: isDark ? AppColors.darkCard : Colors.white,
          items: items
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
          onChanged: (v) => onChanged(v!),
        ),
      ),
    );
  }

  Widget _recordCard(Map<String, dynamic> record, bool isDark) {
    final status = record['status'] as String;
    Color statusColor;
    Color statusBg;

    switch (status) {
      case 'Hadir':
        statusColor = AppColors.hadirText;
        statusBg = AppColors.hadirBg;
      case 'Terlambat':
        statusColor = AppColors.terlambatText;
        statusBg = AppColors.terlambatBg;
      default:
        statusColor = AppColors.izinText;
        statusBg = AppColors.izinBg;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : Colors.grey.shade100,
        ),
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
                      record['nama'] as String? ?? '-',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppColors.darkText : AppColors.navy800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${record['pangkat']} • NRP: ${record['nrp']} • ${record['kompi']}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: isDark ? AppColors.darkTextSecondary : AppColors.navy400,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark ? statusColor.withValues(alpha: 0.2) : statusBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  status,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.calendar_today_outlined, size: 12,
                  color: isDark ? AppColors.darkTextSecondary : AppColors.navy400),
              const SizedBox(width: 4),
              Text(
                '${record['tanggal']}',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  color: isDark ? AppColors.darkTextSecondary : AppColors.navy400,
                ),
              ),
              const SizedBox(width: 12),
              Icon(Icons.access_time, size: 12,
                  color: isDark ? AppColors.darkTextSecondary : AppColors.navy400),
              const SizedBox(width: 4),
              Text(
                '${record['jam']}',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  color: isDark ? AppColors.darkTextSecondary : AppColors.navy400,
                ),
              ),
              const Spacer(),
              InkWell(
                onTap: () => _deleteRecord(
                  record['model'] as String,
                  record['id'] as int,
                ),
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(Icons.delete_outline, size: 18, color: AppColors.danger),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
