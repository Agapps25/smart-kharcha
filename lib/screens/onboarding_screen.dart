import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../localization/language_service.dart';
import '../localization/app_localizations.dart';
import 'home_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  _OnboardingScreenState createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _languageSelected = false;
  bool _checkingSavedLanguage = true;
  late LanguageService _languageService;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkSavedLanguage();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _languageService = LanguageService.instance;
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _checkSavedLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedLang = prefs.getString('app_language');
      
      if (savedLang != null) {
        // ✅ LanguageService का use करें
        await _languageService.setLanguageByCode(savedLang);
        
        if (!mounted) return;
        setState(() {
          _languageSelected = true;
        });
      }
    } catch (e) {
      debugPrint('Error checking saved language: $e');
    } finally {
      if (!mounted) return;
      setState(() {
        _checkingSavedLanguage = false;
      });
    }
  }

  Future<void> _completeOnboarding() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('hasSeenOnboarding', true);
      
      if (!mounted) return;
      
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const HomeScreen()),
      );
    } catch (e) {
      debugPrint('Error completing onboarding: $e');
      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_languageService.isHindi ? 
            'त्रुटि हुई। कृपया पुनः प्रयास करें।' : 
            'Error occurred. Please try again.'
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _selectLanguage(bool isHindi) async {
    try {
      // ✅ LanguageService का use करें
      await _languageService.setLanguageByCode(isHindi ? 'hi' : 'en');
      
      if (!mounted) return;
      setState(() {
        _languageSelected = true;
      });
    } catch (e) {
      debugPrint('Error saving language: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingSavedLanguage) {
      return _buildLoadingScreen(context);
    }

    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    
    // Language selection page
    if (!_languageSelected) {
      return _buildLanguageSelectionPage(theme, isDarkMode);
    }

    return Consumer<LanguageService>(
      builder: (context, lang, child) {
        final bool isHindi = lang.isHindi;

        final List<Map<String, dynamic>> pages = [
          {
            'title': AppLocalizations.t('app.title'),
            'desc': isHindi 
                ? 'अपने खर्चों को हिंदी या अंग्रेजी में स्मार्ट तरीके से ट्रैक करें'
                : 'Track your expenses smartly in Hindi or English',
            'icon': Icons.waving_hand,
            'color': Colors.blue,
          },
          {
            'title': isHindi ? 'लेन-देन कैसे जोड़ें' : 'How to Add Transactions',
            'desc': isHindi
                ? '+ बटन दबाएं → आय/खर्च चुनें → राशि डालें → सेव करें'
                : 'Tap + button → Select Income/Expense → Enter amount → Save',
            'icon': Icons.add_circle,
            'color': Colors.green,
          },
          {
            'title': isHindi ? 'मुख्य सुविधाएं' : 'Key Features',
            'desc': isHindi
                ? '• मासिक रिपोर्ट देखें\n• PDF/Excel में निर्यात करें\n• हिंदी/अंग्रेजी स्विच करें'
                : '• View monthly reports\n• Export to PDF/Excel\n• Hindi/English switch',
            'icon': Icons.star,
            'color': Colors.orange,
          },
          {
            'title': isHindi ? 'आपका डेटा सुरक्षित' : 'Your Data is Safe',
            'desc': isHindi
                ? '• सारा डेटा आपके फोन पर\n• कोई डेटा संग्रहण नहीं\n• कभी भी निर्यात करें'
                : '• All data on your device\n• No data collection\n• Export anytime',
            'icon': Icons.security,
            'color': Colors.purple,
          },
        ];

        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          body: SafeArea(
            child: Column(
              children: [
                // Skip Button
                if (_currentPage < pages.length - 1)
                  Align(
                    alignment: Alignment.topRight,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: TextButton(
                        onPressed: _completeOnboarding,
                        child: Text(
                          AppLocalizations.t('common.skip'),
                          style: TextStyle(
                            fontSize: 16,
                            color: isDarkMode ? Colors.white70 : Colors.grey.shade600,
                          ),
                        ),
                      ),
                    ),
                  ),
                
                // Page Content
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: pages.length,
                    onPageChanged: (int page) {
                      setState(() => _currentPage = page);
                    },
                    itemBuilder: (context, index) {
                      final page = pages[index];
                      final Color pageColor = page['color'] as Color;
                      final IconData pageIcon = page['icon'] as IconData;
                      final String pageTitle = page['title'] as String;
                      final String pageDesc = page['desc'] as String;
                      
                      return Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Icon
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 500),
                              curve: Curves.easeInOut,
                              width: 120,
                              height: 120,
                              decoration: BoxDecoration(
                                // ✅ withOpacity को withAlpha से replace
                                color: pageColor.withAlpha(25), // 0.1 opacity = 255*0.1 ≈ 25
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                pageIcon,
                                size: 60,
                                color: pageColor,
                              ),
                            ),
                            const SizedBox(height: 40),
                            
                            // Title
                            AnimatedOpacity(
                              duration: const Duration(milliseconds: 300),
                              opacity: 1.0,
                              child: Text(
                                pageTitle,
                                style: TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold,
                                  color: isDarkMode ? Colors.white : Colors.black87,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            const SizedBox(height: 20),
                            
                            // Description
                            AnimatedOpacity(
                              duration: const Duration(milliseconds: 500),
                              opacity: 1.0,
                              child: Text(
                                pageDesc,
                                style: TextStyle(
                                  fontSize: 16,
                                  color: isDarkMode ? Colors.white70 : Colors.grey.shade700,
                                  height: 1.5,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                
                // Page Indicators & Button
                Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Page Dots with animation
                      Row(
                        children: List.generate(
                          pages.length,
                          (index) => AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: _currentPage == index ? 20 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: _currentPage == index 
                                  ? BoxShape.rectangle 
                                  : BoxShape.circle,
                              borderRadius: _currentPage == index 
                                  ? BorderRadius.circular(4) 
                                  : null,
                              color: _currentPage == index 
                                  ? theme.primaryColor 
                                  : (isDarkMode ? Colors.grey.shade600 : Colors.grey.shade300),
                            ),
                          ),
                        ),
                      ),
                      
                      // Next/Get Started Button with animation
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        child: ElevatedButton(
                          onPressed: () {
                            if (_currentPage == pages.length - 1) {
                              _completeOnboarding();
                            } else {
                              _pageController.nextPage(
                                duration: const Duration(milliseconds: 400),
                                curve: Curves.easeInOut,
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.primaryColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 4,
                            // ✅ withOpacity को withAlpha से replace
                            shadowColor: theme.primaryColor.withAlpha(76), // 0.3 opacity
                          ),
                          child: Text(
                            _currentPage == pages.length - 1
                                ? AppLocalizations.t('app.get_started')
                                : AppLocalizations.t('common.next'),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildLoadingScreen(BuildContext context) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildAppLogo(theme, isSmall: true),
            const SizedBox(height: 30),
            CircularProgressIndicator(
              color: theme.primaryColor,
              strokeWidth: 2.5,
            ),
            const SizedBox(height: 20),
            FutureBuilder<SharedPreferences>(
              future: SharedPreferences.getInstance(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.done) {
                  if (snapshot.hasData) {
                    final prefs = snapshot.data!;
                    final savedLang = prefs.getString('app_language');
                    final loadingText = savedLang == 'hi' ? 'लोड हो रहा है...' : 'Loading...';
                    
                    return Text(
                      loadingText,
                      style: TextStyle(
                        color: isDarkMode ? Colors.white70 : Colors.grey.shade700,
                        fontSize: 14,
                      ),
                    );
                  } else if (snapshot.hasError) {
                    return Text(
                      'Loading...',
                      style: TextStyle(
                        color: isDarkMode ? Colors.white70 : Colors.grey.shade700,
                        fontSize: 14,
                      ),
                    );
                  }
                }
                
                return Text(
                  'Loading...',
                  style: TextStyle(
                    color: isDarkMode ? Colors.white70 : Colors.grey.shade700,
                    fontSize: 14,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLanguageSelectionPage(ThemeData theme, bool isDarkMode) {
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 40),
                
                _buildAppLogo(theme),
                const SizedBox(height: 30),
                
                // Title
                Text(
                  'Select Language / भाषा चुनें',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: isDarkMode ? Colors.white : Colors.black87,
                    height: 1.3,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 15),
                
                // Subtitle
                Text(
                  'Choose your preferred language for the app',
                  style: TextStyle(
                    fontSize: 16,
                    color: isDarkMode ? Colors.white70 : Colors.grey.shade700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 50),
                
                // English Button
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: double.infinity,
                  margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  child: ElevatedButton(
                    onPressed: () => _selectLanguage(false),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDarkMode ? Colors.grey[900] : Colors.white,
                      foregroundColor: Colors.blue,
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                        side: const BorderSide(
                          color: Colors.blue,
                          width: 2,
                        ),
                      ),
                      elevation: 4,
                      // ✅ withOpacity को withAlpha से replace
                      shadowColor: Colors.blue.withAlpha(76), // 0.3 opacity
                    ),
                    child: Column(
                      children: [
                        Text(
                          'English',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: isDarkMode ? Colors.blue.shade300 : Colors.blue,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Continue in English',
                          style: TextStyle(
                            fontSize: 14,
                            color: isDarkMode ? Colors.blue.shade200 : Colors.blue.withAlpha(200),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                
                // Hindi Button
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: double.infinity,
                  margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  child: ElevatedButton(
                    onPressed: () => _selectLanguage(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDarkMode ? Colors.grey[900] : const Color(0xFFF5F5F5),
                      foregroundColor: const Color(0xFFE65100),
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                        side: const BorderSide(
                          color: Color(0xFFE65100),
                          width: 2,
                        ),
                      ),
                      elevation: 4,
                      // ✅ withOpacity को withAlpha से replace
                      shadowColor: const Color(0xFFE65100).withAlpha(76), // 0.3 opacity
                    ),
                    child: Column(
                      children: [
                        Text(
                          'हिंदी',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: isDarkMode ? const Color(0xFFFF8A65) : const Color(0xFFE65100),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'हिंदी में जारी रखें',
                          style: TextStyle(
                            fontSize: 14,
                            color: isDarkMode ? const Color(0xFFFFAB91) : const Color(0xFFE65100).withAlpha(200),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 30),
                
                // Skip for now
                TextButton(
                  onPressed: () async {
                    try {
                      // ✅ LanguageService का use करें
                      await _languageService.setLanguageByCode('en');
                      
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setBool('hasSeenOnboarding', true);
                      
                      if (!mounted) return;
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (context) => const HomeScreen()),
                      );
                    } catch (e) {
                      debugPrint('Error skipping language: $e');
                    }
                  },
                  child: Text(
                    'Skip for now',
                    style: TextStyle(
                      color: isDarkMode ? Colors.white70 : Colors.grey.shade600,
                      fontSize: 16,
                    ),
                  ),
                ),
                
                const SizedBox(height: 40),
                
                // Note
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: Text(
                    'You can change language anytime from settings.',
                    style: TextStyle(
                      fontSize: 14,
                      color: isDarkMode ? Colors.white60 : Colors.grey.shade600,
                      fontStyle: FontStyle.italic,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAppLogo(ThemeData theme, {bool isSmall = false}) {
    final size = isSmall ? 80.0 : 120.0;
    final iconSize = isSmall ? 40.0 : 60.0;
    
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          // ✅ withOpacity को withAlpha से replace
          colors: [
            theme.primaryColor.withAlpha(76), // 0.3 opacity
            theme.primaryColor.withAlpha(25), // 0.1 opacity
            theme.primaryColor.withAlpha(12), // 0.05 opacity
          ],
        ),
        shape: BoxShape.circle,
        border: Border.all(
          color: theme.primaryColor.withAlpha(51), // 0.2 opacity
          width: 1.5,
        ),
      ),
      child: Center(
        child: Icon(
          Icons.account_balance_wallet_rounded,
          size: iconSize,
          color: theme.primaryColor,
        ),
      ),
    );
  }
}