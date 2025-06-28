import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'firebase_options.dart';
import 'screens/home_screen.dart';
import 'screens/add_transaction_screen.dart';
import 'screens/transactions_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/register_screen.dart';
import 'screens/login_screen.dart';
import 'services/firebase_service.dart';
import 'package:provider/provider.dart';
import 'package:expense_tracker_aapp/theme/theme_manager.dart';
import 'package:expense_tracker_aapp/utils/currency_provider.dart';
import 'package:expense_tracker_aapp/providers/user_provider.dart';
import 'package:expense_tracker_aapp/providers/data_provider.dart';
import 'package:expense_tracker_aapp/utils/performance_utils.dart';

void main() async {
  // Ensure Flutter is initialized
  WidgetsFlutterBinding.ensureInitialized();

  // Performance monitoring
  PerformanceUtils.startTimer('App Initialization');

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    final firebaseService = FirebaseService();
    print('Firebase initialized successfully.');
  } catch (e) {
    print('Error initializing Firebase: $e');
  }

  PerformanceUtils.endTimer('App Initialization');

  runApp(
    const MyApp(),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeManager>(create: (_) => ThemeManager()),
        ChangeNotifierProvider<CurrencyProvider>(create: (_) => CurrencyProvider()),
        ChangeNotifierProvider<UserProvider>(create: (_) => UserProvider()),
        ChangeNotifierProvider<DataProvider>(create: (_) => DataProvider()),
      ],
      child: Consumer<ThemeManager>(
        builder: (context, themeManager, child) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'Expense Tracker',
            theme: ThemeManager.lightTheme,
            darkTheme: ThemeManager.darkTheme,
            themeMode: themeManager.themeMode,
            initialRoute: '/',
            routes: {
              '/': (context) => StreamBuilder<User?>(
                stream: FirebaseAuth.instance.authStateChanges(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasData) {
                    // Initialize data provider when user is authenticated
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      PerformanceUtils.trackOperation('Data Provider Initialization', () async {
                        Provider.of<DataProvider>(context, listen: false).initializeStreams();
                      });
                    });
                    return const HomeScreen();
                  } else {
                    return const LoginScreen();
                  }
                },
              ),
              '/add_transaction': (context) => const AddTransactionScreen(),
              '/transactions': (context) => const TransactionsScreen(),
              '/settings': (context) => const SettingsScreen(),
              '/register': (context) => const RegisterScreen(),
              '/login': (context) => const LoginScreen(),
            },
          );
        },
      ),
    );
  }
}