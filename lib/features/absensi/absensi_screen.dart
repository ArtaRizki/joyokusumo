import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import '../../core/theme/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_provider.dart';

class AbsensiScreen extends StatefulWidget {
  const AbsensiScreen({super.key});

  @override
  State<AbsensiScreen> createState() => _AbsensiScreenState();
}

class _AbsensiScreenState extends State<AbsensiScreen> with SingleTickerProviderStateMixin {
  bool _sudahAbsen = false;
  String _lastStatus = '';
  bool _loading = true;
  bool _submitting = false;
  File? _foto;
  Position? _position;
  String? _locationError;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _checkStatus();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _checkStatus() async {
    final auth = context.read<AuthProvider>();
    final dp = context.read<DataProvider>();
    final userId = auth.currentUser!.id;
    final sudah = await dp.sudahAbsenHariIni(userId);
    final status = await dp.getLastAbsensiStatus(userId);
    if (mounted) {
      setState(() {
        _sudahAbsen = sudah;
        _lastStatus = status;
        _loading = false;
      });
    }
  }

  Future<void> _getLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() => _locationError = 'GPS belum aktif. Mohon aktifkan GPS.');
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() => _locationError = 'Izin lokasi ditolak.');
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() => _locationError = 'Izin lokasi ditolak permanen. Buka pengaturan.');
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );

      // Keamanan GPS: Deteksi Fake GPS / Mock Location
      if (position.isMocked) {
        setState(() => _locationError = 'Aktivitas Mencurigakan: Aplikasi Fake GPS terdeteksi.');
        return;
      }

      setState(() {
        _position = position;
        _locationError = null;
      });
    } catch (e) {
      setState(() => _locationError = 'Gagal mendapatkan lokasi: $e');
    }
  }

  Future<void> _takeSelfie() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.front,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 80,
    );
    if (image != null) {
      // Save to app directory
      final dir = await getApplicationDocumentsDirectory();
      final fileName = 'selfie_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final savedFile = await File(image.path).copy(p.join(dir.path, fileName));
      setState(() => _foto = savedFile);
    }
  }

  Future<void> _submitAbsensi() async {
    if (_submitting) return;

    final auth = context.read<AuthProvider>();
    final dp = context.read<DataProvider>();
    final userId = auth.currentUser!.id;

    // Ambil lokasi jika belum ada
    if (_position == null) {
      await _getLocation();
      if (!mounted) return;
    }

    if (_position == null || _locationError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_locationError ?? 'Mohon ambil lokasi GPS Anda terlebih dahulu.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    // Pengecekan Cuti Aktif (Time & Policy Fencing dari Habil/Siparjo)
    final sedangIzin = await dp.sudahIzinHariIni(userId);
    if (sedangIzin && mounted) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 24),
              SizedBox(width: 8),
              Text('Status Cuti/Izin Aktif'),
            ],
          ),
          content: const Text(
            'Anda terdaftar sedang memiliki Cuti/Izin/Sakit hari ini.\n\nApakah Anda yakin ingin tetap melakukan absensi?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.army500),
              child: const Text('Tetap Absen'),
            ),
          ],
        ),
      );

      if (confirm != true) return;
    }

    setState(() => _submitting = true);

    final success = await dp.createAbsensi(
      userId: userId,
      latitude: _position?.latitude,
      longitude: _position?.longitude,
      fotoPath: _foto?.path,
    );

    if (mounted) {
      setState(() => _submitting = false);
      if (success) {
        await _checkStatus();
        if (mounted) {
          _showSuccessDialog();
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(dp.error ?? 'Gagal melakukan absensi'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                color: _lastStatus == 'Hadir' ? AppColors.hadirBg : AppColors.terlambatBg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                _lastStatus == 'Hadir' ? Icons.check_circle : Icons.access_time,
                color: _lastStatus == 'Hadir' ? AppColors.hadirText : AppColors.terlambatText,
                size: 40,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Absensi Berhasil!',
              style: GoogleFonts.plusJakartaSans(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: _lastStatus == 'Hadir' ? AppColors.hadirBg : AppColors.terlambatBg,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Status: $_lastStatus',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _lastStatus == 'Hadir' ? AppColors.hadirText : AppColors.terlambatText,
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Time card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: AppColors.gradientNavy,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: AppColors.navy800.withValues(alpha: 0.3),
                  blurRadius: 15,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              children: [
                Text(
                  'Absensi Harian',
                  style: GoogleFonts.plusJakartaSans(
                    color: AppColors.navy200,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                StreamBuilder(
                  stream: Stream.periodic(const Duration(seconds: 1)),
                  builder: (context, _) {
                    final n = DateTime.now();
                    return Text(
                      '${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}:${n.second.toString().padLeft(2, '0')}',
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white,
                        fontSize: 42,
                        fontWeight: FontWeight.w800,
                      ),
                    );
                  },
                ),
                Text(
                  'WIB',
                  style: GoogleFonts.plusJakartaSans(
                    color: AppColors.navy300,
                    fontSize: 14,
                    letterSpacing: 3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          if (_sudahAbsen) ...[
            // Already attended
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCard : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _lastStatus == 'Hadir'
                      ? AppColors.hadirText.withValues(alpha: 0.3)
                      : AppColors.terlambatText.withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    _lastStatus == 'Hadir' ? Icons.check_circle : Icons.access_time,
                    color: _lastStatus == 'Hadir' ? AppColors.hadirText : AppColors.terlambatText,
                    size: 64,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Anda sudah absen hari ini',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: isDark ? AppColors.darkText : AppColors.navy800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      color: _lastStatus == 'Hadir' ? AppColors.hadirBg : AppColors.terlambatBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Status: $_lastStatus',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w600,
                        color: _lastStatus == 'Hadir'
                            ? AppColors.hadirText
                            : AppColors.terlambatText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            // Selfie
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCard : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? AppColors.darkBorder : Colors.grey.shade100,
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(Icons.camera_alt, color: AppColors.army500, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Foto Selfie',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: isDark ? AppColors.darkText : AppColors.navy800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: _takeSelfie,
                    child: Container(
                      height: 200,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkBg : AppColors.navy50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.army500.withValues(alpha: 0.3),
                          style: BorderStyle.solid,
                        ),
                        image: _foto != null
                            ? DecorationImage(
                                image: FileImage(_foto!),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: _foto == null
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_a_photo_outlined,
                                    color: AppColors.navy300, size: 40),
                                const SizedBox(height: 8),
                                Text(
                                  'Ketuk untuk foto selfie',
                                  style: GoogleFonts.plusJakartaSans(
                                    color: AppColors.navy300,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            )
                          : null,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Location
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCard : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? AppColors.darkBorder : Colors.grey.shade100,
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(Icons.location_on, color: AppColors.army500, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Lokasi GPS',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: isDark ? AppColors.darkText : AppColors.navy800,
                        ),
                      ),
                      const Spacer(),
                      if (_position == null)
                        TextButton.icon(
                          onPressed: _getLocation,
                          icon: const Icon(Icons.my_location, size: 16),
                          label: const Text('Ambil Lokasi'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.army500,
                          ),
                        ),
                    ],
                  ),
                  if (_position != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle,
                              color: AppColors.hadirText, size: 16),
                          const SizedBox(width: 6),
                          Text(
                            '${_position!.latitude.toStringAsFixed(6)}, ${_position!.longitude.toStringAsFixed(6)}',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              color: AppColors.hadirText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (_locationError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        _locationError!,
                        style: const TextStyle(color: AppColors.danger, fontSize: 12),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Submit button
            AnimatedBuilder(
              animation: _pulseController,
              builder: (_, child) => Transform.scale(
                scale: 1.0 + (_pulseController.value * 0.02),
                child: child,
              ),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: _submitting ? null : _submitAbsensi,
                  icon: _submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.fingerprint, size: 24),
                  label: Text(
                    _submitting ? 'Memproses...' : 'ABSEN SEKARANG',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.army500,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 4,
                    shadowColor: AppColors.army500.withValues(alpha: 0.4),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
