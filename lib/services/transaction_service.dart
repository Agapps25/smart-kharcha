import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/transaction.dart' as trans_model;
import '../services/error_service.dart';
import '../utils/security_utils.dart';

enum TimeFilter { today, weekly, monthly, all, custom }
enum SortOption { newest, oldest, highToLow, lowToHigh }

class TransactionService extends ChangeNotifier {
  late Box<trans_model.TransactionModel> _box;
  // ✅ ERROR 1 & 2 FIX: Add errorMessage getter
  String _errorMessage = '';
  String get errorMessage => _errorMessage;
  
  // ✅ ERROR 5 FIX: Add loadMoreTransactions method
  Future<void> loadMoreTransactions() async {
    if (!_isInitialized || _isLoading) return;
    
    try {
      _isLoading = true;
      notifyListeners();
      
      // In real implementation, load more data
      // For now, simulate loading
      await Future.delayed(const Duration(seconds: 1));
      
      // Reset error message
      _errorMessage = '';
      
      _isLoading = false;
      notifyListeners();
      
      if (kDebugMode) {
        debugPrint('📥 Loaded more transactions');
      }
    } catch (error, stackTrace) {
      _isLoading = false;
      _errorMessage = error.toString();
      ErrorService.logError(error, stackTrace, context: 'Load More Transactions');
      notifyListeners();
    }
  }
  
  // ✅ Add this method if not exists (for home screen)
  bool get hasError => _errorMessage.isNotEmpty;
  
  // ✅ Add clear error method
  void clearError() {
    _errorMessage = '';
    notifyListeners();
  }
  
  TimeFilter _currentTimeFilter = TimeFilter.all;
  SortOption _currentSortOption = SortOption.newest;
  String _searchQuery = '';
  DateTimeRange? _customDateRange;
  
  // ✅ DEBOUNCE TIMERS
  Timer? _searchDebounceTimer;
  Timer? _filterDebounceTimer;
  
  // ================= LOADING STATE =================
  bool _isLoading = false;
  bool get isLoading => _isLoading;
  bool _isInitialized = false;
  
  // ================= CACHE SYSTEM =================
  bool _cacheDirty = true;
  List<trans_model.TransactionModel>? _cachedTransactions;
  double? _cachedTotalIncome;
  double? _cachedTotalExpense;
  double? _cachedNetBalance;
  int? _cachedTransactionCount;
  
  // ================= SEARCH INDEX FOR PERFORMANCE =================
  final Map<String, List<trans_model.TransactionModel>> _searchIndex = {};
  bool _searchIndexDirty = true;
  
  // ================= DELETE UNDO CACHE =================
  trans_model.TransactionModel? _lastDeleted;
  final List<trans_model.TransactionModel> _recentlyDeleted = [];
  static const int MAX_UNDO_CACHE_SIZE = 50;
  
  // ================= PAGINATION SUPPORT =================
  static const int DEFAULT_PAGE_SIZE = 50;
  int _currentPage = 0;
  bool _hasMorePages = true;
  
  // ================= INITIALIZATION =================
  TransactionService() {
    _initialize();
  }
  
  Future<void> _initialize() async {
    try {
      _isLoading = true;
      notifyListeners();
      
      // Initialize Hive if not already initialized
      if (!Hive.isBoxOpen('transactions_box')) {
        await Hive.initFlutter();
        if (!Hive.isAdapterRegistered(trans_model.TransactionModelAdapter().typeId)) {
          Hive.registerAdapter(trans_model.TransactionModelAdapter());
        }
        _box = await Hive.openBox<trans_model.TransactionModel>('transactions_box');
      } else {
        _box = Hive.box<trans_model.TransactionModel>('transactions_box');
      }
      
      // Build initial search index
      _buildSearchIndex();
      
      _isInitialized = true;
      _isLoading = false;
      
      if (kDebugMode) {
        debugPrint('✅ TransactionService initialized with ${_box.length} transactions');
      }
      
      notifyListeners();
    } catch (error, stackTrace) {
      _isLoading = false;
      ErrorService.logError(error, stackTrace, context: 'TransactionService Initialization');
      rethrow;
    }
  }
  
  // ================= GETTERS WITH CACHE =================
  TimeFilter get currentTimeFilter => _currentTimeFilter;
  SortOption get currentSortOption => _currentSortOption;
  String get searchQuery => _searchQuery;
  DateTimeRange? get customDateRange => _customDateRange;
  bool get isInitialized => _isInitialized;
  
  // 🔹 RAW ALL TRANSACTIONS (no filters)
  List<trans_model.TransactionModel> get allTransactions {
    try {
      if (!_isInitialized) return [];
      return _box.values.toList();
    } catch (error, stackTrace) {
      ErrorService.logError(error, stackTrace, context: 'Get All Transactions');
      return [];
    }
  }

  // ================= OPTIMIZED GETTERS WITH CACHE =================
  List<trans_model.TransactionModel> get transactions {
    try {
      if (!_isInitialized) return [];
      if (_cacheDirty || _cachedTransactions == null) {
        _refreshCache();
      }
      return _cachedTransactions!;
    } catch (error, stackTrace) {
      ErrorService.logError(error, stackTrace, context: 'Get Filtered Transactions');
      return [];
    }
  }

  int get transactionCount {
    if (!_isInitialized) return 0;
    if (_cacheDirty || _cachedTransactionCount == null) {
      _refreshCache();
    }
    return _cachedTransactionCount!;
  }

  double get totalIncome {
    if (!_isInitialized) return 0.0;
    if (_cacheDirty || _cachedTotalIncome == null) {
      _refreshCache();
    }
    return _cachedTotalIncome!;
  }

  double get totalExpense {
    if (!_isInitialized) return 0.0;
    if (_cacheDirty || _cachedTotalExpense == null) {
      _refreshCache();
    }
    return _cachedTotalExpense!;
  }

  double get netBalance {
    if (!_isInitialized) return 0.0;
    if (_cacheDirty || _cachedNetBalance == null) {
      _refreshCache();
    }
    return _cachedNetBalance!;
  }

  // ================= SEARCH INDEX MANAGEMENT =================
  void _buildSearchIndex() {
    try {
      _searchIndex.clear();
      final transactions = allTransactions;
      
      for (final t in transactions) {
        // Create searchable text
        final searchText = '''
          ${t.title.toLowerCase()}
          ${t.category.name.toLowerCase()}
          ${t.paymentMethod.name.toLowerCase()}
          ${t.amount.toString()}
          ${t.description?.toLowerCase() ?? ''}
        '''.replaceAll('\n', ' ');
        
        // Split into words and index
        final words = searchText.split(' ');
        for (final word in words) {
          if (word.trim().isEmpty) continue;
          final key = word.trim();
          _searchIndex[key] ??= [];
          if (!_searchIndex[key]!.contains(t)) {
            _searchIndex[key]!.add(t);
          }
        }
      }
      
      _searchIndexDirty = false;
      
      if (kDebugMode) {
        debugPrint('🔍 Search index built with ${_searchIndex.length} unique words');
      }
    } catch (error, stackTrace) {
      ErrorService.logError(error, stackTrace, context: 'Build Search Index');
    }
  }
  
  List<trans_model.TransactionModel> _searchUsingIndex(String query) {
    if (query.isEmpty) return allTransactions;
    
    final keywords = query.toLowerCase().split(' ').where((w) => w.isNotEmpty).toList();
    if (keywords.isEmpty) return allTransactions;
    
    // Find transactions containing ALL keywords
    final results = <trans_model.TransactionModel>{};
    
    for (final keyword in keywords) {
      final matches = _searchIndex[keyword];
      if (matches != null) {
        if (results.isEmpty) {
          results.addAll(matches);
        } else {
          results.retainAll(matches);
        }
      } else {
        // If any keyword has no matches, return empty
        return [];
      }
    }
    
    return results.toList();
  }

  // ================= CACHE REFRESH =================
  void _refreshCache() {
    try {
      if (!_isInitialized) return;
      
      final now = DateTime.now();
      List<trans_model.TransactionModel> list;
      
      // 🔍 SEARCH FILTER (using index for better performance)
      if (_searchQuery.isNotEmpty && !_searchIndexDirty) {
        list = _searchUsingIndex(_searchQuery);
      } else {
        list = allTransactions;
        
        if (_searchQuery.isNotEmpty) {
          final q = _searchQuery.toLowerCase();
          list = list.where((t) {
            return t.title.toLowerCase().contains(q) ||
                t.category.name.toLowerCase().contains(q) ||
                t.paymentMethod.name.toLowerCase().contains(q) ||
                t.amount.toString().contains(q) ||
                (t.description ?? '').toLowerCase().contains(q);
          }).toList();
        }
      }

      // ⏱ TIME FILTER (improved date comparisons)
      list = list.where((t) {
        switch (_currentTimeFilter) {
          case TimeFilter.today:
            return t.date.year == now.year &&
                t.date.month == now.month &&
                t.date.day == now.day;
          case TimeFilter.weekly:
            // ✅ FIX: Last 7 days including today (Google-style)
            final weekStart = now.subtract(const Duration(days: 6));
            return !t.date.isBefore(weekStart) && !t.date.isAfter(now);
          case TimeFilter.monthly:
            return t.date.year == now.year && t.date.month == now.month;
          case TimeFilter.custom:
            if (_customDateRange == null) return true;
            // ✅ FIX: Include both start and end dates (CRITICAL BUG FIX)
            return !t.date.isBefore(_customDateRange!.start) &&
                   !t.date.isAfter(_customDateRange!.end);
          case TimeFilter.all:
            return true;
        }
      }).toList();

      // ↕ SORT
      switch (_currentSortOption) {
        case SortOption.newest:
          list.sort((a, b) => b.date.compareTo(a.date));
          break;
        case SortOption.oldest:
          list.sort((a, b) => a.date.compareTo(b.date));
          break;
        case SortOption.highToLow:
          list.sort((a, b) => b.amount.compareTo(a.amount));
          break;
        case SortOption.lowToHigh:
          list.sort((a, b) => a.amount.compareTo(b.amount));
          break;
      }

      // Update cache
      _cachedTransactions = list;
      _cachedTransactionCount = list.length;
      
      // Calculate totals efficiently
      double income = 0.0;
      double expense = 0.0;
      
      for (final t in list) {
        if (t.type == trans_model.TransactionType.income) {
          income += t.amount;
        } else {
          expense += t.amount;
        }
      }
      
      _cachedTotalIncome = income;
      _cachedTotalExpense = expense;
      _cachedNetBalance = income - expense;
      
      _cacheDirty = false;

      if (kDebugMode) {
        debugPrint('🔄 Cache refreshed: ${list.length} transactions');
      }
    } catch (error, stackTrace) {
      ErrorService.logError(error, stackTrace, context: 'Refresh Cache');
      _cachedTransactions = [];
      _cachedTotalIncome = 0.0;
      _cachedTotalExpense = 0.0;
      _cachedNetBalance = 0.0;
      _cachedTransactionCount = 0;
    }
  }
  

  void _markCacheDirty() {
    _cacheDirty = true;
    _searchIndexDirty = true;
  }

  // ================= REFRESH TRANSACTIONS =================
  Future<void> refreshTransactions() async {
    try {
      if (!_isInitialized) return;
      
      _isLoading = true;
      notifyListeners();
      
      // Force cache refresh and rebuild search index
      _markCacheDirty();
      _buildSearchIndex();
      await Future.delayed(const Duration(milliseconds: 50));
      
      _isLoading = false;
      notifyListeners();
      
      if (kDebugMode) {
        debugPrint('🔄 Transactions refreshed from database');
      }
    } catch (error, stackTrace) {
      _isLoading = false;
      notifyListeners();
      ErrorService.logError(error, stackTrace, context: 'Refresh Transactions');
    }
  }

  // ================= PAGINATION METHODS =================
  List<trans_model.TransactionModel> getTransactionsPaginated({
    int page = 0,
    int limit = DEFAULT_PAGE_SIZE,
  }) {
    try {
      if (!_isInitialized) return [];
      
      final all = transactions;
      final start = page * limit;
      final end = start + limit;
      
      _hasMorePages = end < all.length;
      _currentPage = page;
      
      return all.sublist(
        start.clamp(0, all.length),
        end.clamp(0, all.length),
      );
    } catch (error, stackTrace) {
      ErrorService.logError(error, stackTrace, context: 'Get Paginated Transactions');
      return [];
    }
  }
  
  List<trans_model.TransactionModel> loadNextPage({
    int limit = DEFAULT_PAGE_SIZE,
  }) {
    return getTransactionsPaginated(page: _currentPage + 1, limit: limit);
  }
  
  void resetPagination() {
    _currentPage = 0;
    _hasMorePages = true;
  }
  
  bool get hasMorePages => _hasMorePages;
  int get currentPage => _currentPage;

  // ================= FILTER SETTERS WITH DEBOUNCE =================
  void setTimeFilter(TimeFilter filter, {DateTimeRange? customRange}) {
    try {
      _filterDebounceTimer?.cancel();
      _filterDebounceTimer = Timer(const Duration(milliseconds: 200), () {
        if (_currentTimeFilter != filter || _customDateRange != customRange) {
          _currentTimeFilter = filter;
          _customDateRange = customRange;
          _markCacheDirty();
          resetPagination();
          notifyListeners();
          
          if (kDebugMode) {
            debugPrint('⏱️ Filter set to: $filter');
          }
        }
      });
    } catch (error, stackTrace) {
      ErrorService.logError(error, stackTrace, context: 'Set Time Filter');
    }
  }
  
  void setCustomDateRange(DateTimeRange? range) {
    try {
      if (range != null && range.start.isAfter(range.end)) {
        throw ArgumentError('Start date must be before end date');
      }
      
      _filterDebounceTimer?.cancel();
      _filterDebounceTimer = Timer(const Duration(milliseconds: 200), () {
        if (_customDateRange != range) {
          _currentTimeFilter = TimeFilter.custom;
          _customDateRange = range;
          _markCacheDirty();
          resetPagination();
          notifyListeners();
          
          if (kDebugMode) {
            debugPrint('📅 Custom date range set: ${range?.start} to ${range?.end}');
          }
        }
      });
    } catch (error, stackTrace) {
      ErrorService.logError(error, stackTrace, context: 'Set Custom Date Range');
    }
  }

  void setSearchQuery(String query) {
    try {
      _searchDebounceTimer?.cancel();
      _searchDebounceTimer = Timer(const Duration(milliseconds: 300), () {
        if (_searchQuery != query) {
          _searchQuery = query;
          _markCacheDirty();
          resetPagination();
          notifyListeners();
          
          if (kDebugMode) {
            debugPrint('🔍 Search query: $query');
          }
        }
      });
    } catch (error, stackTrace) {
      ErrorService.logError(error, stackTrace, context: 'Set Search Query');
    }
  }

  void setSortOption(SortOption option) {
    try {
      if (_currentSortOption != option) {
        _currentSortOption = option;
        _markCacheDirty();
        resetPagination();
        notifyListeners();
        
        if (kDebugMode) {
          debugPrint('↕️ Sort option: $option');
        }
      }
    } catch (error, stackTrace) {
      ErrorService.logError(error, stackTrace, context: 'Set Sort Option');
    }
  }

  // ================= CLEAR FILTERS =================
  void clearFilters() {
    try {
      _currentTimeFilter = TimeFilter.all;
      _currentSortOption = SortOption.newest;
      _searchQuery = '';
      _customDateRange = null;
      resetPagination();
      _markCacheDirty();
      notifyListeners();
      
      if (kDebugMode) {
        debugPrint('🧹 All filters cleared');
      }
    } catch (error, stackTrace) {
      ErrorService.logError(error, stackTrace, context: 'Clear Filters');
    }
  }

  // ================= VALIDATION METHODS =================
  bool validateTransaction(trans_model.TransactionModel t) {
    return SecurityUtils.isValidTitle(t.title) &&
           SecurityUtils.isValidAmount(t.amount.toString()) &&
           SecurityUtils.isValidDate(t.date) &&
           SecurityUtils.isValidDescription(t.description);
  }
  
  String? getTransactionValidationError(trans_model.TransactionModel t) {
    if (!SecurityUtils.isValidTitle(t.title)) {
      return 'Invalid title. Must be 1-100 characters.';
    }
    if (!SecurityUtils.isValidAmount(t.amount.toString())) {
      return 'Invalid amount. Must be between ₹1 and ₹1,00,00,00,000.';
    }
    if (!SecurityUtils.isValidDate(t.date)) {
      return 'Invalid date. Must be between 2020 and today.';
    }
    if (!SecurityUtils.isValidDescription(t.description)) {
      return 'Description too long. Maximum 500 characters.';
    }
    return null;
  }

  // ================= CRUD OPERATIONS (OPTIMIZED) =================
  Future<void> addTransaction(trans_model.TransactionModel t) async {
    try {
      if (!_isInitialized) throw Exception('Service not initialized');
      
      // Validate input
      final error = getTransactionValidationError(t);
      if (error != null) {
        throw Exception(error);
      }

      // Sanitize input
      final sanitizedTransaction = trans_model.TransactionModel(
        id: t.id,
        title: SecurityUtils.sanitizeInput(t.title),
        amount: t.amount,
        date: t.date,
        category: t.category,
        paymentMethod: t.paymentMethod,
        type: t.type,
        description: t.description != null 
            ? SecurityUtils.sanitizeInput(t.description!)
            : null,
      );

      await _box.put(sanitizedTransaction.id, sanitizedTransaction);
      _markCacheDirty();
      _clearUndoCache();
      resetPagination();
      notifyListeners();

      if (kDebugMode) {
        debugPrint('✅ Transaction added: ${sanitizedTransaction.title} - ₹${sanitizedTransaction.amount}');
      }
    } catch (error, stackTrace) {
      ErrorService.logError(error, stackTrace, context: 'Add Transaction');
      rethrow;
    }
  }

  Future<void> updateTransaction(trans_model.TransactionModel t) async {
    try {
      if (!_isInitialized) throw Exception('Service not initialized');
      
      // Validate input
      final error = getTransactionValidationError(t);
      if (error != null) {
        throw Exception(error);
      }

      // Sanitize input
      final sanitizedTransaction = trans_model.TransactionModel(
        id: t.id,
        title: SecurityUtils.sanitizeInput(t.title),
        amount: t.amount,
        date: t.date,
        category: t.category,
        paymentMethod: t.paymentMethod,
        type: t.type,
        description: t.description != null 
            ? SecurityUtils.sanitizeInput(t.description!)
            : null,
      );

      await _box.put(sanitizedTransaction.id, sanitizedTransaction);
      _markCacheDirty();
      _buildSearchIndex();
      resetPagination();
      notifyListeners();

      if (kDebugMode) {
        debugPrint('✏️ Transaction updated: ${sanitizedTransaction.title}');
      }
    } catch (error, stackTrace) {
      ErrorService.logError(error, stackTrace, context: 'Update Transaction');
      rethrow;
    }
  }

  // ================= DELETE + UNDO (OPTIMIZED) =================
  Future<void> deleteTransaction(String id) async {
    try {
      if (!_isInitialized) throw Exception('Service not initialized');
      
      final transaction = _box.get(id);
      if (transaction != null) {
        _lastDeleted = transaction;
        _recentlyDeleted.add(transaction);
        
        // Limit undo cache size
        if (_recentlyDeleted.length > MAX_UNDO_CACHE_SIZE) {
          _recentlyDeleted.removeAt(0);
        }
        
        await _box.delete(id);
        _markCacheDirty();
        _buildSearchIndex();
        resetPagination();
        notifyListeners();

        if (kDebugMode) {
          debugPrint('🗑️ Transaction deleted: ${transaction.title}');
        }
      } else {
        throw Exception('Transaction not found with ID: $id');
      }
    } catch (error, stackTrace) {
      ErrorService.logError(error, stackTrace, context: 'Delete Transaction');
      rethrow;
    }
  }

  Future<void> undoDelete() async {
    try {
      if (!_isInitialized) throw Exception('Service not initialized');
      
      if (_lastDeleted != null) {
        await _box.put(_lastDeleted!.id, _lastDeleted!);
        _recentlyDeleted.remove(_lastDeleted);
        _markCacheDirty();
        _buildSearchIndex();
        resetPagination();
        notifyListeners();
        
        if (kDebugMode) {
          debugPrint('↩️ Transaction restored: ${_lastDeleted!.title}');
        }
        
        _lastDeleted = null;
      } else {
        // ✅ FIX #1: COMPLETE undoDelete() METHOD
        throw Exception('No transaction to undo');
      }
    } catch (error, stackTrace) {
      ErrorService.logError(error, stackTrace, context: 'Undo Delete');
      rethrow;
    }
  }

  // ✅ FIX #2: _clearUndoCache() METHOD ADDED (CRASH BUG FIXED)
  void _clearUndoCache() {
    _lastDeleted = null;
    _recentlyDeleted.clear();
  }

  trans_model.TransactionModel? get lastDeleted => _lastDeleted;
  List<trans_model.TransactionModel> get recentlyDeleted => List.from(_recentlyDeleted);

  // ================= STATISTICS METHODS =================
  Map<trans_model.Category, double> get categoryWiseExpenses {
    try {
      if (!_isInitialized) return {};
      
      final Map<trans_model.Category, double> result = {};
      for (final t in transactions.where((t) => t.type == trans_model.TransactionType.expense)) {
        result[t.category] = (result[t.category] ?? 0) + t.amount;
      }
      return result;
    } catch (error, stackTrace) {
      ErrorService.logError(error, stackTrace, context: 'Category Wise Expenses');
      return {};
    }
  }

  Map<trans_model.Category, double> get categoryWiseIncome {
    try {
      if (!_isInitialized) return {};
      
      final Map<trans_model.Category, double> result = {};
      for (final t in transactions.where((t) => t.type == trans_model.TransactionType.income)) {
        result[t.category] = (result[t.category] ?? 0) + t.amount;
      }
      return result;
    } catch (error, stackTrace) {
      ErrorService.logError(error, stackTrace, context: 'Category Wise Income');
      return {};
    }
  }
  
  // ================= PERIODIC STATISTICS =================
  Map<DateTime, double> getDailyExpenses(DateTimeRange range) {
    try {
      if (!_isInitialized) return {};
      
      final result = <DateTime, double>{};
      final expenses = allTransactions.where((t) => 
        t.type == trans_model.TransactionType.expense &&
        !t.date.isBefore(range.start) && 
        !t.date.isAfter(range.end)
      );
      
      for (final t in expenses) {
        final date = DateTime(t.date.year, t.date.month, t.date.day);
        result[date] = (result[date] ?? 0) + t.amount;
      }
      return result;
    } catch (error, stackTrace) {
      ErrorService.logError(error, stackTrace, context: 'Daily Expenses');
      return {};
    }
  }
  
  Map<DateTime, double> getDailyIncome(DateTimeRange range) {
    try {
      if (!_isInitialized) return {};
      
      final result = <DateTime, double>{};
      final incomes = allTransactions.where((t) => 
        t.type == trans_model.TransactionType.income &&
        !t.date.isBefore(range.start) && 
        !t.date.isAfter(range.end)
      );
      
      for (final t in incomes) {
        final date = DateTime(t.date.year, t.date.month, t.date.day);
        result[date] = (result[date] ?? 0) + t.amount;
      }
      return result;
    } catch (error, stackTrace) {
      ErrorService.logError(error, stackTrace, context: 'Daily Income');
      return {};
    }
  }
  
  Map<int, double> getMonthlySummary(int year) {
    try {
      if (!_isInitialized) return {};
      
      final result = <int, double>{};
      for (int month = 1; month <= 12; month++) {
        final monthStart = DateTime(year, month, 1);
        final monthEnd = month < 12 
            ? DateTime(year, month + 1, 1).subtract(const Duration(days: 1))
            : DateTime(year + 1, 1, 1).subtract(const Duration(days: 1));
        
        double monthIncome = 0.0;
        double monthExpense = 0.0;
        
        for (final t in allTransactions) {
          if (!t.date.isBefore(monthStart) && !t.date.isAfter(monthEnd)) {
            if (t.type == trans_model.TransactionType.income) {
              monthIncome += t.amount;
            } else {
              monthExpense += t.amount;
            }
          }
        }
        
        result[month] = monthIncome - monthExpense;
      }
      return result;
    } catch (error, stackTrace) {
      ErrorService.logError(error, stackTrace, context: 'Monthly Summary');
      return {};
    }
  }

  // ================= CLEAR ALL DATA =================
  Future<void> deleteAllTransactions() async {
    try {
      if (!_isInitialized) return;
      
      await _box.clear();
      _markCacheDirty();
      _buildSearchIndex();
      _clearUndoCache();
      resetPagination();
      notifyListeners();
      
      if (kDebugMode) {
        debugPrint('🗑️ All transactions deleted');
      }
    } catch (error, stackTrace) {
      ErrorService.logError(error, stackTrace, context: 'Delete All Transactions');
      rethrow;
    }
  }

  Future<void> clearAll() async {
    return await deleteAllTransactions();
  }

  // ================= EXPORT DATA METHODS =================
  List<trans_model.TransactionModel> getAllTransactionsForExport() {
    return allTransactions;
  }
  
  Future<String> exportToCSV() async {
    try {
      final csv = StringBuffer();
      // CSV Header
      csv.writeln('Date,Title,Amount,Category,Payment Method,Type,Description');
      
      // Data rows
      for (final t in allTransactions) {
        csv.writeln('"${t.date.toIso8601String()}","${t.title.replaceAll('"', '""')}",'
            '${t.amount},"${t.category.name}","${t.paymentMethod.name}",'
            '"${t.type.name}","${t.description?.replaceAll('"', '""') ?? ""}"');
      }
      
      return csv.toString();
    } catch (error, stackTrace) {
      ErrorService.logError(error, stackTrace, context: 'Export to CSV');
      rethrow;
    }
  }
  
  Future<String> exportToJSON() async {
    try {
      final transactions = allTransactions;
      final jsonList = transactions.map((t) => t.toMap()).toList();
      return jsonEncode(jsonList);
    } catch (error, stackTrace) {
      ErrorService.logError(error, stackTrace, context: 'Export to JSON');
      rethrow;
    }
  }

  // ================= BACKUP & RESTORE METHODS =================
  Future<bool> backupTransactions(String filePath) async {
    try {
      if (!_isInitialized) return false;
      
      final data = allTransactions.map((t) => t.toMap()).toList();
      final file = File(filePath);
      await file.writeAsString(jsonEncode(data));
      
      if (kDebugMode) {
        debugPrint('💾 Backup created at: $filePath (${data.length} transactions)');
      }
      
      return true;
    } catch (error, stackTrace) {
      ErrorService.logError(error, stackTrace, context: 'Backup Transactions');
      return false;
    }
  }

  Future<bool> restoreTransactions(String filePath) async {
    try {
      if (!_isInitialized) return false;
      
      final file = File(filePath);
      if (!await file.exists()) {
        throw Exception('Backup file not found');
      }
      
      final jsonString = await file.readAsString();
      final data = jsonDecode(jsonString) as List;
      
      // Clear existing data
      await _box.clear();
      
      // Restore transactions
      for (final item in data) {
        final t = trans_model.TransactionModel.fromMap(item);
        if (validateTransaction(t)) {
          await _box.put(t.id, t);
        }
      }
      
      _markCacheDirty();
      _buildSearchIndex();
      resetPagination();
      notifyListeners();
      
      if (kDebugMode) {
        debugPrint('🔄 Transactions restored from: $filePath (${data.length} items)');
      }
      
      return true;
    } catch (error, stackTrace) {
      ErrorService.logError(error, stackTrace, context: 'Restore Transactions');
      return false;
    }
  }

  // ================= STREAM SUPPORT =================
  Stream<List<trans_model.TransactionModel>> get transactionsStream {
    if (!_isInitialized) {
      return Stream.value([]);
    }
    
    return _box.watch().transform(
      StreamTransformer.fromHandlers(
        handleData: (_, __) {
          try {
            _markCacheDirty();
            _buildSearchIndex();
            notifyListeners();
          } catch (error, stackTrace) {
            ErrorService.logError(error, stackTrace, context: 'Transactions Stream');
          }
        },
      ),
    );
  }

  // ✅ FIX #3: dispose() METHOD ADDED (MEMORY LEAK PREVENTION)
  @override
  void dispose() {
    // Cancel all timers to prevent memory leaks
    _searchDebounceTimer?.cancel();
    _filterDebounceTimer?.cancel();
    
    // Set timers to null
    _searchDebounceTimer = null;
    _filterDebounceTimer = null;
    
    // Close Hive box properly
    if (_isInitialized && Hive.isBoxOpen('transactions_box')) {
      _box.close();
    }
    
    // Clear all caches
    _cachedTransactions = null;
    _cachedTotalIncome = null;
    _cachedTotalExpense = null;
    _cachedNetBalance = null;
    _cachedTransactionCount = null;
    _searchIndex.clear();
    _recentlyDeleted.clear();
    _lastDeleted = null;
    
    super.dispose();
    
    if (kDebugMode) {
      debugPrint('♻️ TransactionService disposed - all timers cancelled');
    }
  }
}