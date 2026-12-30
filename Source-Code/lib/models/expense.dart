import '../core/id_generator.dart';

enum ExpenseCategory {
  toll,
  fuel,
  parking,
  other,
}

class Expense {
  const Expense({
    required this.id,
    required this.tripId,
    required this.category,
    required this.amountPaise,
    required this.date,
    this.note,
  });

  final String id;
  final String tripId;
  final ExpenseCategory category;
  final int amountPaise;
  final DateTime date;
  final String? note;

  factory Expense.create({
    required String tripId,
    required ExpenseCategory category,
    required int amountPaise,
    required DateTime date,
    String? note,
  }) {
    return Expense(
      id: IdGenerator.generate(),
      tripId: tripId,
      category: category,
      amountPaise: amountPaise,
      date: date,
      note: note,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'tripId': tripId,
        'category': category.name,
        'amountPaise': amountPaise,
        'date': date.toUtc().toIso8601String(),
        'note': note,
      };

  factory Expense.fromJson(Map<String, Object?> json) {
    return Expense(
      id: _string(json['id']) ?? IdGenerator.generate(),
      tripId: _string(json['tripId']) ?? '',
      category: _category(json['category']),
      amountPaise: _int(json['amountPaise']),
      date: _date(json['date']),
      note: _optionalString(json['note']),
    );
  }

  Expense copyWith({
    String? id,
    String? tripId,
    ExpenseCategory? category,
    int? amountPaise,
    DateTime? date,
    Object? note = _unset,
  }) {
    return Expense(
      id: id ?? this.id,
      tripId: tripId ?? this.tripId,
      category: category ?? this.category,
      amountPaise: amountPaise ?? this.amountPaise,
      date: date ?? this.date,
      note: identical(note, _unset) ? this.note : note as String?,
    );
  }
}

const Object _unset = Object();

String? _string(Object? value) {
  if (value is! String || value.trim().isEmpty) return null;
  return value;
}

String? _optionalString(Object? value) {
  if (value is! String) return null;
  return value;
}

int _int(Object? value) {
  if (value is int) return value;
  return 0;
}

ExpenseCategory _category(Object? value) {
  if (value is! String) return ExpenseCategory.other;
  for (final category in ExpenseCategory.values) {
    if (category.name == value) return category;
  }
  return ExpenseCategory.other;
}

DateTime _date(Object? value) {
  if (value is! String) {
    return DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  }
  try {
    return DateTime.parse(value).toUtc();
  } on FormatException {
    return DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  }
}
