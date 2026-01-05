import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Import all required files
import 'models/transaction.dart';
import 'services/transaction_service.dart';
import 'localization/language_service.dart';
import 'services/error_service.dart';
import 'utils/security_utils.dart';
import 'utils/app_theme.dart';
import 'screens/splash_screen.dart';
import 'screens/home_screen.dart';
import 'package:smart_kharcha/screens/all_transactions_screen.dart';
import 'screens/report_screen.dart';
import 'screens/settings_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Initialize Hive
    await Hive.initFlutter();

    // Register Hive adapters
    _registerHiveAdapters();

    // Open Hive box
    await Hive.openBox<TransactionModel>('transactions_box');

    // Apply security settings
    await SecurityUtils.secureApp();

    // Initialize LanguageService FIRST
    await LanguageService.init();

    // System UI style
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.black,
      systemNavigationBarIconBrightness: Brightness.light,
    ));

    // Set preferred orientations
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    runApp(const MyApp());
  } catch (error, stackTrace) {
    ErrorService.logError(error, stackTrace, context: 'App Initialization');

    runApp(
      const MaterialApp(
        home: Scaffold(
          backgroundColor: Colors.white,
          body: Center(
            child: Padding(
              padding: EdgeInsets.all(20.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: Colors.red),
                  SizedBox(height: 20),
                  Text(
                    'App failed to start.',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Please restart the app.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// HIVE ADAPTER REGISTRATION FUNCTION
void _registerHiveAdapters() {
  // Check if adapters are already registered
  if (!Hive.isAdapterRegistered(0)) {
    Hive.registerAdapter(TransactionTypeAdapter());
  }
  
  if (!Hive.isAdapterRegistered(1)) {
    Hive.registerAdapter(CategoryAdapter());
  }
  
  if (!Hive.isAdapterRegistered(2)) {
    Hive.registerAdapter(PaymentMethodAdapter());
  }
  
  if (!Hive.isAdapterRegistered(3)) {
    Hive.registerAdapter(TransactionModelAdapter());
  }
  
  if (kDebugMode) {
    print('✅ Hive adapters registered successfully');
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _initializeApp(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const MaterialApp(
            home: Scaffold(
              backgroundColor: Colors.white,
              body: Center(
                child: CircularProgressIndicator(),
              ),
            ),
          );
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return MaterialApp(
            home: Scaffold(
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 64, color: Colors.red),
                    const SizedBox(height: 20),
                    Text(
                      'Error loading app',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final data = snapshot.data!;
        final hasSeenOnboarding = data['hasSeenOnboarding'] as bool;

        return MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => TransactionService()),
            ChangeNotifierProvider.value(
              value: LanguageService.instance,
            ),
          ],
          child: Consumer<LanguageService>(
            builder: (context, langService, _) {
              return MaterialApp(
                title: langService.translate('app.title'),
                debugShowCheckedModeBanner: false,
                
                // Themes
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                themeMode: ThemeMode.system,
                
                // Start with SplashScreen, then MainNavigationScreen
                home: hasSeenOnboarding 
                    ? const MainNavigationScreen() 
                    : SplashScreen(hasSeenOnboarding: hasSeenOnboarding),
                
                // Global error boundary
                builder: (context, child) {
                  return ErrorBoundary(
                    child: child!,
                  );
                },
              );
            },
          ),
        );
      },
    );
  }

  Future<Map<String, dynamic>> _initializeApp() async {
    final prefs = await SharedPreferences.getInstance();
    final hasSeenOnboarding = prefs.getBool('hasSeenOnboarding') ?? false;
    
    return {
      'hasSeenOnboarding': hasSeenOnboarding,
    };
  }
}

// Main Navigation Screen with Bottom Navigation Bar
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _selectedIndex = 0;
  final PageController _pageController = PageController();

  static final List<Widget> _pages = [
    const HomeScreen(),
    const AllTransactionsScreen(),
    const ReportScreen(),
    const SettingsScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
    _pageController.jumpToPage(index);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final langService = context.read<LanguageService>();

    return Scaffold(
      body: PageView(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(), // Disable swipe
        onPageChanged: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Theme.of(context).primaryColor,
        unselectedItemColor: Colors.grey.shade600,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.normal),
        showSelectedLabels: true,
        showUnselectedLabels: true,
        backgroundColor: Theme.of(context).bottomNavigationBarTheme.backgroundColor,
        elevation: 8,
        items: [
          BottomNavigationBarItem(
            icon: Icon(
              _selectedIndex == 0 
                ? Icons.home_rounded 
                : Icons.home_outlined,
              size: 24,
            ),
            label: langService.translate('nav.home'),
          ),
          BottomNavigationBarItem(
            icon: Icon(
              _selectedIndex == 1 
                ? Icons.list_alt_rounded 
                : Icons.list_alt_outlined,
              size: 24,
            ),
            label: langService.translate('nav.transactions'),
          ),
          BottomNavigationBarItem(
            icon: Icon(
              _selectedIndex == 2 
                ? Icons.pie_chart_rounded 
                : Icons.pie_chart_outline_outlined,
              size: 24,
            ),
            label: langService.translate('nav.reports'),
          ),
          BottomNavigationBarItem(
            icon: Icon(
              _selectedIndex == 3 
                ? Icons.settings_rounded 
                : Icons.settings_outlined,
              size: 24,
            ),
            label: langService.translate('nav.settings'),
          ),
        ],
      ),
    );
  }
}

// ERROR BOUNDARY WIDGET
class ErrorBoundary extends StatelessWidget {
  final Widget child;

  const ErrorBoundary({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    ErrorWidget.builder = (errorDetails) {
      ErrorService.logError(
        errorDetails.exception,
        errorDetails.stack ?? StackTrace.current,
        context: 'Flutter Error Widget',
      );

      return Material(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  size: 64,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(height: 16),
                Text(
                  'Something went wrong',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _getErrorMessage(errorDetails.exception),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withAlpha(178),
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const MyApp(),
                      ),
                      (_) => false,
                    );
                  },
                  child: Text(LanguageService.instance.translate('common.ok')),
                ),
              ],
            ),
          ),
        ),
      );
    };

    return child;
  }

  String _getErrorMessage(dynamic exception) {
    final errorStr = exception.toString();
    return errorStr.length > 100 ? '${errorStr.substring(0, 100)}...' : errorStr;
  }
}