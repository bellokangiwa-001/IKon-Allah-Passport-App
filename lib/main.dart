
import 'package:flutter/material.dart';
import 'screens/splash_screen.dart';
import 'welcome_screen.dart';
import 'screens/dashboard.dart';


void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const IKonAllahApp());
}

class IKonAllahApp extends StatelessWidget {
  const IKonAllahApp({super.key});

  static const Color primaryRed = Color(0xFF9E1725);
  static const Color gold = Color(0xFFD4AF37);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'IKon Allah Passport Studio',

      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF8F5F0),

        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryRed,
          primary: primaryRed,
          secondary: gold,
          brightness: Brightness.light,
        ),

        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: primaryRed,
          elevation: 0,
        ),
      ),

      // First screen
      home: const SplashScreen(),

      // Application navigation routes
      routes: {
        '/welcome': (context) => const WelcomeScreen(),
        '/home': (context) => const DashboardScreen(),
      },
    );
  }
}
