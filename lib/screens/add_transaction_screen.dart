import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/transaction.dart';
import '../services/transaction_service.dart';
import '../localization/language_service.dart';
import '../services/error_service.dart';
import '../widgets/category_chips.dart';
import '../utils/security_utils.dart';

class AddTransactionScreen extends StatefulWidget {
  final TransactionModel? transaction;

  const AddTransactionScreen({
    super.key, 
    this.transaction,
  });

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  
  late TransactionType _selectedType;
  Category? _selectedCategory;
  late PaymentMethod _selectedPaymentMethod;
  late DateTime _selectedDate;

  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _descController = TextEditingController();

  bool _isSubmitting = false;
  bool _isDeleting = false;
  bool _hasUnsavedChanges = false;

  @override
  void initState() {
    super.initState();
    _initializeData();
    _setupChangeTrackers(); // ✅ ADDED: Track changes in form fields
  }

  void _initializeData() {
    if (widget.transaction != null) {
      final t = widget.transaction!;
      _selectedType = t.type;
      _selectedCategory = t.category;
      _selectedPaymentMethod = t.paymentMethod;
      _selectedDate = t.date;
      _titleController.text = t.title;
      _amountController.text = t.amount.toStringAsFixed(2);
      _descController.text = t.description ?? '';
    } else {
      _selectedType = TransactionType.expense;
      _selectedCategory = null;
      _selectedPaymentMethod = PaymentMethod.cash;
      _selectedDate = DateTime.now();
    }
  }

  // ✅ ADDED: Track changes in text fields
  void _setupChangeTrackers() {
    void markChanged() {
      if (mounted && !_hasUnsavedChanges) {
        setState(() => _hasUnsavedChanges = true);
      }
    }

    _titleController.addListener(markChanged);
    _amountController.addListener(markChanged);
    _descController.addListener(markChanged);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<bool> _onWillPop() async {
    if (_hasUnsavedChanges && !_isSubmitting && !_isDeleting) {
      final shouldPop = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Unsaved Changes'),
          content: const Text('You have unsaved changes. Are you sure you want to leave?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Discard'),
            ),
          ],
        ),
      );
      return shouldPop ?? false;
    }
    return true;
  }

  Future<void> _pickDate() async {
    try {
      final picked = await showDatePicker(
        context: context,
        initialDate: _selectedDate,
        firstDate: DateTime(2020),
        lastDate: DateTime.now().add(const Duration(days: 365)),
        initialDatePickerMode: DatePickerMode.day,
        builder: (context, child) {
          return Theme(
            data: Theme.of(context).copyWith(
              colorScheme: ColorScheme.light(
                primary: Theme.of(context).primaryColor,
                onPrimary: Colors.white,
                surface: Theme.of(context).scaffoldBackgroundColor,
                onSurface: Theme.of(context).textTheme.bodyLarge!.color!,
              ),
            ),
            child: child!,
          );
        },
      );
      if (picked != null && mounted) {
        setState(() {
          _selectedDate = picked;
          _hasUnsavedChanges = true;
        });
      }
    } catch (error, stackTrace) {
      ErrorService.logError(
        error, 
        stackTrace, 
        context: 'Pick Date',
        showSnackbar: true,
        buildContext: context,
      );
    }
  }

  Future<void> _submit() async {
    if (!mounted) return;
    
    if (!_formKey.currentState!.validate()) {
      ErrorService.showErrorDialog(
        context,
        'Validation Error',
        'Please fix the errors in the form before submitting.',
      );
      return;
    }

    if (_selectedCategory == null) {
      ErrorService.showErrorDialog(
        context,
        'Category Required',
        'Please select a category for this transaction.',
      );
      return;
    }

    final amount = double.tryParse(_amountController.text);
    if (amount == null || !SecurityUtils.isValidAmount(_amountController.text)) {
      ErrorService.showErrorDialog(
        context,
        'Invalid Amount',
        'Please enter a valid amount between ₹1 and ₹1,00,00,00,000.',
      );
      return;
    }

    final title = _titleController.text.trim();
    if (!SecurityUtils.isValidTitle(title)) {
      ErrorService.showErrorDialog(
        context,
        'Invalid Title',
        'Title must be between 1 and 100 characters.',
      );
      return;
    }

    if (!SecurityUtils.isValidDate(_selectedDate)) {
      ErrorService.showErrorDialog(
        context,
        'Invalid Date',
        'Please select a valid date between 2020 and today.',
      );
      return;
    }

    final description = _descController.text.trim();
    if (!SecurityUtils.isValidDescription(description)) {
      ErrorService.showErrorDialog(
        context,
        'Description Too Long',
        'Description must be 500 characters or less.',
      );
      return;
    }

    if (mounted) {
      setState(() => _isSubmitting = true);
    }

    try {
      final tx = TransactionModel(
        id: widget.transaction?.id ??
            DateTime.now().millisecondsSinceEpoch.toString(),
        title: SecurityUtils.sanitizeInput(title),
        amount: amount,
        date: _selectedDate,
        category: _selectedCategory!,
        paymentMethod: _selectedPaymentMethod,
        type: _selectedType,
        description: description.isNotEmpty
            ? SecurityUtils.sanitizeInput(description)
            : null,
        createdAt: widget.transaction?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final service = context.read<TransactionService>();
      final lang = context.read<LanguageService>();
      
      if (widget.transaction == null) {
        await service.addTransaction(tx);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(lang.translate('save')),
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        await service.updateTransaction(tx);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(lang.translate('update')),
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
              backgroundColor: Colors.green,
            ),
          );
        }
      }

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e, stackTrace) {
      ErrorService.logError(
        e, 
        stackTrace, 
        context: 'Submit Transaction',
        showSnackbar: true,
        buildContext: context,
      );
      
      if (mounted) {
        await ErrorService.showErrorDialog(
          context,
          'Save Failed',
          'Failed to save transaction. Please try again.',
          actionText: 'Retry',
          onAction: _submit,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lang = context.watch<LanguageService>();
    final isDarkMode = theme.brightness == Brightness.dark;
    
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (!didPop) {
          final canPop = await _onWillPop();
          if (canPop && mounted) {
            Navigator.of(context).pop();
          }
        }
      },
      child: Scaffold(
        appBar: _AppBar(
          transaction: widget.transaction,
          onDelete: _isDeleting ? null : () => _confirmDelete(context),
          lang: lang,
          isDarkMode: isDarkMode,
        ),
        body: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                  child: _TransactionForm(
                    formKey: _formKey,
                    selectedType: _selectedType,
                    selectedCategory: _selectedCategory,
                    selectedPaymentMethod: _selectedPaymentMethod,
                    selectedDate: _selectedDate,
                    titleController: _titleController,
                    amountController: _amountController,
                    descController: _descController,
                    onTypeChanged: (type) {
                      if (mounted) {
                        setState(() {
                          _selectedType = type;
                          _selectedCategory = null;
                          _hasUnsavedChanges = true;
                        });
                      }
                    },
                    onCategoryChanged: (category) {
                      if (mounted) {
                        setState(() {
                          _selectedCategory = category;
                          _hasUnsavedChanges = true;
                        });
                      }
                    },
                    onPaymentMethodChanged: (method) {
                      if (mounted) {
                        setState(() {
                          _selectedPaymentMethod = method;
                          _hasUnsavedChanges = true;
                        });
                      }
                    },
                    onDateChanged: _pickDate,
                    lang: lang,
                    isDarkMode: isDarkMode,
                  ),
                ),
              ),

              // BOTTOM BAR
              _BottomBar(
                isSubmitting: _isSubmitting,
                isDeleting: _isDeleting,
                onCancel: () => Navigator.pop(context),
                onSubmit: _submit,
                isEdit: widget.transaction != null,
                lang: lang,
                isDarkMode: isDarkMode,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    final lang = context.read<LanguageService>();
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: isDarkMode ? Colors.grey[900] : Colors.white,
        title: Text(
          lang.translate('delete'),
          style: TextStyle(color: isDarkMode ? Colors.white : Colors.black),
        ),
        content: Text(
          lang.translate('delete_msg'),
          style: TextStyle(
            color: isDarkMode ? Colors.white70 : Colors.grey.shade700,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              lang.translate('cancel'),
              style: TextStyle(
                color: isDarkMode ? Colors.blue.shade300 : Colors.blue,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              if (mounted) {
                setState(() => _isDeleting = true);
              }
              try {
                await context.read<TransactionService>().deleteTransaction(widget.transaction!.id);
                if (mounted) {
                  Navigator.pop(context, true);
                }
              } catch (e, stackTrace) {
                ErrorService.logError(
                  e,
                  stackTrace,
                  context: 'Delete Transaction',
                  showSnackbar: true,
                  buildContext: context,
                );
              } finally {
                if (mounted) {
                  setState(() => _isDeleting = false);
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text(lang.translate('delete')),
          ),
        ],
      ),
    );
  }
}

// ✅ PERFORMANCE OPTIMIZED AppBar
class _AppBar extends StatelessWidget implements PreferredSizeWidget {
  final TransactionModel? transaction;
  final VoidCallback? onDelete;
  final LanguageService lang;
  final bool isDarkMode;

  const _AppBar({
    required this.transaction,
    required this.onDelete,
    required this.lang,
    required this.isDarkMode,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppBar(
      title: Text(
        transaction != null
            ? lang.translate('edit_transaction')
            : lang.translate('add_transaction'),
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: theme.colorScheme.onSurface,
        ),
      ),
      backgroundColor: theme.appBarTheme.backgroundColor,
      iconTheme: theme.appBarTheme.iconTheme,
      actions: [
        if (transaction != null)
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: onDelete,
            tooltip: lang.translate('delete'),
          ),
      ],
    );
  }
}

// ✅ PERFORMANCE OPTIMIZED Form
class _TransactionForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TransactionType selectedType;
  final Category? selectedCategory;
  final PaymentMethod selectedPaymentMethod;
  final DateTime selectedDate;
  final TextEditingController titleController;
  final TextEditingController amountController;
  final TextEditingController descController;
  final ValueChanged<TransactionType> onTypeChanged;
  final ValueChanged<Category> onCategoryChanged;
  final ValueChanged<PaymentMethod> onPaymentMethodChanged;
  final VoidCallback onDateChanged;
  final LanguageService lang;
  final bool isDarkMode;

  const _TransactionForm({
    required this.formKey,
    required this.selectedType,
    required this.selectedCategory,
    required this.selectedPaymentMethod,
    required this.selectedDate,
    required this.titleController,
    required this.amountController,
    required this.descController,
    required this.onTypeChanged,
    required this.onCategoryChanged,
    required this.onPaymentMethodChanged,
    required this.onDateChanged,
    required this.lang,
    required this.isDarkMode,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Form(
      key: formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _TypeToggle(
            selectedType: selectedType,
            onTypeChanged: onTypeChanged,
            lang: lang,
            isDarkMode: isDarkMode,
          ),
          const SizedBox(height: 24),

          // AMOUNT
          TextFormField(
            controller: amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
            decoration: _inputDecoration(
              context,
              lang.translate('amount'),
              Icons.currency_rupee_rounded,
            ),
            validator: (v) {
              if (v == null || v.isEmpty) {
                return lang.translate('amount_required');
              }
              final n = double.tryParse(v);
              if (n == null) {
                return lang.translate('valid_number');
              }
              if (n <= 0) {
                return lang.translate('amount_positive');
              }
              if (n > 1000000000) {
                return lang.translate('amount_too_large');
              }
              return null;
            },
          ),
          const SizedBox(height: 20),

          // TITLE
          TextFormField(
            controller: titleController,
            style: TextStyle(color: theme.colorScheme.onSurface),
            decoration: _inputDecoration(
              context,
              lang.translate('title_hint'),
              Icons.edit_note_rounded,
            ),
            maxLength: 100,
            validator: (v) {
              if (v == null || v.trim().isEmpty) {
                return lang.translate('title_required');
              }
              if (v.trim().length > 100) {
                return lang.translate('title_too_long');
              }
              return null;
            },
          ),
          const SizedBox(height: 20),

          // DATE
          _section(lang.translate('date'), theme),
          _DateTile(
            date: selectedDate,
            onTap: onDateChanged,
            isDarkMode: isDarkMode,
          ),
          const SizedBox(height: 24),

          // CATEGORY
          _section(lang.translate('category'), theme),
          CategoryChips(
            transactionType: selectedType,
            selectedCategory: selectedCategory,
            onSelected: onCategoryChanged,
          ),
          const SizedBox(height: 24),

          // PAYMENT MODE
          _section(lang.translate('payment_mode'), theme),
          DropdownButtonFormField<PaymentMethod>(
            initialValue: selectedPaymentMethod,
            decoration: InputDecoration(
              filled: true,
              fillColor: isDarkMode ? Colors.grey[800] : Colors.grey.shade50,
              prefixIcon: Icon(
                Icons.account_balance_wallet_rounded,
                color: isDarkMode ? Colors.white70 : Colors.grey.shade600,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
            ),
            dropdownColor: isDarkMode ? Colors.grey[900] : Colors.white,
            icon: Icon(Icons.keyboard_arrow_down_rounded,
                color: isDarkMode ? Colors.white70 : Colors.grey.shade600),
            items: PaymentMethod.values.map((method) {
              return DropdownMenuItem(
                value: method,
                child: Row(
                  children: [
                    Icon(
                      _paymentIcon(method),
                      size: 18,
                      color: isDarkMode ? Colors.white70 : Colors.blueGrey,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      _getPaymentMethodName(method, lang),
                      style: TextStyle(
                        fontSize: 14,
                        color: isDarkMode ? Colors.white : Colors.black,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
            onChanged: (v) => v != null ? onPaymentMethodChanged(v) : null,
          ),
          const SizedBox(height: 24),

          // DESCRIPTION
          TextFormField(
            controller: descController,
            style: TextStyle(color: theme.colorScheme.onSurface),
            maxLines: 3,
            maxLength: 500,
            decoration: _inputDecoration(
              context,
              lang.translate('description'),
              Icons.notes_rounded,
            ),
          ),
          const SizedBox(height: 120),
        ],
      ),
    );
  }

  Widget _section(String text, ThemeData theme) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          text,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: theme.brightness == Brightness.dark ? Colors.white70 : Colors.blueGrey,
            fontSize: 16,
          ),
        ),
      );

  InputDecoration _inputDecoration(BuildContext context, String label, IconData icon) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(
        color: isDarkMode ? Colors.white70 : Colors.grey.shade600,
      ),
      prefixIcon: Icon(icon, color: isDarkMode ? Colors.white70 : Colors.grey.shade600),
      filled: true,
      fillColor: isDarkMode ? Colors.grey[800] : Colors.grey.shade50,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: isDarkMode ? Colors.grey.shade700 : Colors.grey.shade300,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: theme.primaryColor, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.red, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.red, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      errorStyle: const TextStyle(fontSize: 12),
    );
  }

  IconData _paymentIcon(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.cash: return Icons.money_rounded;
      case PaymentMethod.upi: return Icons.qr_code_rounded;
      case PaymentMethod.card: return Icons.credit_card_rounded;
      case PaymentMethod.netBanking: return Icons.account_balance_rounded;
      case PaymentMethod.wallet: return Icons.account_balance_wallet_rounded;
      default: return Icons.payments_rounded;
    }
  }

  String _getPaymentMethodName(PaymentMethod method, LanguageService lang) {
    if (lang.isHindi) {
      switch (method) {
        case PaymentMethod.cash: return 'नकद';
        case PaymentMethod.upi: return 'UPI';
        case PaymentMethod.card: return 'कार्ड';
        case PaymentMethod.netBanking: return 'नेट बैंकिंग';
        case PaymentMethod.wallet: return 'वॉलेट';
        case PaymentMethod.other: return 'अन्य';
      }
    }
    return method.name[0].toUpperCase() + method.name.substring(1);
  }
}

// ✅ Type Toggle
class _TypeToggle extends StatelessWidget {
  final TransactionType selectedType;
  final ValueChanged<TransactionType> onTypeChanged;
  final LanguageService lang;
  final bool isDarkMode;

  const _TypeToggle({
    required this.selectedType,
    required this.onTypeChanged,
    required this.lang,
    required this.isDarkMode,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDarkMode ? Colors.grey[800] : Colors.grey.shade200,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _buildTypeButton(
            TransactionType.expense,
            lang.translate('expense'),
            const Color(0xFFD63031),
            theme,
            isDarkMode,
          ),
          _buildTypeButton(
            TransactionType.income,
            lang.translate('income'),
            const Color(0xFF00B894),
            theme,
            isDarkMode,
          ),
        ],
      ),
    );
  }

  Widget _buildTypeButton(
    TransactionType type,
    String text,
    Color color,
    ThemeData theme,
    bool isDarkMode,
  ) {
    final isSelected = selectedType == type;
    
    return Expanded(
      child: GestureDetector(
        onTap: () => onTypeChanged(type),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? color : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              text,
              style: TextStyle(
                color: isSelected ? Colors.white : 
                    (isDarkMode ? Colors.white70 : Colors.grey.shade700),
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ✅ Date Tile
class _DateTile extends StatelessWidget {
  final DateTime date;
  final VoidCallback onTap;
  final bool isDarkMode;

  const _DateTile({
    required this.date,
    required this.onTap,
    required this.isDarkMode,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(
            color: isDarkMode ? Colors.grey.shade700 : Colors.grey.shade300,
          ),
          borderRadius: BorderRadius.circular(14),
          color: isDarkMode ? Colors.grey[800] : Colors.grey.shade50,
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today_rounded,
              color: isDarkMode ? Colors.white70 : Colors.grey.shade600,
            ),
            const SizedBox(width: 12),
            Text(
              DateFormat('dd/MM/yyyy').format(date),
              style: TextStyle(
                fontSize: 16,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const Spacer(),
            Icon(
              Icons.chevron_right_rounded,
              color: isDarkMode ? Colors.white70 : Colors.grey.shade600,
            ),
          ],
        ),
      ),
    );
  }
}

// ✅ Bottom Bar
class _BottomBar extends StatelessWidget {
  final bool isSubmitting;
  final bool isDeleting;
  final VoidCallback onCancel;
  final VoidCallback onSubmit;
  final bool isEdit;
  final LanguageService lang;
  final bool isDarkMode;

  const _BottomBar({
    required this.isSubmitting,
    required this.isDeleting,
    required this.onCancel,
    required this.onSubmit,
    required this.isEdit,
    required this.lang,
    required this.isDarkMode,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: isSubmitting || isDeleting ? null : onCancel,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  side: BorderSide(color: theme.primaryColor),
                ),
                child: Text(
                  lang.translate('cancel').toUpperCase(),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: theme.primaryColor,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: isSubmitting || isDeleting ? null : onSubmit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.primaryColor,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        (isEdit ? lang.translate('update') : lang.translate('save')).toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}