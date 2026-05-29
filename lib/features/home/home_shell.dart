import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../dashboard/dashboard_screen.dart';
import '../absensi/absensi_screen.dart';
import '../perizinan/perizinan_screen.dart';
import '../statistik/statistik_screen.dart';
import '../pengaturan/pengaturan_screen.dart';
import '../laporan/laporan_screen.dart';
import '../monitoring/monitoring_screen.dart';
import '../riwayat/riwayat_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 0;

  List<_NavItem> _getNavItems(bool isAdmin) {
    if (isAdmin) {
      return [
        _NavItem('Dashboard', Icons.dashboard_outlined, Icons.dashboard),
        _NavItem('Absensi', Icons.check_circle_outline, Icons.check_circle),
        _NavItem('Laporan', Icons.assignment_outlined, Icons.assignment),
        _NavItem('Monitor', Icons.map_outlined, Icons.map),
        _NavItem('Profil', Icons.person_outline, Icons.person),
      ];
    } else {
      return [
        _NavItem('Dashboard', Icons.dashboard_outlined, Icons.dashboard),
        _NavItem('Absensi', Icons.check_circle_outline, Icons.check_circle),
        _NavItem('Perizinan', Icons.description_outlined, Icons.description),
        _NavItem('Statistik', Icons.bar_chart_outlined, Icons.bar_chart),
        _NavItem('Profil', Icons.person_outline, Icons.person),
      ];
    }
  }

  Widget _getScreen(int index, bool isAdmin) {
    if (isAdmin) {
      switch (index) {
        case 0: return const DashboardScreen();
        case 1: return const AbsensiScreen();
        case 2: return const LaporanScreen();
        case 3: return const MonitoringScreen();
        case 4: return const PengaturanScreen();
        default: return const DashboardScreen();
      }
    } else {
      switch (index) {
        case 0: return const DashboardScreen();
        case 1: return const AbsensiScreen();
        case 2: return const PerizinanScreen();
        case 3: return const StatistikScreen();
        case 4: return const PengaturanScreen();
        default: return const DashboardScreen();
      }
    }
  }

  String _getTitle(int index, bool isAdmin) {
    final items = _getNavItems(isAdmin);
    return items[index].label;
  }

  String _getSubtitle(int index, bool isAdmin) {
    if (isAdmin) {
      switch (index) {
        case 0: return 'Ringkasan data absensi';
        case 1: return 'Absensi harian Anda';
        case 2: return 'Laporan kehadiran seluruh prajurit';
        case 3: return 'Peta lokasi absensi hari ini';
        case 4: return 'Kelola akun dan preferensi';
        default: return '';
      }
    } else {
      switch (index) {
        case 0: return 'Selamat datang kembali';
        case 1: return 'Absensi harian Anda';
        case 2: return 'Ajukan perizinan';
        case 3: return 'Statistik kehadiran Anda';
        case 4: return 'Kelola akun dan preferensi';
        default: return '';
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isAdmin = auth.isAdmin;
    final navItems = _getNavItems(isAdmin);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _getTitle(_currentIndex, isAdmin),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              _getSubtitle(_currentIndex, isAdmin),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                color: isDark ? AppColors.darkTextSecondary : AppColors.navy400,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        actions: [
          // Realtime clock
          StreamBuilder(
            stream: Stream.periodic(const Duration(seconds: 1)),
            builder: (_, snap) {
              final now = DateTime.now();
              return Container(
                margin: const EdgeInsets.only(right: 12),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.navy700
                      : AppColors.navy50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')} WIB',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.navy200 : AppColors.navy600,
                  ),
                ),
              );
            },
          ),
          // More options (riwayat for non-admin)
          if (!isAdmin)
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert,
                  color: isDark ? AppColors.darkText : AppColors.navy800),
              onSelected: (value) {
                if (value == 'riwayat') {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (ctx) => Scaffold(
                        appBar: AppBar(title: const Text('Riwayat Kehadiran')),
                        body: const RiwayatScreen(),
                      ),
                    ),
                  );
                }
              },
              itemBuilder: (ctx) => [
                PopupMenuItem(
                  value: 'riwayat',
                  child: Row(
                    children: [
                      const Icon(Icons.history, size: 18),
                      const SizedBox(width: 8),
                      Text('Riwayat', style: GoogleFonts.plusJakartaSans()),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: _getScreen(_currentIndex, isAdmin),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (i) => setState(() => _currentIndex = i),
          items: navItems
              .map((item) => BottomNavigationBarItem(
                    icon: Icon(item.icon),
                    activeIcon: Icon(item.activeIcon),
                    label: item.label,
                  ))
              .toList(),
        ),
      ),
    );
  }
}

class _NavItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;

  _NavItem(this.label, this.icon, this.activeIcon);
}
