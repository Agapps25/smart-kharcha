import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/transaction_service.dart';
import '../localization/language_service.dart';
import '../services/settings_service.dart';
import '../models/transaction.dart' as trans_model;
import '../widgets/stats_card.dart';
import '../widgets/loading_shimmer.dart';
import 'add_transaction_screen.dart';
import '../widgets/transaction_tile.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with AutomaticKeepAliveClientMixin {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  Timer? _debounceTimer;
  bool _isSearchFocused = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _searchFocusNode.addListener(_onSearchFocusChange);
    
    // Initialize search text from service - safer approach
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final service = context.read<TransactionService>();
      _searchController.text = service.searchQuery;
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.removeListener(_onSearchFocusChange);
    _searchFocusNode.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _onSearchFocusChange() {
    if (mounted) {
      setState(() {
        _isSearchFocused = _searchFocusNode.hasFocus;
      });
    }
  }

  void _onSearchChanged(String query) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (mounted) {
        context.read<TransactionService>().setSearchQuery(query);
      }
    });
  }

  void _clearSearch() {
    _searchController.clear();
    context.read<TransactionService>().setSearchQuery('');
    _searchFocusNode.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: _buildAppBar(context),
      body: SafeArea(
        bottom: false, // Parent already has bottom navigation
        child: Column(
          children: [
            // 🔍 SEARCH BAR
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: _SearchBar(
                controller: _searchController,
                focusNode: _searchFocusNode,
                onChanged: _onSearchChanged,
                onClear: _clearSearch,
              ),
            ),

            // 💳 STATS CARD
            const _StatsSection(),

            // ⏱ TIME FILTERS
            const _TimeFilters(),

            // 📊 TRANSACTION HEADER
            const _TransactionHeader(),

            // 📃 TRANSACTIONS LIST
            const Expanded(
              child: _TransactionListWrapper(),
            ),
          ],
        ),
      ),
      
      // ➕ FAB - Hidden when search is focused
      floatingActionButton: _isSearchFocused ? null : _buildFloatingActionButton(context),
    );
  }

  Widget _buildFloatingActionButton(BuildContext context) {
    final lang = context.read<LanguageService>();
    
    return FloatingActionButton(
      onPressed: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddTransactionScreen()),
        );
        
        if (result == true && mounted) {
          context.read<TransactionService>().refreshTransactions();
        }
      },
      tooltip: lang.translate('new_entry'),
      child: const Icon(Icons.add_rounded, size: 28),
      shape: const CircleBorder(),
    );
  }
}

// ✅ Search Bar Widget
class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _SearchBar({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, child) {
        final theme = Theme.of(context);
        final isDarkMode = theme.brightness == Brightness.dark;
        final lang = context.read<LanguageService>();

        return GestureDetector(
          onTapDown: (_) => focusNode.unfocus(),
          child: SearchBar(
            controller: controller,
            focusNode: focusNode,
            hintText: lang.translate('search_hint'),
            onChanged: onChanged,
            leading: const Icon(Icons.search_rounded, color: Colors.grey),
            trailing: value.text.isEmpty
                ? null
                : [
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: onClear,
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
              BorderSide(color: Colors.grey.shade300),
            ),
          ),
        );
      },
    );
  }
}

// ✅ AppBar
AppBar _buildAppBar(BuildContext context) {
  final lang = context.read<LanguageService>();
  
  return AppBar(
    title: Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Flexible(
          child: Text(
            lang.translate('app_title'),
            style: const TextStyle(
              fontWeight: FontWeight.bold, 
              fontSize: 20,
              overflow: TextOverflow.ellipsis,
            ),
            maxLines: 1,
          ),
        ),
      ],
    ),
    actions: [
      PopupMenuButton<SortOption>(
        icon: const Icon(Icons.sort_rounded),
        onSelected: (option) => context.read<TransactionService>().setSortOption(option),
        tooltip: lang.translate('sort_by'),
        itemBuilder: (context) => [
          PopupMenuItem(
            value: SortOption.newest,
            child: Text(lang.translate('newest_first')),
          ),
          PopupMenuItem(
            value: SortOption.oldest,
            child: Text(lang.translate('oldest_first')),
          ),
          PopupMenuItem(
            value: SortOption.highToLow,
            child: Text(lang.translate('high_to_low')),
          ),
          PopupMenuItem(
            value: SortOption.lowToHigh,
            child: Text(lang.translate('low_to_high')),
          ),
        ],
      ),
    ],
  );
}

// ✅ Stats Section
class _StatsSection extends StatelessWidget {
  const _StatsSection();

  @override
  Widget build(BuildContext context) {
    return Selector<TransactionService, ({
      double balance,
      double income,
      double expense
    })>(
      selector: (context, service) => (
        balance: service.netBalance,
        income: service.totalIncome,
        expense: service.totalExpense,
      ),
      builder: (context, stats, child) {
        return StatsCard(
          balance: stats.balance,
          income: stats.income,
          expense: stats.expense,
        );
      },
    );
  }
}

// ✅ Time Filters
class _TimeFilters extends StatelessWidget {
  const _TimeFilters();

  @override
  Widget build(BuildContext context) {
    final lang = context.read<LanguageService>();
    
    return Selector<TransactionService, TimeFilter>(
      selector: (context, service) => service.currentTimeFilter,
      builder: (context, currentFilter, child) {
        final service = context.read<TransactionService>();
        
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChip(
                  label: lang.translate('today'),
                  filter: TimeFilter.today,
                  currentFilter: currentFilter,
                  service: service,
                ),
                const SizedBox(width: 10),
                _FilterChip(
                  label: lang.translate('weekly'),
                  filter: TimeFilter.weekly,
                  currentFilter: currentFilter,
                  service: service,
                ),
                const SizedBox(width: 10),
                _FilterChip(
                  label: lang.translate('monthly'),
                  filter: TimeFilter.monthly,
                  currentFilter: currentFilter,
                  service: service,
                ),
                const SizedBox(width: 10),
                _FilterChip(
                  label: lang.translate('all'),
                  filter: TimeFilter.all,
                  currentFilter: currentFilter,
                  service: service,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ✅ Filter Chip
class _FilterChip extends StatelessWidget {
  final String label;
  final TimeFilter filter;
  final TimeFilter currentFilter;
  final TransactionService service;

  const _FilterChip({
    required this.label,
    required this.filter,
    required this.currentFilter,
    required this.service,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = currentFilter == filter;

    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => service.setTimeFilter(filter),
      selectedColor: Theme.of(context).primaryColor,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Theme.of(context).colorScheme.onSurface,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected ? Colors.transparent : Colors.grey.shade300,
        ),
      ),
    );
  }
}

// ✅ Transaction Header
class _TransactionHeader extends StatelessWidget {
  const _TransactionHeader();

  @override
  Widget build(BuildContext context) {
    final lang = context.read<LanguageService>();
    
    return Selector<TransactionService, int>(
      selector: (context, service) => service.transactionCount,
      builder: (context, transactionCount, child) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                lang.translate('transactions'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$transactionCount',
                  style: TextStyle(
                    color: Theme.of(context).primaryColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ✅ Transaction List Wrapper
class _TransactionListWrapper extends StatelessWidget {
  const _TransactionListWrapper();

  @override
  Widget build(BuildContext context) {
    return Consumer<TransactionService>(
      builder: (context, service, child) {
        // Loading state
        if (service.isLoading && service.transactions.isEmpty) {
          return const LoadingShimmer();
        }
        
        // Error state
        if (service.errorMessage.isNotEmpty) {
          return _buildErrorState(context, service.errorMessage);
        }
        
        // Empty state
        if (service.transactions.isEmpty) {
          return _buildEmptyState(context, service);
        }
        
        // Success state
        return _TransactionList(transactions: service.transactions);
      },
    );
  }

  Widget _buildEmptyState(BuildContext context, TransactionService service) {
    final lang = context.read<LanguageService>();
    final hasFilters = service.searchQuery.isNotEmpty || service.currentTimeFilter != TimeFilter.all;

    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.account_balance_wallet_outlined,
              size: 100,
              color: Colors.grey.shade300,
            ),
            const SizedBox(height: 20),
            Text(
              lang.translate('no_data'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              lang.translate('add_first_transaction'),
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4),
              ),
            ),
            const SizedBox(height: 24),
            if (hasFilters)
              ElevatedButton.icon(
                onPressed: () {
                  service.clearFilters();
                  // FocusNode can't be accessed here directly, we'll just clear filters
                },
                icon: const Icon(Icons.filter_alt_off, size: 18),
                label: Text(lang.translate('clear_filter')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                  foregroundColor: Theme.of(context).primaryColor,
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

  Widget _buildErrorState(BuildContext context, String errorMessage) {
    final lang = context.read<LanguageService>();
    
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              lang.translate('error_loading_data'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.error,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              errorMessage,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => context.read<TransactionService>().refreshTransactions(),
              icon: const Icon(Icons.refresh),
              label: Text(lang.translate('retry')),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ✅ Transaction List - COMPLETE FIXED VERSION
class _TransactionList extends StatefulWidget {
  final List<trans_model.TransactionModel> transactions;

  const _TransactionList({required this.transactions});

  @override
  State<_TransactionList> createState() => _TransactionListState();
}

class _TransactionListState extends State<_TransactionList> {
  late NumberFormat _currencyFormat;
  final ScrollController _scrollController = ScrollController();
  bool _isLoadingMore = false;
  
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Get currency format from settings
    final settings = context.read<SettingsService>();
    _currencyFormat = NumberFormat.currency(
      locale: settings.locale,
      symbol: settings.currencySymbol,
      decimalDigits: 2,
    );
  }
  
  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_scrollListener);
  }
  
  @override
  void dispose() {
    _scrollController.removeListener(_scrollListener);
    _scrollController.dispose();
    super.dispose();
  }
  
  void _scrollListener() {
    if (_scrollController.position.pixels >= 
        _scrollController.position.maxScrollExtent - 200 &&
        !_isLoadingMore) {
      _loadMoreTransactions();
    }
  }
  
  Future<void> _loadMoreTransactions() async {
    if (_isLoadingMore || !mounted) return;
    
    setState(() => _isLoadingMore = true);
    try {
      await context.read<TransactionService>().loadMoreTransactions();
    } catch (e) {
      // Error handling
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.read<LanguageService>().translate('failed_load_more')),
            action: SnackBarAction(
              label: context.read<LanguageService>().translate('retry'),
              onPressed: _loadMoreTransactions,
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingMore = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                await context.read<TransactionService>().refreshTransactions();
              },
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
                itemCount: widget.transactions.length + (_isLoadingMore ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == widget.transactions.length) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  
                  final transaction = widget.transactions[index];
                  return TransactionTile(
                    key: ValueKey('${transaction.id}_${transaction.updatedAt.millisecondsSinceEpoch }'),
                    transaction: transaction,
                    format: _currencyFormat,
                    onDelete: () => _deleteTransaction(context, transaction),
                    onTap: () => _editTransaction(context, transaction),
                  );
                },
              ),
            ),
          ),
          
          if (_isLoadingMore)
            const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: CircularProgressIndicator(),
            ),
        ],
      ),
    );
  }

  // ✅ CRITICAL FIX 1: DELETE TRANSACTION METHOD
  Future<void> _deleteTransaction(
    BuildContext context,
    trans_model.TransactionModel transaction,
  ) async {
    final service = context.read<TransactionService>();
    final lang = context.read<LanguageService>();
    
    service.deleteTransaction(transaction.id);
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(lang.translate('delete_msg')),
          action: SnackBarAction(
            label: lang.translate('undo'),
            onPressed: () {
              service.undoDelete();
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
            },
          ),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  // ✅ CRITICAL FIX 2: EDIT TRANSACTION METHOD
  Future<void> _editTransaction(
    BuildContext context,
    trans_model.TransactionModel transaction,
  ) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddTransactionScreen(transaction: transaction),
      ),
    );
    
    if (result == true && mounted) {
      context.read<TransactionService>().refreshTransactions();
    }
  }
}