import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_provider.dart';

class RiwayatScreen extends StatefulWidget {
  const RiwayatScreen({super.key});

  @override
  State<RiwayatScreen> createState() => _RiwayatScreenState();
}

class _RiwayatScreenState extends State<RiwayatScreen> {
  List<Map<String, dynamic>> _riwayat = [];
  Map<String, int> _stats = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final auth = context.read<AuthProvider>();
    final dp = context.read<DataProvider>();
    final userId = auth.currentUser!.id;

    final riwayat = await dp.getRiwayat(userId);
    final stats = await dp.getUserStats(userId);

    if (mounted) {
      setState(() {
        _riwayat = riwayat;
        _stats = stats;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Stats row
          Row(
            children: [
              _miniStat('Total', _stats['total'] ?? 0, AppColors.navy500, isDark),
              const SizedBox(width: 8),
              _miniStat('Hadir', _stats['hadir'] ?? 0, AppColors.hadirText, isDark),
              const SizedBox(width: 8),
              _miniStat('Terlambat', _stats['terlambat'] ?? 0, AppColors.terlambatText, isDark),
              const SizedBox(width: 8),
              _miniStat('Izin', _stats['izin'] ?? 0, AppColors.izinText, isDark),
            ],
          ),
          const SizedBox(height: 20),

          Text(
            'Riwayat Kehadiran',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: isDark ? AppColors.darkText : AppColors.navy800,
            ),
          ),
          const SizedBox(height: 12),

          if (_riwayat.isEmpty)
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCard : Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Icon(Icons.history, size: 48, color: AppColors.navy200),
                  const SizedBox(height: 12),
                  Text(
                    'Belum ada riwayat',
                    style: GoogleFonts.plusJakartaSans(
                      color: AppColors.navy400,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            )
          else
            ..._riwayat.map((item) => _riwayatCard(item, isDark)),
        ],
      ),
    );
  }

  Widget _miniStat(String label, int value, Color color, bool isDark) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : Colors.grey.shade100,
          ),
        ),
        child: Column(
          children: [
            Text(
              value.toString(),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 10,
                color: isDark ? AppColors.darkTextSecondary : AppColors.navy400,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _riwayatCard(Map<String, dynamic> item, bool isDark) {
    final status = item['status'] as String;
    Color statusColor;
    Color statusBg;
    IconData statusIcon;

    switch (status) {
      case 'Hadir':
        statusColor = AppColors.hadirText;
        statusBg = AppColors.hadirBg;
        statusIcon = Icons.check_circle;
      case 'Terlambat':
        statusColor = AppColors.terlambatText;
        statusBg = AppColors.terlambatBg;
        statusIcon = Icons.access_time;
      default:
        statusColor = AppColors.izinText;
        statusBg = AppColors.izinBg;
        statusIcon = Icons.description;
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
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isDark ? statusColor.withValues(alpha: 0.2) : statusBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(statusIcon, color: statusColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['tipe'] as String,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.darkText : AppColors.navy800,
                  ),
                ),
                Text(
                  '${item['tanggal']} • ${item['jam']}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    color: isDark ? AppColors.darkTextSecondary : AppColors.navy400,
                  ),
                ),
                if (item['keterangan'] != null && item['keterangan'] != '-')
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      item['keterangan'] as String,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: isDark ? AppColors.darkTextSecondary : AppColors.navy400,
                        fontStyle: FontStyle.italic,
                      ),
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
    );
  }
}
