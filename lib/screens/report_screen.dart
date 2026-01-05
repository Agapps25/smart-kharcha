import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../services/transaction_service.dart';
import '../localization/language_service.dart';
import '../localization/localization_keys.dart' as keys;  // ✅ Updated
import '../models/transaction.dart' as trans_model;
import '../models/enums.dart' as report_enums;
import '../utils/category_utils.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  report_enums.TimeFilter _selectedTimeFilter = report_enums.TimeFilter.monthly;
  DateTimeRange? _customDateRange;
  trans_model.TransactionType _selectedType = trans_model.TransactionType.expense;
  int? _touchedIndex;

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageService>();
    
    return Scaffold(
      appBar: AppBar(
        title: Text(lang.translate(keys.TranslationKeys.reports)),  // ✅ Updated
        actions: [
          if (_selectedTimeFilter == report_enums.TimeFilter.custom)
            IconButton(
              icon: const Icon(Icons.calendar_today),
              onPressed: () => _showDateRangePicker(context, lang),
              tooltip: lang.translate('filters.select_date_range'),  // ✅ Note: इस key को आपको add करना होगा
            ),
          PopupMenuButton<report_enums.TimeFilter>(
            icon: const Icon(Icons.filter_alt_outlined),
            onSelected: (filter) {
              setState(() {
                _selectedTimeFilter = filter;
                if (filter != report_enums.TimeFilter.custom) {
                  _customDateRange = null;
                }
              });
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: report_enums.TimeFilter.today,
                child: Text(lang.translate(keys.TranslationKeys.today)),  // ✅ Updated
              ),
              PopupMenuItem(
                value: report_enums.TimeFilter.weekly,
                child: Text(lang.translate(keys.TranslationKeys.weekly)),  // ✅ Updated
              ),
              PopupMenuItem(
                value: report_enums.TimeFilter.monthly,
                child: Text(lang.translate(keys.TranslationKeys.monthly)),  // ✅ Updated
              ),
              PopupMenuItem(
                value: report_enums.TimeFilter.all,
                child: Text(lang.translate(keys.TranslationKeys.all)),  // ✅ Updated
              ),
              PopupMenuItem(
                value: report_enums.TimeFilter.custom,
                child: Text(lang.translate('filters.custom_range')),  // ✅ Note: इस key को add करें
              ),
            ],
          ),
        ],
      ),
      body: Selector<TransactionService, List<trans_model.TransactionModel>>(
        selector: (context, service) => service.allTransactions,
        builder: (context, transactions, child) {
          return _buildReportContent(transactions, lang);
        },
      ),
    );
  }

  Widget _buildReportContent(
    List<trans_model.TransactionModel> transactions,
    LanguageService lang,
  ) {
    final filteredTransactions = _filterTransactions(
      transactions,
      _selectedTimeFilter,
      _selectedType,
      _customDateRange,
    );

    final dataMap = _calculateCategoryTotals(filteredTransactions);
    final totalAmount = dataMap.values.fold(0.0, (sum, amount) => sum + amount);

    return ReportContent(
      selectedType: _selectedType,
      selectedFilter: _selectedTimeFilter,
      customDateRange: _customDateRange,
      dataMap: dataMap,
      totalAmount: totalAmount,
      totalTransactions: filteredTransactions.length,
      onTypeChanged: (type) => setState(() => _selectedType = type),
      touchedIndex: _touchedIndex,
      onChartTouch: (index) => setState(() => _touchedIndex = index),
      lang: lang,
    );
  }

  List<trans_model.TransactionModel> _filterTransactions(
    List<trans_model.TransactionModel> transactions,
    report_enums.TimeFilter filter,
    trans_model.TransactionType type,
    DateTimeRange? customRange,
  ) {
    final now = DateTime.now();
    List<trans_model.TransactionModel> result = transactions.where((t) => t.type == type).toList();

    switch (filter) {
      case report_enums.TimeFilter.today:
        result = result.where((t) =>
          t.date.year == now.year &&
          t.date.month == now.month &&
          t.date.day == now.day
        ).toList();
        break;
      case report_enums.TimeFilter.weekly:
        final weekAgo = now.subtract(const Duration(days: 7));
        result = result.where((t) => t.date.isAfter(weekAgo)).toList();
        break;
      case report_enums.TimeFilter.monthly:
        result = result.where((t) =>
          t.date.year == now.year &&
          t.date.month == now.month
        ).toList();
        break;
      case report_enums.TimeFilter.custom:
        if (customRange != null) {
          result = result.where((t) =>
            t.date.isAfter(customRange.start.subtract(const Duration(days: 1))) &&
            t.date.isBefore(customRange.end.add(const Duration(days: 1)))
          ).toList();
        }
        break;
      case report_enums.TimeFilter.all:
        break;
    }

    return result;
  }

  Map<trans_model.Category, double> _calculateCategoryTotals(
    List<trans_model.TransactionModel> transactions,
  ) {
    final Map<trans_model.Category, double> result = {};
    
    for (final transaction in transactions) {
      result[transaction.category] = 
          (result[transaction.category] ?? 0) + transaction.amount;
    }
    
    return result;
  }

  Future<void> _showDateRangePicker(
    BuildContext context, 
    LanguageService lang,
  ) async {
    final initialDateRange = _customDateRange ?? DateTimeRange(
      start: DateTime.now().subtract(const Duration(days: 30)),
      end: DateTime.now(),
    );

    final pickedRange = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: initialDateRange,
      locale: Locale(lang.currentLocale.split('_').first),
      helpText: lang.translate('filters.select_date_range'),  // ✅ Note: add this key
      cancelText: lang.translate(keys.TranslationKeys.cancel),  // ✅ Updated
      confirmText: lang.translate(keys.TranslationKeys.confirm),  // ✅ Updated
    );

    if (pickedRange != null) {
      setState(() => _customDateRange = pickedRange);
    }
  }
}

class ReportContent extends StatelessWidget {
  final trans_model.TransactionType selectedType;
  final report_enums.TimeFilter selectedFilter;
  final DateTimeRange? customDateRange;
  final Map<trans_model.Category, double> dataMap;
  final double totalAmount;
  final int totalTransactions;
  final ValueChanged<trans_model.TransactionType> onTypeChanged;
  final int? touchedIndex;
  final ValueChanged<int?> onChartTouch;
  final LanguageService lang;

  const ReportContent({
    super.key,
    required this.selectedType,
    required this.selectedFilter,
    this.customDateRange,
    required this.dataMap,
    required this.totalAmount,
    required this.totalTransactions,
    required this.onTypeChanged,
    this.touchedIndex,
    required this.onChartTouch,
    required this.lang,
  });

  @override
  Widget build(BuildContext context) {
    // Fallback locale if currentLocale is not available
    final localeCode = lang.currentLocale.isNotEmpty ? lang.currentLocale : 'en_IN';
    final currency = NumberFormat.currency(
      locale: localeCode,
      symbol: '₹', // ✅ Hardcoded for now, add currency_symbol key in TranslationKeys if needed
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // FILTER CONTROLS
          TypeFilterCard(
            selectedType: selectedType,
            onTypeChanged: onTypeChanged,
            lang: lang,
          ),
          
          const SizedBox(height: 16),

          // SUMMARY CARDS
          SummaryCardsRow(
            selectedType: selectedType,
            totalAmount: totalAmount,
            totalTransactions: totalTransactions,
            lang: lang,
            currency: currency,
          ),

          const SizedBox(height: 16),

          // CHART SECTION
          ChartSection(
            selectedFilter: selectedFilter,
            customDateRange: customDateRange,
            dataMap: dataMap,
            totalAmount: totalAmount,
            selectedType: selectedType,
            touchedIndex: touchedIndex,
            onChartTouch: onChartTouch,
            lang: lang,
          ),

          const SizedBox(height: 30),

          // CATEGORY LIST
          CategoryListSection(
            dataMap: dataMap,
            totalAmount: totalAmount,
            selectedType: selectedType,
            touchedIndex: touchedIndex,
            lang: lang,
            currency: currency,
          ),
        ],
      ),
    );
  }
}

class TypeFilterCard extends StatelessWidget {
  final trans_model.TransactionType selectedType;
  final ValueChanged<trans_model.TransactionType> onTypeChanged;
  final LanguageService lang;

  const TypeFilterCard({
    super.key,
    required this.selectedType,
    required this.onTypeChanged,
    required this.lang,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: SegmentedButton<trans_model.TransactionType>(
          segments: [
            ButtonSegment(
              value: trans_model.TransactionType.expense,
              label: Text(lang.translate(keys.TranslationKeys.expense)),  // ✅ Updated
              icon: const Icon(Icons.arrow_downward, size: 16),
            ),
            ButtonSegment(
              value: trans_model.TransactionType.income,
              label: Text(lang.translate(keys.TranslationKeys.income)),  // ✅ Updated
              icon: const Icon(Icons.arrow_upward, size: 16),
            ),
          ],
          selected: {selectedType},
          onSelectionChanged: (Set<trans_model.TransactionType> newSelection) {
            onTypeChanged(newSelection.first);
          },
        ),
      ),
    );
  }
}

class SummaryCardsRow extends StatelessWidget {
  final trans_model.TransactionType selectedType;
  final double totalAmount;
  final int totalTransactions;
  final LanguageService lang;
  final NumberFormat currency;

  const SummaryCardsRow({
    super.key,
    required this.selectedType,
    required this.totalAmount,
    required this.totalTransactions,
    required this.lang,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: SummaryCard(
            title: selectedType == trans_model.TransactionType.income 
                ? lang.translate(keys.TranslationKeys.totalIncome)  // ✅ Updated
                : lang.translate(keys.TranslationKeys.totalExpense),  // ✅ Updated
            value: currency.format(totalAmount),
            color: selectedType == trans_model.TransactionType.income 
                ? const Color(0xFF00B894)
                : const Color(0xFFD63031),
            icon: selectedType == trans_model.TransactionType.income
                ? Icons.arrow_upward
                : Icons.arrow_downward,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SummaryCard(
            title: lang.translate(keys.TranslationKeys.transactions),  // ✅ Updated
            value: totalTransactions.toString(),
            color: Theme.of(context).primaryColor,
            icon: Icons.list_alt,
          ),
        ),
      ],
    );
  }
}

class SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final Color color;
  final IconData icon;

  const SummaryCard({
    super.key,
    required this.title,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return const Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
        ),
      ),
    );
  }
}

class ChartSection extends StatelessWidget {
  final report_enums.TimeFilter selectedFilter;
  final DateTimeRange? customDateRange;
  final Map<trans_model.Category, double> dataMap;
  final double totalAmount;
  final trans_model.TransactionType selectedType;
  final int? touchedIndex;
  final ValueChanged<int?> onChartTouch;
  final LanguageService lang;

  const ChartSection({
    super.key,
    required this.selectedFilter,
    this.customDateRange,
    required this.dataMap,
    required this.totalAmount,
    required this.selectedType,
    this.touchedIndex,
    required this.onChartTouch,
    required this.lang,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          lang.translate(keys.TranslationKeys.spendingByCategory),  // ✅ Updated
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _getFilterLabel(selectedFilter, customDateRange, lang),
          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 14,
          ),
        ),

        const SizedBox(height: 20),

        SizedBox(
          height: 280,
          child: dataMap.isEmpty
              ? EmptyState(
                  lang: lang,
                  type: selectedType,
                  filter: selectedFilter,
                  filterLabel: _getFilterLabel(selectedFilter, customDateRange, lang),
                )
              : PieChart(
                  PieChartData(
                    sections: _buildSections(),
                    sectionsSpace: 2,
                    centerSpaceRadius: 50,
                    pieTouchData: PieTouchData(
                      touchCallback: (FlTouchEvent event, pieTouchResponse) {
                        if (!event.isInterestedForInteractions ||
                            pieTouchResponse == null ||
                            pieTouchResponse.touchedSection == null) {
                          onChartTouch(null);
                          return;
                        }
                        onChartTouch(pieTouchResponse.touchedSection!.touchedSectionIndex);
                      },
                    ),
                  ),
                  swapAnimationDuration: const Duration(milliseconds: 300),
                  swapAnimationCurve: Curves.easeInOut,
                ),
        ),
      ],
    );
  }

  List<PieChartSectionData> _buildSections() {
    final entries = dataMap.entries.toList();

    return List.generate(entries.length, (index) {
      final entry = entries[index];
      final percentage = totalAmount > 0
          ? (entry.value / totalAmount) * 100
          : 0;

      final isTouched = index == touchedIndex;
      final radius = isTouched ? 70.0 : 60.0;

      return PieChartSectionData(
        color: CategoryUtils.getColor(entry.key),
        value: percentage.toDouble(),
        title: '${percentage.toStringAsFixed(0)}%',
        radius: radius,
        titleStyle: TextStyle(
          fontSize: isTouched ? 16 : 14,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
        badgePositionPercentageOffset: 0.98,
      );
    });
  }

  String _getFilterLabel(
    report_enums.TimeFilter filter, 
    DateTimeRange? customRange, 
    LanguageService lang,
  ) {
    final dateFormat = DateFormat('dd MMM yyyy');
    
    switch (filter) {
      case report_enums.TimeFilter.today:
        return '${lang.translate(keys.TranslationKeys.today)} • ${dateFormat.format(DateTime.now())}';
      case report_enums.TimeFilter.weekly:
        final weekAgo = DateTime.now().subtract(const Duration(days: 7));
        return 'Last 7 days • ${dateFormat.format(weekAgo)} - ${dateFormat.format(DateTime.now())}';
      case report_enums.TimeFilter.monthly:
        final monthName = DateFormat.MMMM().format(DateTime.now());
        return 'Month of $monthName';
      case report_enums.TimeFilter.custom:
        if (customRange != null) {
          return '${dateFormat.format(customRange.start)} - ${dateFormat.format(customRange.end)}';
        }
        return lang.translate('filters.select_date_range');
      case report_enums.TimeFilter.all:
      
        return lang.translate(keys.TranslationKeys.allTime);
    }
  }
}

class EmptyState extends StatelessWidget {
  final LanguageService lang;
  final trans_model.TransactionType type;
  final report_enums.TimeFilter filter;
  final String filterLabel;

  const EmptyState({
    super.key,
    required this.lang,
    required this.type,
    required this.filter,
    required this.filterLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.analytics_outlined,
            size: 80,
            color: Colors.grey.shade300,
          ),
          const SizedBox(height: 16),
          const Text(
            'No Data Found',  // ✅ हार्डकोडेड for now
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Selected Filter: ${type == trans_model.TransactionType.income ? lang.translate(keys.TranslationKeys.income) : lang.translate(keys.TranslationKeys.expense)} • $filterLabel',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade500,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            'Add transactions to see reports',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade400,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class CategoryListSection extends StatelessWidget {
  final Map<trans_model.Category, double> dataMap;
  final double totalAmount;
  final trans_model.TransactionType selectedType;
  final int? touchedIndex;
  final LanguageService lang;
  final NumberFormat currency;

  const CategoryListSection({
    super.key,
    required this.dataMap,
    required this.totalAmount,
    required this.selectedType,
    this.touchedIndex,
    required this.lang,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    if (dataMap.isEmpty) return const SizedBox();

    final entries = dataMap.entries.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          lang.translate(keys.TranslationKeys.categoryDetails),  // ✅ Updated
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),

        ...List.generate(entries.length, (index) {
          final entry = entries[index];
          final percentage = totalAmount > 0 
              ? (entry.value / totalAmount * 100).toStringAsFixed(1)
              : '0.0';
              
          return CategoryItem(
            category: entry.key,
            amount: entry.value,
            percentage: percentage,
            isIncome: selectedType == trans_model.TransactionType.income,
            lang: lang,
            isHighlighted: index == touchedIndex,
            currency: currency,
          );
        }),
      ],
    );
  }
}

class CategoryItem extends StatelessWidget {
  final trans_model.Category category;
  final double amount;
  final String percentage;
  final bool isIncome;
  final LanguageService lang;
  final bool isHighlighted;
  final NumberFormat currency;

  const CategoryItem({
    super.key,
    required this.category,
    required this.amount,
    required this.percentage,
    required this.isIncome,
    required this.lang,
    this.isHighlighted = false,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final categoryName = _getCategoryName(category, lang);
    final categoryColor = CategoryUtils.getColor(category);
    final categoryIcon = CategoryUtils.getIcon(category);
    
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: isHighlighted ? categoryColor.withValues(alpha: 0.1) : null,
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: categoryColor.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            categoryIcon,
            color: categoryColor,
            size: 20,
          ),
        ),
        title: Text(
          categoryName,
          style: TextStyle(
            fontWeight: FontWeight.w500,
            color: isHighlighted ? categoryColor : null,
          ),
        ),
        subtitle: Text('$percentage%'),
        trailing: Text(
          currency.format(amount),
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: isIncome ? const Color(0xFF00B894) : const Color(0xFFD63031),
          ),
        ),
      ),
    );
  }

  String _getCategoryName(trans_model.Category cat, LanguageService lang) {
    switch (cat) {
      case trans_model.Category.food:
        return lang.translate(keys.TranslationKeys.food);
      case trans_model.Category.transport:
        return lang.translate(keys.TranslationKeys.transport);
      case trans_model.Category.shopping:
        return lang.translate(keys.TranslationKeys.shopping);
      case trans_model.Category.bills:
        return lang.translate(keys.TranslationKeys.bills);
      case trans_model.Category.entertainment:
        return lang.translate(keys.TranslationKeys.entertainment);
      case trans_model.Category.health:
        return lang.translate(keys.TranslationKeys.health);
      case trans_model.Category.education:
        return lang.translate(keys.TranslationKeys.education);
      case trans_model.Category.salary:
        return 'Salary';  // ✅ Note: इस key को TranslationKeys में add करें
      case trans_model.Category.investment:
        return 'Investment';  // ✅ Note: इस key को TranslationKeys में add करें
      case trans_model.Category.gift:
        return 'Gift';  // ✅ Note: इस key को TranslationKeys में add करें
      case trans_model.Category.other:
        return lang.translate(keys.TranslationKeys.other);
    }
  }
}