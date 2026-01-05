import 'package:flutter/material.dart';
import 'dart:async';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../localization/language_service.dart';
import '../services/transaction_service.dart';
import '../services/export_service.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import 'package:flutter/services.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  
  static const String appName = 'Smart Kharcha';
  static const String appVersion = '1.0.0';
  static const String developerEmail = 'agappsolutions25@gmail.com';
  static const String privacyPolicy = '''
1. Data Collection
   • This app does not collect any personal data.
   • All transaction data is stored locally on your device.

2. Internet Permission
   • Internet permission is only used for sending emails and opening web links.

3. Third Parties
   • We do not share your data with any third parties.

4. Contact
   • For questions: $developerEmail
  ''';
  
  static const String termsOfService = '''
1. Service Usage
   • This app is for personal expense tracking.
   • Commercial use requires a license.

2. Liability
   • We are not responsible for data loss.
   • Regular backups are recommended.

3. Service Changes
   • We may change the service without notice.

4. Contact
   • For questions: $developerEmail
  ''';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _SettingsAppBar(),
      body: const _SettingsBody(),
    );
  }
}

// ✅ Extracted AppBar
class _SettingsAppBar extends StatelessWidget implements PreferredSizeWidget {
  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageService>();
    
    return AppBar(
      title: Text(lang.translate('settings')),
      centerTitle: true,
    );
  }
}

// ✅ Extracted Body (FIXED: Removed unused lang variable)
class _SettingsBody extends StatelessWidget {
  const _SettingsBody();

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: const [
        // GENERAL SECTION
        _GeneralSection(),
        
        // DATA & EXPORT SECTION
        _DataExportSection(),
        
        // SUPPORT SECTION
        _SupportSection(),
        
        // APP INFO SECTION
        _AppInfoSection(),
      ],
    );
  }
}

// ✅ General Section (FIXED: withValues)
class _GeneralSection extends StatelessWidget {
  const _GeneralSection();

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageService>();
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(title: lang.translate('general')),
        ListTile(
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.1), // ✅ FIXED
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.language, color: Colors.blue.shade600),
          ),
          title: Text(
            lang.translate('language'),
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          subtitle: Text(
            lang.isHindi ? 'हिंदी' : 'English',
            style: TextStyle(color: Colors.grey.shade600),
          ),
          trailing: Switch(
            value: lang.isHindi,
            onChanged: (_) => lang.toggleLanguage(),
            activeThumbColor: Colors.blue.shade600,
            activeTrackColor: Colors.blue.shade600.withValues(alpha: 0.5), // ✅ FIXED
          ),
          focusColor: Colors.grey.withValues(alpha: 0.2), // ✅ FIXED
          hoverColor: Colors.grey.withValues(alpha: 0.1), // ✅ FIXED
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        const Divider(height: 1),
      ],
    );
  }
}

// ✅ Data Export Section
class _DataExportSection extends StatefulWidget {
  const _DataExportSection();

  @override
  State<_DataExportSection> createState() => _DataExportSectionState();
}

class _DataExportSectionState extends State<_DataExportSection> {
  int _exportProgress = 0;
  bool _isExporting = false;

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageService>();
    final txService = context.read<TransactionService>();
    final export = ExportService();
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(title: lang.translate('export_pdf')),
        
        // Export to PDF
        _ExportTile(
          icon: Icons.picture_as_pdf,
          color: Colors.red,
          title: lang.translate('export_pdf'),
          subtitle: lang.isHindi ? 'PDF रिपोर्ट डाउनलोड करें' : 'Download PDF report',
          onTap: () => _exportPDF(context, txService, export),
          isDisabled: _isExporting,
        ),
        
        // Export to Excel
        _ExportTile(
          icon: Icons.table_chart,
          color: Colors.green,
          title: lang.translate('export_excel'),
          subtitle: lang.isHindi ? 'Excel/CSV फाइल डाउनलोड करें' : 'Download Excel/CSV file',
          onTap: () => _exportExcel(context, txService, export),
          isDisabled: _isExporting,
        ),
        
        // Clear All Data
        _ExportTile(
          icon: Icons.delete_forever,
          color: Colors.red,
          title: lang.translate('clear_data'),
          subtitle: lang.isHindi 
            ? 'सभी लेन-देन स्थायी रूप से हटाएं'
            : 'Permanently delete all transactions',
          onTap: () => _confirmClearAll(context, txService),
          isDestructive: true,
          isDisabled: _isExporting,
        ),
        const Divider(height: 1),
      ],
    );
  }

  Future<void> _exportPDF(
    BuildContext context,
    TransactionService txService,
    ExportService export,
  ) async {
    final lang = context.read<LanguageService>();
    final transactions = txService.allTransactions;
    
    if (transactions.isEmpty) {
      _showSnackBar(context, lang.translate('no_data'), Colors.orange);
      return;
    }

    if (!mounted) return;
    setState(() {
      _isExporting = true;
      _exportProgress = 10;
    });

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(
                  value: _exportProgress / 100,
                  color: Colors.blue.shade600,
                ),
                const SizedBox(height: 20),
                Text(lang.isHindi ? 'PDF बन रहा है...' : 'Generating PDF...'),
                const SizedBox(height: 10),
                Text('$_exportProgress%'),
              ],
            ),
          );
        },
      ),
    );

    try {
      // Real PDF generation
      final result = await export.exportToPDFBytes(
        transactions,
        lang.translate('app_title'),
      );

      if (mounted) {
        setState(() => _exportProgress = 100);
        await Future.delayed(const Duration(milliseconds: 300));
      }

      if (context.mounted) {
        Navigator.pop(context);
        if (result != null) {
          _showExportOptions(context, result, 'pdf');
        }
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        _showSnackBar(
          context,
          lang.isHindi ? 'PDF बनाने में त्रुटि' : 'Error generating PDF',
          Colors.red,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isExporting = false;
          _exportProgress = 0;
        });
      }
    }
  }

  Future<void> _exportExcel(
    BuildContext context,
    TransactionService txService,
    ExportService export,
  ) async {
    final lang = context.read<LanguageService>();
    final transactions = txService.allTransactions;
    
    if (transactions.isEmpty) {
      _showSnackBar(context, lang.translate('no_data'), Colors.orange);
      return;
    }

    if (!mounted) return;
    setState(() {
      _isExporting = true;
      _exportProgress = 10;
    });

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(
                  value: _exportProgress / 100,
                  color: Colors.green.shade600,
                ),
                const SizedBox(height: 20),
                Text(lang.isHindi ? 'CSV बन रहा है...' : 'Generating CSV...'),
                const SizedBox(height: 10),
                Text('$_exportProgress%'),
              ],
            ),
          );
        },
      ),
    );

    try {
      // Real CSV generation
      final result = await export.exportToCSVBytes(transactions);

      if (mounted) {
        setState(() => _exportProgress = 100);
        await Future.delayed(const Duration(milliseconds: 300));
      }

      if (context.mounted) {
        Navigator.pop(context);
        if (result != null) {
          _showExportOptions(context, result, 'csv');
        }
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        _showSnackBar(
          context,
          lang.isHindi ? 'CSV बनाने में त्रुटि' : 'Error generating CSV',
          Colors.red,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isExporting = false;
          _exportProgress = 0;
        });
      }
    }
  }

  void _showExportOptions(BuildContext context, List<int> fileBytes, String fileType) {
    final lang = context.read<LanguageService>();
    final fileName = '${SettingsScreen.appName}_${fileType.toUpperCase()}_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.$fileType';
    final export = ExportService();
    final uint8List = Uint8List.fromList(fileBytes);
    
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.share, color: Colors.blue.shade600),
              title: Text(lang.isHindi ? 'शेयर करें' : 'Share'),
              subtitle: Text(lang.isHindi ? 'दूसरे ऐप्स के साथ शेयर करें' : 'Share with other apps'),
              onTap: () async {
                Navigator.pop(context);
                await export.shareFile(uint8List, fileName);
                if (context.mounted) {
                  _showSnackBar(
                    context,
                    lang.translate('export_success'),
                    Colors.green,
                  );
                }
              },
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            ListTile(
              leading: Icon(Icons.save, color: Colors.green.shade600),
              title: Text(lang.isHindi ? 'डिवाइस में सेव करें' : 'Save to Device'),
              subtitle: Text(lang.isHindi ? 'डाउनलोड फोल्डर में सेव' : 'Save to Downloads folder'),
              onTap: () async {
                Navigator.pop(context);
                final savedPath = await export.saveFileToDownloads(uint8List, fileName);
                if (savedPath != null && context.mounted) {
                  _showSnackBar(
                    context,
                    lang.isHindi ? 'फाइल सेव हो गई' : 'File saved successfully',
                    Colors.green,
                  );
                }
              },
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmClearAll(
    BuildContext context,
    TransactionService txService,
  ) async {
    final lang = context.read<LanguageService>();
    final transactionCount = txService.allTransactions.length;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(lang.translate('confirm')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(lang.translate('clear_warning')),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1), // ✅ FIXED
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning, color: Colors.red.shade600, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      lang.isHindi 
                        ? 'कुल लेन-देन: $transactionCount'
                        : 'Total Transactions: $transactionCount',
                      style: TextStyle(
                        color: Colors.red.shade800,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              lang.translate('cancel'),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(context);
              
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (context) => AlertDialog(
                  content: Row(
                    children: [
                      CircularProgressIndicator(color: Colors.red.shade600),
                      const SizedBox(width: 20),
                      Text(lang.isHindi ? 'डेटा हट रहा है...' : 'Deleting data...'),
                    ],
                  ),
                ),
              );

              await txService.clearAll();
              
              if (context.mounted) {
                Navigator.pop(context);
                _showSnackBar(
                  context,
                  lang.isHindi 
                    ? 'सभी लेन-देन हटाए गए' 
                    : 'All transactions deleted',
                  Colors.red,
                );
              }
            },
            child: Text(
              lang.translate('delete_all'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

// ✅ Support Section
class _SupportSection extends StatelessWidget {
  const _SupportSection();

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageService>();
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(title: lang.translate('support')),
        
        // Contact Us
        _SupportTile(
          icon: Icons.email,
          color: Colors.blue,
          title: lang.translate('contact_us'),
          subtitle: lang.isHindi ? 'प्रतिक्रिया या समस्या बताएं' : 'Send feedback or report issue',
          onTap: () => _contactUs(context),
        ),
        
        // Privacy Policy
        _SupportTile(
          icon: Icons.privacy_tip,
          color: Colors.purple,
          title: lang.translate('privacy_policy'),
          subtitle: lang.isHindi ? 'ऐप के अंदर देखें' : 'View in app',
          onTap: () => _showDocumentDialog(
            context, 
            lang.translate('privacy_policy'), 
            SettingsScreen.privacyPolicy,
          ),
        ),
        
        // Terms of Service
        _SupportTile(
          icon: Icons.description,
          color: Colors.orange,
          title: lang.translate('terms_of_service'),
          subtitle: lang.isHindi ? 'ऐप के अंदर देखें' : 'View in app',
          onTap: () => _showDocumentDialog(
            context, 
            lang.translate('terms_of_service'), 
            SettingsScreen.termsOfService,
          ),
        ),
        const Divider(height: 1),
      ],
    );
  }

  // ✅ FIXED: Removed unused lang parameter
  Future<void> _contactUs(BuildContext context) async {
    try {
      final subject = Uri.encodeComponent('${SettingsScreen.appName} - Feedback/Issue');
      final body = Uri.encodeComponent('''
App Version: ${SettingsScreen.appVersion}
Platform: ${Platform.isAndroid ? 'Android' : 'iOS'}

Type: [Bug/Feedback/Suggestion/Other]

Description:


''');
      
      final uri = Uri.parse('mailto:${SettingsScreen.developerEmail}?subject=$subject&body=$body');
      
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        await _copyToClipboard(context, SettingsScreen.developerEmail);
      }
    } catch (e) {
      await _copyToClipboard(context, SettingsScreen.developerEmail);
    }
  }

  Future<void> _copyToClipboard(BuildContext context, String text) async {
    final lang = context.read<LanguageService>();
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      _showSnackBar(
        context,
        lang.isHindi ? 'ईमेल कॉपी हो गया' : 'Email copied to clipboard',
        Colors.blue,
      );
    }
  }

  void _showDocumentDialog(BuildContext context, String title, String content) {
    final lang = context.read<LanguageService>();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Text(content),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(lang.translate('ok')),
          ),
        ],
      ),
    );
  }
}

// ✅ App Info Section
class _AppInfoSection extends StatelessWidget {
  const _AppInfoSection();

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageService>();
    
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 30),
      child: Column(
        children: [
          Text(
            SettingsScreen.appName,
            style: TextStyle(
              color: Colors.grey.shade700,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          
          Text(
            '${lang.isHindi ? 'संस्करण' : 'Version'} ${SettingsScreen.appVersion}',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 12),
          
          Text(
            '© ${DateTime.now().year} ${SettingsScreen.appName}',
            style: TextStyle(
              color: Colors.grey.shade500,
              fontSize: 12,
            ),
          ),
          
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => _showAboutDialog(context),
            child: Text(
              lang.isHindi ? 'ऐप के बारे में' : 'About App',
              style: TextStyle(
                color: Colors.blue.shade600,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    final lang = context.read<LanguageService>();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(lang.isHindi ? 'ऐप के बारे में' : 'About App'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              SettingsScreen.appName,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.blue.shade600,
              ),
            ),
            const SizedBox(height: 12),
            Text('${lang.isHindi ? 'संस्करण' : 'Version'}: ${SettingsScreen.appVersion}'),
            const SizedBox(height: 8),
            Text(
              lang.isHindi 
                ? 'सभी खर्चों को ट्रैक करने के लिए सरल और आसान ऐप।'
                : 'A simple and easy app to track all your expenses.'
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(lang.translate('ok')),
          ),
        ],
      ),
    );
  }
}

// ✅ Helper Widgets (FIXED: withValues)
class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 25, 20, 12),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6), // ✅ FIXED
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

class _ExportTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool isDestructive;
  final bool isDisabled;

  const _ExportTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isDestructive = false,
    this.isDisabled = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1), // ✅ FIXED
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w500,
          color: isDestructive ? Colors.red : null,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: Colors.grey.shade600),
      ),
      onTap: isDisabled ? null : onTap,
      enabled: !isDisabled,
      focusColor: Colors.grey.withValues(alpha: 0.2), // ✅ FIXED
      hoverColor: Colors.grey.withValues(alpha: 0.1), // ✅ FIXED
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }
}

class _SupportTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SupportTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1), // ✅ FIXED
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color),
      ),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w500),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
      ),
      onTap: onTap,
      focusColor: Colors.grey.withValues(alpha: 0.2), // ✅ FIXED
      hoverColor: Colors.grey.withValues(alpha: 0.1), // ✅ FIXED
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }
}

// ✅ Helper Function for SnackBar
void _showSnackBar(BuildContext context, String message, Color color) {
  if (!context.mounted) return;
  
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: color,
      duration: const Duration(seconds: 2),
      behavior: SnackBarBehavior.floating,
    ),
  );
}