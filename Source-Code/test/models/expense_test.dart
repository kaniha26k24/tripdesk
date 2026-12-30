import 'package:flutter_test/flutter_test.dart';
import 'package:tripdesk/models/expense.dart';

void main() {
  group('Expense', () {
    test('round trips through JSON with integer paise', () {
      final expense = Expense(
        id: 'expense-1',
        tripId: 'trip-1',
        category: ExpenseCategory.fuel,
        amountPaise: 245675,
        date: DateTime.utc(2026, 12, 30, 12, 30),
        note: 'Full tank',
      );

      final json = expense.toJson();
      final restored = Expense.fromJson(json);

      expect(json['amountPaise'], 245675);
      expect(json['amountPaise'], isA<int>());
      expect(json['date'], '2026-12-30T12:30:00.000Z');
      expect(restored.id, expense.id);
      expect(restored.tripId, expense.tripId);
      expect(restored.category, expense.category);
      expect(restored.amountPaise, expense.amountPaise);
      expect(restored.date, expense.date);
      expect(restored.note, expense.note);
    });

    test('copyWith can clear optional note', () {
      final expense = Expense(
        id: 'expense-1',
        tripId: 'trip-1',
        category: ExpenseCategory.parking,
        amountPaise: 5000,
        date: DateTime.utc(2026, 12, 30),
        note: 'Airport parking',
      );

      final changed = expense.copyWith(
        category: ExpenseCategory.toll,
        amountPaise: 12000,
        note: null,
      );

      expect(changed.id, expense.id);
      expect(changed.tripId, expense.tripId);
      expect(changed.category, ExpenseCategory.toll);
      expect(changed.amountPaise, 12000);
      expect(changed.note, isNull);
    });

    test('malformed JSON uses safe defaults', () {
      final expense = Expense.fromJson({
        'id': 123,
        'tripId': [],
        'category': 'unknown',
        'amountPaise': 123.45,
        'date': 'not-a-date',
        'note': {},
      });

      expect(expense.id, isNotEmpty);
      expect(expense.tripId, '');
      expect(expense.category, ExpenseCategory.other);
      expect(expense.amountPaise, 0);
      expect(expense.date, DateTime.fromMillisecondsSinceEpoch(0, isUtc: true));
      expect(expense.note, isNull);
    });

    test('category parsing accepts all supported categories', () {
      for (final category in ExpenseCategory.values) {
        final expense = Expense.fromJson({
          'category': category.name,
        });
        expect(expense.category, category);
      }
    });
  });
}
