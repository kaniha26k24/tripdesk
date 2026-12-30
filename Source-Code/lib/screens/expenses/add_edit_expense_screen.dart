import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/expense.dart';
import '../../providers/trip_provider.dart';
import '../../utils/date_formatter.dart';
import '../invalid_route_screen.dart';

class ExpenseFormScreen extends StatefulWidget {
  const ExpenseFormScreen({
    super.key,
    required this.tripId,
    this.expenseId,
  });

  final String tripId;
  final String? expenseId;

  @override
  State<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends State<ExpenseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  ExpenseCategory _category = ExpenseCategory.toll;
  DateTime _date = DateTime.now();
  bool _initialized = false;
  bool _saving = false;
  Expense? _existingExpense;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final expenseId = widget.expenseId;
    if (expenseId == null) return;
    final expense = context.read<TripProvider>().expenses.where(
          (item) => item.id == expenseId,
        ).firstOrNull;
    if (expense == null || expense.tripId != widget.tripId) return;
    _existingExpense = expense;
    _category = expense.category;
    _amount.text = _formatPaiseInput(expense.amountPaise);
    _date = expense.date;
    _note.text = expense.note ?? '';
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date != null && mounted) setState(() => _date = date);
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;
    final paise = _parsePaise(_amount.text);
    if (paise == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid amount.')),
      );
      return;
    }
    setState(() => _saving = true);
    final provider = context.read<TripProvider>();
    final expenseId = widget.expenseId;
    final tripId = _existingExpense?.tripId ?? widget.tripId;
    final expense = expenseId == null
        ? Expense.create(
            tripId: tripId,
            category: _category,
            amountPaise: paise,
            date: _date,
            note: _note.text.trim().isEmpty ? null : _note.text.trim(),
          )
        : Expense(
            id: expenseId,
            tripId: tripId,
            category: _category,
            amountPaise: paise,
            date: _date,
            note: _note.text.trim().isEmpty ? null : _note.text.trim(),
          );
    final result = expenseId == null
        ? await provider.addExpense(expense)
        : await provider.updateExpense(expense);
    if (!mounted) return;
    setState(() => _saving = false);
    if (result.isFailure) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save expense: ${result.message}')),
      );
      return;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TripProvider>();
    if (!provider.trips.any((trip) => trip.id == widget.tripId)) {
      return const InvalidRouteScreen(
        message: 'This trip no longer exists.',
      );
    }
    final expenseId = widget.expenseId;
    if (expenseId != null &&
        !provider.expenses.any(
          (expense) =>
              expense.id == expenseId &&
              expense.tripId == widget.tripId,
        )) {
      return const InvalidRouteScreen(
        message: 'This expense no longer exists.',
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(expenseId == null ? 'Add expense' : 'Edit expense'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              DropdownButtonFormField<ExpenseCategory>(
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                ),
                items: ExpenseCategory.values
                    .map(
                      (category) => DropdownMenuItem(
                        value: category,
                        child: Text(_categoryLabel(category)),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _category = value);
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amount,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Amount',
                  prefixText: '₹',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => _amountError(value ?? ''),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today),
                label: Text(DateFormatter.format(_date)),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _note,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving || provider.isSubmitting ? null : _save,
                child: Text(
                  _saving
                      ? 'Saving...'
                      : expenseId == null
                          ? 'Add expense'
                          : 'Save changes',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  int? _parsePaise(String value) {
    final trimmed = value.trim();
    final match =
        RegExp(r'^(?:(\d+)(?:\.(\d{1,2}))?|\.(\d{1,2}))$')
            .firstMatch(trimmed);
    if (match == null) return null;
    final rupees = int.tryParse(match.group(1) ?? '0');
    if (rupees == null || rupees > 10000000) return null;
    final fraction = match.group(2) ?? match.group(3) ?? '';
    final paise = int.tryParse(fraction.padRight(2, '0')) ?? 0;
    final result = rupees * 100 + paise;
    return result > 0 && result <= 1000000000 ? result : null;
  }

  String? _amountError(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return 'Enter an amount.';
    final match =
        RegExp(r'^(?:(\d+)(?:\.(\d{1,2}))?|\.(\d{1,2}))$')
            .firstMatch(trimmed);
    if (match == null) {
      return 'Use a number with up to 2 decimal places.';
    }
    final rupees = int.tryParse(match.group(1) ?? '0');
    if (rupees == null || rupees > 10000000) {
      return 'Amount is too large.';
    }
    final fraction = match.group(2) ?? match.group(3) ?? '';
    final paise = int.tryParse(fraction.padRight(2, '0')) ?? 0;
    final result = rupees * 100 + paise;
    if (result <= 0) {
      return 'Amount must be greater than zero.';
    }
    if (result > 1000000000) {
      return 'Amount is too large.';
    }
    return null;
  }

  String _formatPaiseInput(int paise) {
    final rupees = paise ~/ 100;
    final fraction = paise % 100;
    return '$rupees.${fraction.toString().padLeft(2, '0')}';
  }

  String _categoryLabel(ExpenseCategory category) {
    switch (category) {
      case ExpenseCategory.toll:
        return 'Toll';
      case ExpenseCategory.fuel:
        return 'Fuel';
      case ExpenseCategory.parking:
        return 'Parking';
      case ExpenseCategory.other:
        return 'Other';
    }
  }
}
