import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/transaction_service.dart';
import 'package:smart_kharcha/localization/language_service.dart';
import '../models/transaction.dart';
import '../widgets/transaction_tile.dart';
import 'add_transaction_screen.dart';

class AllTransactionsScreen extends StatefulWidget {
  const AllTransactionsScreen({super.key});

  @override
  State<AllTransactionsScreen> createState() => _AllTransactionsScreenState();
}

class _AllTransactionsScreenState extends State<AllTransactionsScreen> {
  TransactionType? _typeFilter;
  DateTimeRange? _dateRange;
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounceTimer;

  @override
  void dispose() {
    _searchCtrl.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _debounceSearch(String query) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (mounted) setState(() {});
    });
  }

  List<TransactionModel> _filterTransactions(List<TransactionModel> allTransactions) {
    List<TransactionModel> result = List.from(allTransactions);

    // 🔍 SEARCH FILTER
    if (_searchCtrl.text.isNotEmpty) {
      final query = _searchCtrl.text.toLowerCase();
      result = result.where((t) {
        return t.title.toLowerCase().contains(query) ||
            t.category.name.toLowerCase().contains(query) ||
            t.paymentMethod.name.toLowerCase().contains(query) ||
            t.amount.toString().contains(query) ||
            (t.description ?? '').toLowerCase().contains(query);
      }).toList();
    }

    // 📌 TYPE FILTER
    if (_typeFilter != null) {
      result = result.where((t) => t.type == _typeFilter).toList();
    }

    // 📆 DATE RANGE FILTER
    if (_dateRange != null) {
      result = result.where((t) {
        return t.date.isAfter(_dateRange!.start.subtract(const Duration(days: 1))) &&
            t.date.isBefore(_dateRange!.end.add(const Duration(days: 1)));
      }).toList();
    }

    // Sort by newest first
    result.sort((a, b) => b.date.compareTo(a.date));
    
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final service = context.watch<TransactionService>();
    final lang = context.watch<LanguageService>();
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    final format = NumberFormat.currency(locale: 'en_IN', symbol: '₹');

    final allTransactions = service.allTransactions;
    final filteredTransactions = _filterTransactions(allTransactions);

    return Scaffold(
      appBar: AppBar(
        title: Text(lang.translate('all_transactions')),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_alt_outlined),
            onPressed: () => _openFilterSheet(context, lang, isDarkMode),
            tooltip: lang.translate('filter_by'),
          ),
        ],
      ),
      body: Column(
        children: [
          // 🔍 SEARCH BAR
          Padding(
            padding: const EdgeInsets.all(12),
            child: SearchBar(
              controller: _searchCtrl,
              hintText: lang.translate('search_hint'),
              onChanged: _debounceSearch,
              leading: const Icon(Icons.search_rounded, color: Colors.grey),
              trailing: _searchCtrl.text.isEmpty
                  ? null
                  : [
                      IconButton(
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {});
                        },
                      ),
                    ],
              elevation: WidgetStateProperty.all(0),
              backgroundColor: WidgetStateProperty.all(
                isDarkMode ? Colors.grey[800]! : Colors.white,
              ),
              shape: WidgetStateProperty.all(
                RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
              side: WidgetStateProperty.all(
                BorderSide(color: Colors.grey.shade200),
              ),
            ),
          ),

          // 📊 FILTER INDICATORS
          if (_typeFilter != null || _dateRange != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (_typeFilter != null)
                    Chip(
                      label: Text(
                        _typeFilter == TransactionType.income
                            ? lang.translate('income')
                            : lang.translate('expense'),
                      ),
                      deleteIcon: const Icon(Icons.close, size: 16),
                      onDeleted: () => setState(() => _typeFilter = null),
                    ),
                  if (_dateRange != null)
                    Chip(
                      label: Text(
                        '${DateFormat('dd/MM/yyyy').format(_dateRange!.start)} - ${DateFormat('dd/MM/yyyy').format(_dateRange!.end)}',
                      ),
                      deleteIcon: const Icon(Icons.close, size: 16),
                      onDeleted: () => setState(() => _dateRange = null),
                    ),
                ],
              ),
            ),

          // 📊 TRANSACTION COUNT
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  lang.translate('transactions'),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: theme.primaryColor.withAlpha(40),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${filteredTransactions.length}',
                    style: TextStyle(
                      color: theme.primaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 📃 LIST
          Expanded(
            child: filteredTransactions.isEmpty
                ? _buildEmptyState(context, lang, isDarkMode)
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
                    itemCount: filteredTransactions.length,
                    itemBuilder: (_, index) {
                      final transaction = filteredTransactions[index];
                      return TransactionTile(
                        key: ValueKey(transaction.id),
                        transaction: transaction,
                        format: format,
                        onDelete: () {
                          service.deleteTransaction(transaction.id);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(lang.translate('delete_msg')),
                              action: SnackBarAction(
                                label: lang.translate('undo'),
                                onPressed: service.undoDelete,
                              ),
                              duration: const Duration(seconds: 4),
                            ),
                          );
                        },
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AddTransactionScreen(transaction: transaction),
                            ),
                          );
                          // Provider automatically rebuilds when service updates
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, LanguageService lang, bool isDarkMode) {
    final theme = Theme.of(context);
    
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 100,
              color: Colors.grey.shade300,
            ),
            const SizedBox(height: 20),
            Text(
              lang.translate('no_data'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              lang.translate('no_transactions'),
              style: TextStyle(
                fontSize: 14,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
              ),
            ),
            const SizedBox(height: 24),
            if (_typeFilter != null || _dateRange != null || _searchCtrl.text.isNotEmpty)
              ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    _typeFilter = null;
                    _dateRange = null;
                    _searchCtrl.clear();
                  });
                },
                icon: const Icon(Icons.filter_alt_off, size: 18),
                label: Text(lang.translate('clear_filter')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.primaryColor.withAlpha(40),
                  foregroundColor: theme.primaryColor,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _openFilterSheet(BuildContext context, LanguageService lang, bool isDarkMode) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      isScrollControlled: true,
      builder: (_) {
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    lang.translate('filter_by'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDarkMode ? Colors.white : Colors.black,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: isDarkMode ? Colors.white70 : Colors.grey),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              Text(
                lang.translate('type_filter'),
                style: TextStyle(
                  fontSize: 16, 
                  fontWeight: FontWeight.w500,
                  color: isDarkMode ? Colors.white70 : Colors.black,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                children: [
                  _buildFilterChip('All', _typeFilter == null, isDarkMode, 
                    () => setState(() {
                      _typeFilter = null;
                      Navigator.pop(context);
                    })
                  ),
                  _buildFilterChip(lang.translate('income'), _typeFilter == TransactionType.income, isDarkMode,
                    () => setState(() {
                      _typeFilter = TransactionType.income;
                      Navigator.pop(context);
                    })
                  ),
                  _buildFilterChip(lang.translate('expense'), _typeFilter == TransactionType.expense, isDarkMode,
                    () => setState(() {
                      _typeFilter = TransactionType.expense;
                      Navigator.pop(context);
                    })
                  ),
                ],
              ),

              const SizedBox(height: 20),
              Divider(color: isDarkMode ? Colors.grey[700] : Colors.grey.shade300),
              const SizedBox(height: 10),

              Text(
                lang.translate('date'),
                style: TextStyle(
                  fontSize: 16, 
                  fontWeight: FontWeight.w500,
                  color: isDarkMode ? Colors.white70 : Colors.black,
                ),
              ),
              const SizedBox(height: 12),

              ListTile(
                leading: const Icon(Icons.date_range, color: Colors.blue),
                title: Text(
                  lang.translate('custom_period'),
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    color: isDarkMode ? Colors.white : Colors.black,
                  ),
                ),
                subtitle: Text(
                  _dateRange == null
                      ? lang.translate('select_period')
                      : '${_formatDate(_dateRange!.start)} - ${_formatDate(_dateRange!.end)}',
                  style: TextStyle(
                    fontSize: 14,
                    color: isDarkMode ? Colors.white70 : Colors.grey.shade600,
                  ),
                ),
                trailing: _dateRange != null
                    ? IconButton(
                        icon: Icon(Icons.close, size: 18, color: isDarkMode ? Colors.white70 : Colors.grey),
                        onPressed: () => setState(() {
                          _dateRange = null;
                          Navigator.pop(context);
                        }),
                      )
                    : null,
                onTap: () async {
                  final now = DateTime.now();
                  final firstDate = DateTime(2020, 1, 1);
                  final lastDate = DateTime(now.year + 1, 12, 31);
                  
                  final picked = await showDateRangePicker(
                    context: context,
                    firstDate: firstDate,
                    lastDate: lastDate,
                    currentDate: now,
                    initialDateRange: _dateRange,
                    builder: (context, child) {
                      return Theme(
                        data: Theme.of(context).copyWith(
                          colorScheme: ColorScheme.light(
                            primary: Theme.of(context).primaryColor,
                            onPrimary: Colors.white,
                            surface: isDarkMode ? Colors.grey[900]! : Colors.white,
                            onSurface: isDarkMode ? Colors.white : Colors.black,
                          ),
                          dialogTheme: DialogThemeData(
                            backgroundColor: isDarkMode ? Colors.grey[900] : Colors.white,
                          ),
                        ),
                        child: child!,
                      );
                    },
                  );
                  
                  if (picked != null) {
                    setState(() => _dateRange = picked);
                    Navigator.pop(context);
                  }
                },
              ),

              const SizedBox(height: 20),

              // Quick date presets
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _datePresetChip(
                      lang.translate('today'),
                      isDarkMode,
                      () => setState(() {
                        final now = DateTime.now();
                        _dateRange = DateTimeRange(
                          start: DateTime(now.year, now.month, now.day),
                          end: now,
                        );
                        Navigator.pop(context);
                      }),
                    ),
                    const SizedBox(width: 8),
                    _datePresetChip(
                      lang.translate('weekly'),
                      isDarkMode,
                      () => setState(() {
                        final now = DateTime.now();
                        _dateRange = DateTimeRange(
                          start: now.subtract(const Duration(days: 7)),
                          end: now,
                        );
                        Navigator.pop(context);
                      }),
                    ),
                    const SizedBox(width: 8),
                    _datePresetChip(
                      lang.translate('monthly'),
                      isDarkMode,
                      () => setState(() {
                        final now = DateTime.now();
                        _dateRange = DateTimeRange(
                          start: DateTime(now.year, now.month, 1),
                          end: now,
                        );
                        Navigator.pop(context);
                      }),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _typeFilter = null;
                          _dateRange = null;
                          _searchCtrl.clear();
                        });
                        Navigator.pop(context);
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        side: BorderSide(
                          color: isDarkMode ? Colors.grey.shade700 : Colors.grey.shade300,
                        ),
                      ),
                      child: Text(
                        lang.translate('clear_filter'),
                        style: TextStyle(
                          color: isDarkMode ? Colors.white70 : Colors.grey.shade700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).primaryColor,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        lang.translate('ok'),
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatDate(DateTime date) {
    return DateFormat('dd/MM/yyyy').format(date);
  }

  Widget _buildFilterChip(String label, bool selected, bool isDarkMode, VoidCallback onTap) {
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          color: selected ? Colors.white : (isDarkMode ? Colors.white70 : Colors.black),
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: Theme.of(context).primaryColor,
      backgroundColor: isDarkMode ? Colors.grey[800] : Colors.grey.shade200,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  Widget _datePresetChip(String label, bool isDarkMode, VoidCallback onTap) {
    return ActionChip(
      label: Text(
        label,
        style: TextStyle(
          color: Colors.blue.shade700,
          fontWeight: FontWeight.w500,
        ),
      ),
      onPressed: onTap,
      backgroundColor: Colors.blue.shade50,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.blue.shade200),
      ),
    );
  }
}