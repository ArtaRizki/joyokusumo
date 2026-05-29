class AppConstants {
  AppConstants._();

  // Default jam kerja (bisa di-setting admin)
  static const defaultJamMasuk = '08:00';
  static const defaultJamPulang = '17:00';
  static const defaultJamIstirahatMulai = '12:00';
  static const defaultJamIstirahatSelesai = '13:00';

  // Tracking
  static const trackingIntervalMinutes = 5;

  // Default geofence radius (meters)
  static const defaultGeofenceRadius = 200.0;

  // Default location (Joyokusumo)
  static const defaultLatitude = -7.7956;
  static const defaultLongitude = 110.3695;

  // Pangkat options
  static const pangkatOptions = [
    'Prada',
    'Pratu',
    'Praka',
    'Kopda',
    'Koptu',
    'Kopka',
    'Serda',
    'Sertu',
    'Serka',
    'Serma',
    'Pelda',
    'Peltu',
    'Letda',
    'Lettu',
    'Kapten',
    'Mayor',
    'Letkol',
    'Kolonel',
  ];

  // Kompi options
  static const kompiOptions = [
    'Markas',
    'Senapan A',
    'Senapan B',
    'Senapan C',
    'Bantuan',
  ];

  // Jenis izin
  static const jenisIzinOptions = [
    'Sakit',
    'Izin',
    'Cuti',
    'Dinas Luar',
  ];
}
