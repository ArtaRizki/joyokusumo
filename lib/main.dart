import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/date_utils.dart';
import 'providers/auth_provider.dart';
import 'providers/data_provider.dart';
import 'features/auth/login_screen.dart';
import 'features/home/home_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize date formatting
  await AppDateUtils.init();

  // Set status bar style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const JoyokusumoApp());
}

class JoyokusumoApp extends StatelessWidget {
  const JoyokusumoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()..init()),
        ChangeNotifierProvider(create: (_) => DataProvider()),
      ],
      child: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          return MaterialApp(
            title: 'Joyokusumo - Absensi Digital',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: auth.isDarkMode ? ThemeMode.dark : ThemeMode.light,
            initialRoute: '/login',
            routes: {
              '/login': (_) => const LoginScreen(),
              '/home': (_) => const HomeShell(),
            },
            builder: (context, child) {
              // Auto-redirect based on auth state
              return Consumer<AuthProvider>(
                builder: (context, auth, _) {
                  if (auth.isLoggedIn) {
                    return child ?? const HomeShell();
                  }
                  return child ?? const LoginScreen();
                },
              );
            },
          );
        },
      ),
    );
  }
}
