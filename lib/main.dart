import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'theme/app_theme.dart';
import 'screens/home_screen.dart';
import 'screens/add_machine_screen.dart';
import 'screens/rental_history_screen.dart';

/// Entry point for the Spray Machine Rental App.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const SprayRentalApp());
}

class SprayRentalApp extends StatelessWidget {
  const SprayRentalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Spray Machine Rental',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute: '/',
      routes: {
        '/': (context) => const HomeScreen(),
        '/add-machine': (context) => const AddMachineScreen(),
        '/rental-history': (context) => const RentalHistoryScreen(),
      },
    );
  }
}
