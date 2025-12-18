import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/home_screen.dart';
import 'screens/landing_screen.dart';
import 'screens/selection_screen.dart';
import 'screens/predict_gpa_screen.dart';
import 'screens/cgpa_prediction_screen.dart';
import 'screens/gpa_screen.dart';
import 'screens/cgpa_screen.dart';
import 'screens/simulate_screen.dart';
import 'screens/history_screen.dart';
import 'screens/login_screen.dart';
import 'providers/session_provider.dart';
import 'providers/auth_provider.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final primaryGreen = const Color(0xFF00C853); // sharp shiny green

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SessionProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
      ],
      child: MaterialApp(
        title: 'GPA & CGPA Simulator',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: primaryGreen, brightness: Brightness.light),
          useMaterial3: true,
          scaffoldBackgroundColor: Colors.white,
          appBarTheme: AppBarTheme(backgroundColor: primaryGreen, foregroundColor: Colors.white),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(backgroundColor: primaryGreen),
          ),
        ),
        initialRoute: '/',
        routes: {
          '/': (_) => const LandingScreen(),
          '/select': (_) => const SelectionScreen(),
          '/home': (_) => const HomeScreen(),
          '/predict_gpa': (_) => const PredictGpaScreen(),
          '/gpa': (_) => const GpaScreen(),
          '/cgpa': (_) => const CgpaScreen(),
          '/cgpa_predict': (_) => const CgpaPredictionScreen(),
          '/simulate': (_) => const SimulateScreen(),
          '/history': (_) => const HistoryScreen(),
          '/login': (_) => const LoginScreen(),
        },
      ),
    );
  }
}

