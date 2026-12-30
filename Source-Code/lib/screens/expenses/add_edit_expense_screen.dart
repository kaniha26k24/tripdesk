import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/expense.dart';
import '../../providers/trip_provider.dart';
import '../invalid_route_screen.dart';

class AddEditExpenseScreen extends StatefulWidget {
  const AddEditExpenseScreen({
    super.key,
    required this.tripId,
    this.expenseId,
  });

  final String tripId;
  final String? expenseId;

  @override
  State<AddEditExpenseScreen> createState() =>
      _AddEditExpenseScreenState();
}

class _AddEditExpenseScreenState extends State<AddEditExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  ExpenseCategory _category = ExpenseCategory.toll;
  DateTime _date = DateTime.now();
  bool _initialized = false;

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
    if (expense == null) return;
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
    if (!_formKey.currentState!.validate()) return;
    final paise = _parsePaise(_amount.text);
    if (paise == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid amount.')),
      );
      return;
    }
    final provider = context.read<TripProvider>();
    final expenseId = widget.expenseId;
    final expense = expenseId == null
        ? Expense.create(
            tripId: widget.tripId,
            category: _category,
            amountPaise: paise,
            date: _date,
            note: _note.text.trim().isEmpty ? null : _note.text.trim(),
          )
        : Expense(
            id: expenseId,
            tripId: widget.tripId,
            category: _category,
            amountPaise: paise,
            date: _date,
            note: _note.text.trim().isEmpty ? null : _note.text.trim(),
          );
    final result = expenseId == null
        ? await provider.addExpense(expense)
        : await provider.updateExpense(expense);
    if (!mounted) return;
    if (result.isFailure) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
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
        !provider.expenses.any((expense) => expense.id == expenseId)) {
      return const InvalidRouteScreen(
        message: 'This expense no longer exists.',
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(expenseId == null ? 'Add expense' : 'Edit expense'),
      ),
      body: Form(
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
                      child: Text(category.name),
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
              validator: (value) {
                if (_parsePaise(value ?? '') == null) {
                  return 'Enter a valid amount with up to 2 decimals.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today),
              label: Text(
                '${_date.day}/${_date.month}/${_date.year}',
              ),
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
              onPressed: provider.isSubmitting ? null : _save,
              child: Text(expenseId == null ? 'Add expense' : 'Save changes'),
            ),
          ],
        ),
      ),
    );
  }

  int? _parsePaise(String value) {
    final trimmed = value.trim();
    final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(trimmed);
    if (match == null) return null;
    final rupees = int.tryParse(match.group(1)!);
    if (rupees == null) return null;
    final fraction = match.group(2) ?? '';
    final paise = int.tryParse(fraction.padRight(2, '0')) ?? 0;
    return rupees * 100 + paise;
  }

  String _formatPaiseInput(int paise) {
    final rupees = paise ~/ 100;
    final fraction = paise % 100;
    return '$rupees.${fraction.toString().padLeft(2, '0')}';
  }
}
