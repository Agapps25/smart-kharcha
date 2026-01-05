import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../models/transaction.dart';

class ExportService {
  // Constants for limits and configurations
  static const _kMaxPdfTransactions = 500;
  static const _kMaxCsvTransactions = 1000;
  static const _kMaxShareFileSize = 10 * 1024 * 1024; // 10MB
  static const _kMaxSaveFileSize = 50 * 1024 * 1024; // 50MB
  static const _kMaxPdfFileSize = 10 * 1024 * 1024; // 10MB
  static const _kMaxCsvFileSize = 5 * 1024 * 1024; // 5MB

  // Formatting for different export types
  final NumberFormat _pdfCurrency =
      NumberFormat.currency(locale: 'en_IN', symbol: 'Rs. ', decimalDigits: 2);
  final NumberFormat _csvNumber =
      NumberFormat('#0.00', 'en_IN');
  
  // Date formats with consistency
  final DateFormat _pdfDateFormat = DateFormat('dd MMM yyyy');
  final DateFormat _csvDateFormat = DateFormat('yyyy-MM-dd');
  final DateFormat _fullDateTimeFormat = DateFormat('dd MMM yyyy, HH:mm');

  // ================= ENHANCED PDF EXPORT =================
  Future<Uint8List?> exportToPDFBytes(
    List<TransactionModel> transactions,
    String title, {
    void Function(double progress)? onProgress,
  }) async {
    if (transactions.isEmpty) {
      throw Exception('No transactions to export');
    }

    // ✅ Validate input data
    _validateTransactions(transactions);

    // ✅ Size validation
    if (transactions.length > _kMaxPdfTransactions) {
      throw Exception(
        'Too many transactions for PDF export (${transactions.length} > $_kMaxPdfTransactions). '
        'Please filter your data or export as CSV instead.'
      );
    }

    try {
      onProgress?.call(0.1);
      await Future.delayed(Duration.zero);

      // ✅ Sort and prepare data
      final sorted = List<TransactionModel>.from(transactions)
        ..sort((a, b) => b.date.compareTo(a.date));
      
      onProgress?.call(0.3);
      await Future.delayed(Duration.zero);

      // Calculate totals
      final incomeTotal = sorted
          .where((t) => t.type == TransactionType.income)
          .fold(0.0, (s, t) => s + t.amount);

      final expenseTotal = sorted
          .where((t) => t.type == TransactionType.expense)
          .fold(0.0, (s, t) => s + t.amount);

      final netBalance = incomeTotal - expenseTotal;

      onProgress?.call(0.5);
      await Future.delayed(Duration.zero);

      // Build PDF document
      final pdf = pw.Document();
      
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          build: (_) => [
            _buildHeader(title),
            pw.SizedBox(height: 24),
            _buildSummary(incomeTotal, expenseTotal, netBalance),
            pw.SizedBox(height: 24),
            _buildTransactionTable(sorted),
          ],
        ),
      );

      onProgress?.call(0.8);
      await Future.delayed(Duration.zero);

      // Generate bytes
      final bytes = await pdf.save();
      
      onProgress?.call(0.9);
      await Future.delayed(Duration.zero);

      // ✅ FILE SIZE VALIDATION
      if (bytes.length > _kMaxPdfFileSize) {
        final sizeInMB = bytes.length / (1024 * 1024);
        throw Exception(
          'PDF file too large (${sizeInMB.toStringAsFixed(2)}MB > ${_kMaxPdfFileSize ~/ (1024 * 1024)}MB). '
          'Please export fewer transactions.'
        );
      }

      onProgress?.call(1.0);
      return bytes;
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('PDF Export Error: $e');
        debugPrint('$st');
      }
      rethrow;
    }
  }

  // ================= ENHANCED CSV EXPORT =================
  Future<Uint8List?> exportToCSVBytes(
    List<TransactionModel> transactions, {
    void Function(double progress)? onProgress,
  }) async {
    if (transactions.isEmpty) {
      throw Exception('No transactions to export');
    }

    // ✅ Validate input data
    _validateTransactions(transactions);

    // ✅ Size validation
    if (transactions.length > _kMaxCsvTransactions) {
      throw Exception(
        'Too many transactions for CSV export (${transactions.length} > $_kMaxCsvTransactions). '
        'Please filter your data.'
      );
    }

    try {
      onProgress?.call(0.1);
      await Future.delayed(Duration.zero);

      // ✅ Sort data
      final sorted = List<TransactionModel>.from(transactions)
        ..sort((a, b) => b.date.compareTo(a.date));
      
      onProgress?.call(0.3);
      await Future.delayed(Duration.zero);

      // Use compute for heavy operations to avoid blocking UI
      if (sorted.length > 100) {
        final bytes = await compute(_generateCSVInIsolate, sorted);
        
        // ✅ Add file size validation for isolate path
        if (bytes.length > _kMaxCsvFileSize) {
          final sizeInMB = bytes.length / (1024 * 1024);
          throw Exception(
            'CSV file too large (${sizeInMB.toStringAsFixed(2)}MB > ${_kMaxCsvFileSize ~/ (1024 * 1024)}MB). '
            'Please export fewer transactions.'
          );
        }
        
        onProgress?.call(1.0);
        return bytes;
      } else {
        final bytes = _generateCSV(sorted);
        onProgress?.call(1.0);
        return bytes;
      }
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('CSV Export Error: $e');
        debugPrint('$st');
      }
      rethrow;
    }
  }

  // Static method for isolate
  static Uint8List _generateCSVInIsolate(List<TransactionModel> transactions) {
    final csv = StringBuffer();
    
    // Header
    csv.writeln('Date,Title,Type,Category,Amount,Payment Method,Description');
    
    // Data rows
    for (final t in transactions) {
      csv.writeln([
        DateFormat('yyyy-MM-dd').format(t.date),
        _escapeCsvForIsolate(t.title),
        t.type.name,
        t.category.name,
        NumberFormat('#0.00', 'en_IN').format(t.amount),
        t.paymentMethod.name,
        _escapeCsvForIsolate(t.description ?? ''),
      ].join(','));
    }
    
    return Uint8List.fromList(csv.toString().codeUnits);
  }

  // CSV generation without isolate
  Uint8List _generateCSV(List<TransactionModel> transactions) {
    final csv = StringBuffer();
    
    // Header
    csv.writeln('Date,Title,Type,Category,Amount,Payment Method,Description');
    
    // Data rows
    for (int i = 0; i < transactions.length; i++) {
      final t = transactions[i];
      csv.writeln([
        _csvDateFormat.format(t.date),
        _escapeCsv(t.title),
        t.type.name,
        t.category.name,
        _csvNumber.format(t.amount),
        t.paymentMethod.name,
        _escapeCsv(t.description ?? ''),
      ].join(','));
    }
    
    final bytes = Uint8List.fromList(csv.toString().codeUnits);
    
    // ✅ FILE SIZE VALIDATION
    if (bytes.length > _kMaxCsvFileSize) {
      final sizeInMB = bytes.length / (1024 * 1024);
      throw Exception(
        'CSV file too large (${sizeInMB.toStringAsFixed(2)}MB > ${_kMaxCsvFileSize ~/ (1024 * 1024)}MB). '
        'Please export fewer transactions.'
      );
    }
    
    return bytes;
  }

  // ================= ENHANCED SHARE WITH SIZE CHECK =================
  Future<void> shareFile(
    dynamic bytesParam, 
    String fileName, {
    String? subject,
  }) async {
    try {
      // ✅ Validate file extension
      if (!fileName.endsWith('.pdf') && !fileName.endsWith('.csv')) {
        throw Exception('Invalid file name. Must end with .pdf or .csv');
      }
      
      // ✅ Handle both Uint8List and Future<Uint8List>
      final Uint8List bytes;
      if (bytesParam is Future<Uint8List>) {
        bytes = await bytesParam;
      } else if (bytesParam is Uint8List) {
        bytes = bytesParam;
      } else {
        throw ArgumentError('bytesParam must be Uint8List or Future<Uint8List>');
      }
      
      // ✅ FILE SIZE LIMIT FOR SHARING
      if (bytes.length > _kMaxShareFileSize) {
        final sizeInMB = bytes.length / (1024 * 1024);
        throw Exception(
          'File too large for sharing (${sizeInMB.toStringAsFixed(2)}MB). '
          'Maximum size is ${_kMaxShareFileSize ~/ (1024 * 1024)}MB. '
          'Please save to device instead or export fewer transactions.'
        );
      }
      
      // Create temporary file
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$fileName');
      await file.writeAsBytes(bytes, flush: true);

      // Share file
      await Share.shareXFiles(
        [XFile(file.path, name: fileName, mimeType: _getMimeType(fileName))],
        subject: subject ?? 'Expense Report',
        sharePositionOrigin: null,
      );
      
      // Clean up after delay
      await _cleanupTempFile(file);
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('Share Error: $e');
        debugPrint('$st');
      }
      rethrow;
    }
  }

  // ================= ENHANCED SAVE (PLATFORM SPECIFIC) =================
  Future<String?> saveFileToDownloads(
    dynamic bytesParam, 
    String fileName,
  ) async {
    try {
      // ✅ Validate file extension
      if (!fileName.endsWith('.pdf') && !fileName.endsWith('.csv')) {
        throw Exception('Invalid file name. Must end with .pdf or .csv');
      }
      
      // ✅ Handle both Uint8List and Future<Uint8List>
      final Uint8List bytes;
      if (bytesParam is Future<Uint8List>) {
        bytes = await bytesParam;
      } else if (bytesParam is Uint8List) {
        bytes = bytesParam;
      } else {
        throw ArgumentError('bytesParam must be Uint8List or Future<Uint8List>');
      }
      
      // ✅ FILE SIZE LIMIT FOR SAVING
      if (bytes.length > _kMaxSaveFileSize) {
        final sizeInMB = bytes.length / (1024 * 1024);
        throw Exception(
          'File too large (${sizeInMB.toStringAsFixed(2)}MB). '
          'Maximum size is ${_kMaxSaveFileSize ~/ (1024 * 1024)}MB. '
          'Please export fewer transactions.'
        );
      }
      
      // Platform-specific directory handling
      Directory? targetDirectory;
      
      if (Platform.isAndroid) {
        // ✅ Android Scoped Storage compatible path
        targetDirectory = Directory('/storage/emulated/0/Download');
        if (!await targetDirectory.exists()) {
          // Fallback to application documents if Download folder doesn't exist
          targetDirectory = await getApplicationDocumentsDirectory();
        }
      } else if (Platform.isIOS) {
        // iOS uses documents directory
        targetDirectory = await getApplicationDocumentsDirectory();
      } else {
        // Fallback for other platforms
        targetDirectory = await getApplicationDocumentsDirectory();
      }
      
      // Create file
      final file = File('${targetDirectory.path}/$fileName');
      await file.writeAsBytes(bytes, flush: true);
      
      final fileSize = bytes.length;
      if (kDebugMode) {
        debugPrint('✅ File saved: ${file.path}, Size: $fileSize bytes');
      }
      
      return file.path;
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('Save Error: $e');
        debugPrint('$st');
      }
      rethrow;
    }
  }

  // ================= PRIVATE HELPERS =================
  String _escapeCsv(String value) {
    if (value.isEmpty) return '';
    
    // ✅ Prevent CSV injection attacks
    final dangerousPrefixes = ['=', '+', '-', '@', '\t', '\r', '\n'];
    final needsEscaping = dangerousPrefixes.any(value.startsWith) ||
        value.contains(',') ||
        value.contains('"') ||
        value.contains('\r') ||
        value.contains('\n');
    
    if (!needsEscaping) return value;
    
    // Escape special characters
    final safe = value
        .replaceAll('"', '""')
        .replaceAll('\r', '')
        .replaceAll('\n', ' ');
    
    return '"$safe"';
  }

  // Static version for isolate
  static String _escapeCsvForIsolate(String value) {
    if (value.isEmpty) return '';
    
    final dangerousPrefixes = ['=', '+', '-', '@', '\t', '\r', '\n'];
    final needsEscaping = dangerousPrefixes.any(value.startsWith) ||
        value.contains(',') ||
        value.contains('"') ||
        value.contains('\r') ||
        value.contains('\n');
    
    if (!needsEscaping) return value;
    
    final safe = value
        .replaceAll('"', '""')
        .replaceAll('\r', '')
        .replaceAll('\n', ' ');
    
    return '"$safe"';
  }

  // ✅ ADDED: Missing currency formatting method
  String _formatCurrencyForPDF(double amount) {
    return _pdfCurrency.format(amount);
  }

  void _validateTransactions(List<TransactionModel> transactions) {
    for (final t in transactions) {
      if (t.amount.isNaN || t.amount.isInfinite) {
        throw Exception('Invalid transaction amount found in: ${t.title}');
      }
      
      if (t.date.year < 2000 || t.date.year > 2100) {
        throw Exception('Invalid transaction date found in: ${t.title}');
      }
      
      if (t.title.trim().isEmpty) {
        throw Exception('Transaction title cannot be empty');
      }
    }
  }

  Future<void> _cleanupTempFile(File file) async {
    try {
      await Future.delayed(const Duration(seconds: 5));
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Ignore cleanup errors
    }
  }

  String _getMimeType(String fileName) {
    if (fileName.endsWith('.pdf')) return 'application/pdf';
    if (fileName.endsWith('.csv')) return 'text/csv';
    return 'application/octet-stream';
  }

  // ================= PDF WIDGET BUILDERS =================
  pw.Widget _buildHeader(String title) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'Smart Kharcha',
              style: pw.TextStyle(
                fontSize: 22,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              title,
              style: const pw.TextStyle(
                fontSize: 16,
                color: PdfColors.grey600,
              ),
            ),
          ],
        ),
        pw.Text(
          _fullDateTimeFormat.format(DateTime.now()),
          style: const pw.TextStyle(fontSize: 10),
        ),
      ],
    );
  }

  pw.Widget _buildSummary(double income, double expense, double balance) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
        children: [
          _buildSummaryItem('Income', income, true),
          _buildSummaryItem('Expense', expense, false),
          _buildSummaryItem('Balance', balance, balance >= 0),
        ],
      ),
    );
  }

  pw.Widget _buildSummaryItem(String label, double amount, bool isPositive) {
    return pw.Column(
      children: [
        pw.Text(
          label,
          style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey600),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          _formatCurrencyForPDF(amount),
          style: pw.TextStyle(
            fontSize: 16,
            fontWeight: pw.FontWeight.bold,
            color: isPositive ? PdfColors.green700 : PdfColors.red700,
          ),
        ),
      ],
    );
  }

  pw.Widget _buildTransactionTable(List<TransactionModel> transactions) {
    final limitedTransactions = transactions.take(_kMaxPdfTransactions).toList();
    
    return pw.Column(
      children: [
        // Table header
        pw.Row(
          children: [
            _buildTableHeader('Date', 1.5),
            _buildTableHeader('Title', 3),
            _buildTableHeader('Type', 1),
            _buildTableHeader('Category', 1.5),
            _buildTableHeader('Amount', 1.5),
          ],
        ),
        pw.Divider(),
        
        // Table rows
        ...limitedTransactions.map(
          (t) => pw.Container(
            padding: const pw.EdgeInsets.symmetric(vertical: 6),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(color: PdfColors.grey200),
              ),
            ),
            child: pw.Row(
              children: [
                _buildTableCell(_pdfDateFormat.format(t.date), 1.5),
                _buildTableCell(t.title, 3),
                _buildTableCell(t.type.name.toUpperCase(), 1),
                _buildTableCell(t.category.name.toUpperCase(), 1.5),
                _buildTableCell(
                  '${t.type == TransactionType.income ? '+' : '-'} ${_formatCurrencyForPDF(t.amount)}',
                  1.5,
                  color: t.type == TransactionType.income
                      ? PdfColors.green700
                      : PdfColors.red700,
                ),
              ],
            ),
          ),
        ),
        
        // Transaction count info
        if (transactions.length > _kMaxPdfTransactions)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 20),
            child: pw.Text(
              'Note: Limited to first $_kMaxPdfTransactions transactions out of ${transactions.length} for better performance.',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
            ),
          ),
        
        pw.SizedBox(height: 20),
        pw.Divider(),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Total Transactions: ${transactions.length}',
              style: const pw.TextStyle(fontSize: 10),
            ),
            pw.Text(
              'Exported on: ${_pdfDateFormat.format(DateTime.now())}',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
            ),
          ],
        ),
      ],
    );
  }

  pw.Widget _buildTableHeader(String text, double flex) {
    return pw.Expanded(
      flex: (flex * 10).toInt(),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 10,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.grey600,
        ),
      ),
    );
  }

  pw.Widget _buildTableCell(String text, double flex, {PdfColor? color}) {
    return pw.Expanded(
      flex: (flex * 10).toInt(),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 10,
          color: color ?? PdfColors.black,
        ),
      ),
    );
  }

  // ================= TESTABLE METHODS =================
  @visibleForTesting
  String formatCurrencyForPDF(double amount) {
    return _pdfCurrency.format(amount);
  }

  @visibleForTesting
  String formatCurrencyForCSV(double amount) {
    return _csvNumber.format(amount);
  }

  @visibleForTesting
  String formatDateForPDF(DateTime date) {
    return _pdfDateFormat.format(date);
  }

  @visibleForTesting
  String formatDateForCSV(DateTime date) {
    return _csvDateFormat.format(date);
  }

  @visibleForTesting
  String escapeCsvForTest(String value) {
    return _escapeCsv(value);
  }
}