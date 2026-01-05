import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../localization/language_service.dart';
import '../utils/app_constants.dart';
import 'home_screen.dart';
import 'onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  final bool hasSeenOnboarding;

  const SplashScreen({
    super.key,
    required this.hasSeenOnboarding,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    
    // ✅ OPTIONAL: Match status bar color with splash background
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle.light.copyWith(
        statusBarColor: AppConstants.splashBackgroundColor,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: AppConstants.splashBackgroundColor,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );
    
    _navigateToNextScreen();
  }

  Future<void> _navigateToNextScreen() async {
    // Use constant for splash duration
    await Future.delayed(AppConstants.splashDuration);

    if (!mounted) return;

    // Navigate to appropriate screen
    if (widget.hasSeenOnboarding) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const OnboardingScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Calculate responsive sizes
    final iconSize = AppConstants.getSplashIconSize(context);
    final containerSize = AppConstants.getSplashContainerSize(context);

    return Consumer<LanguageService>(
      builder: (context, lang, child) {
        return Scaffold(
          // ✅ FIXED: Using constant color instead of theme.primaryColor
          backgroundColor: AppConstants.splashBackgroundColor,
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                // ✅ OPTIONAL: For very small screens, allows scrolling if needed
                physics: const NeverScrollableScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // App Icon with error handling and responsive sizing
                      Container(
                        width: containerSize,
                        height: containerSize,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(containerSize * 0.25),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(51),
                              blurRadius: 15,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Image.asset(
                          AppConstants.appIconPath,
                          width: iconSize,
                          height: iconSize,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            return Icon(
                              Icons.account_balance_wallet,
                              size: iconSize,
                              color: AppConstants.splashBackgroundColor,
                            );
                          },
                        ),
                      ),
                      
                      SizedBox(height: containerSize * 0.25), // 25% of container height
                      
                      // App Name from language service
                      Text(
                        lang.translate(AppConstants.appTitleKey),
                        style: TextStyle(
                          fontSize: containerSize * 0.2, // Responsive font size
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 1.5,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1, // ✅ OPTIONAL: Prevent text overflow
                        overflow: TextOverflow.ellipsis, // ✅ OPTIONAL: Show ... if text is too long
                      ),
                      
                      SizedBox(height: containerSize * 0.08), // 8% of container height
                      
                      // Tagline from language service
                      Text(
                        lang.translate(AppConstants.appTaglineKey),
                        style: TextStyle(
                          fontSize: containerSize * 0.1, // Responsive font size
                          color: Colors.white.withAlpha(204),
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2, // ✅ OPTIONAL: Allow 2 lines for longer Hindi text
                        overflow: TextOverflow.ellipsis, // ✅ OPTIONAL: Show ... if text is too long
                      ),
                      
                      SizedBox(height: containerSize * 0.4), // 40% of container height
                      
                      // Loading Indicator
                      const CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 3,
                      ),
                      
                      const SizedBox(height: 20),
                      
                      // Loading Text from language service
                      Text(
                        lang.translate(AppConstants.loadingKey),
                        style: TextStyle(
                          color: Colors.white.withAlpha(153),
                          fontSize: 14,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
  
  // ✅ OPTIONAL: Restore default system UI when this screen is disposed
  // Note: Better to set UI for each screen individually in their own initState
  @override
  void dispose() {
    // Restore to default system UI when splash screen is disposed
    // This is optional as each screen should set its own UI
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
    super.dispose();
  }
}