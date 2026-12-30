import 'package:material_ui/material_ui.dart';

import '../models/expense.dart';
import '../models/trip.dart';
import '../services/storage_result.dart';
import '../services/storage_service.dart';

enum TripProviderStatus {
  loading,
  loaded,
  error,
}

class TripProvider extends ChangeNotifier {
  TripProvider({StorageService? storage})
      : _storage = storage ?? StorageService();

  final StorageService _storage;
  TripProviderStatus _status = TripProviderStatus.loading;
  List<Trip> _trips = [];
  List<Expense> _expenses = [];
  String? _errorMessage;
  String? _warningMessage;
  bool _loading = false;
  bool _submitting = false;
  Expense? _pendingDeletedExpense;

  TripProviderStatus get status => _status;
  List<Trip> get trips => List.unmodifiable(_trips);
  List<Expense> get expenses => List.unmodifiable(_expenses);
  String? get errorMessage => _errorMessage;
  String? get warningMessage => _warningMessage;
  bool get isLoading => _status == TripProviderStatus.loading;
  bool get isLoaded => _status == TripProviderStatus.loaded;
  bool get hasError => _status == TripProviderStatus.error;
  bool get isSubmitting => _submitting;
  Expense? get pendingDeletedExpense => _pendingDeletedExpense;

  Future<StorageResult<void>> loadData() async {
    if (_loading) {
      return const StorageResult(
        status: StorageStatus.failure,
        message: 'Data is already loading.',
      );
    }
    _loading = true;
    _status = TripProviderStatus.loading;
    _errorMessage = null;
    _warningMessage = null;
    notifyListeners();

    try {
      var result = await _storage.loadAll();
      if (result.migrationNeeded) {
        final migration = await _storage.migrateScheme();
        if (migration.isFailure) {
          _loading = false;
          _status = TripProviderStatus.error;
          _errorMessage = migration.message;
          notifyListeners();
          return StorageResult(
            status: StorageStatus.failure,
            message: migration.message,
            corruptRawPreserved: migration.corruptRawPreserved,
          );
        }
        result = await _storage.loadAll();
      }

      if (result.isFailure) {
        _loading = false;
        _status = TripProviderStatus.error;
        _errorMessage = result.message;
        notifyListeners();
        return StorageResult(
          status: StorageStatus.failure,
          message: result.message,
          corruptRawPreserved: result.corruptRawPreserved,
        );
      }

      _trips = List<Trip>.from(result.data?.trips ?? const <Trip>[]);
      _expenses =
          List<Expense>.from(result.data?.expenses ?? const <Expense>[]);
      _status = TripProviderStatus.loaded;
      _warningMessage =
          result.isPartial ? result.message : null;
      _loading = false;
      notifyListeners();
      return StorageResult(
        status: result.status,
        message: result.message,
        corruptRawPreserved: result.corruptRawPreserved,
        migrationNeeded: result.migrationNeeded,
      );
    } on Exception catch (error) {
      _loading = false;
      _status = TripProviderStatus.error;
      _errorMessage = 'Unable to load trip data: $error';
      notifyListeners();
      return StorageResult(
        status: StorageStatus.failure,
        message: _errorMessage!,
      );
    }
  }

  Future<StorageResult<void>> addTrip(Trip trip) async {
    if (_submitting) return _duplicateResult();
    if (!_validTrip(trip)) {
      return _failure('Trip details are invalid.');
    }
    if (_trips.any((item) => item.id == trip.id)) {
      return _failure('A trip with this ID already exists.');
    }
    return _submit(() async {
      final proposed = List<Trip>.from(_trips)..add(trip);
      return _persist(proposed, _expenses);
    });
  }

  Future<StorageResult<void>> updateTrip(Trip trip) async {
    if (_submitting) return _duplicateResult();
    if (!_validTrip(trip)) {
      return _failure('Trip details are invalid.');
    }
    final index = _trips.indexWhere((item) => item.id == trip.id);
    if (index < 0) {
      return _failure('Trip was not found.');
    }
    return _submit(() async {
      final proposed = List<Trip>.from(_trips);
      proposed[index] = trip;
      return _persist(proposed, _expenses);
    });
  }

  Future<StorageResult<void>> deleteTrip(String tripId) async {
    if (_submitting) return _duplicateResult();
    if (!_trips.any((item) => item.id == tripId)) {
      return _failure('Trip was not found.');
    }
    return _submit(() async {
      final proposedTrips =
          _trips.where((item) => item.id != tripId).toList();
      final proposedExpenses =
          _expenses.where((item) => item.tripId != tripId).toList();
      return _persist(proposedTrips, proposedExpenses);
    });
  }

  Future<StorageResult<void>> addExpense(Expense expense) async {
    if (_submitting) return _duplicateResult();
    if (!_validExpense(expense)) {
      return _failure('Expense details are invalid.');
    }
    if (!_trips.any((item) => item.id == expense.tripId)) {
      return _failure('Expense refers to a trip that does not exist.');
    }
    if (_expenses.any((item) => item.id == expense.id)) {
      return _failure('An expense with this ID already exists.');
    }
    return _submit(() async {
      final proposed = List<Expense>.from(_expenses)..add(expense);
      return _persist(_trips, proposed);
    });
  }

  Future<StorageResult<void>> updateExpense(Expense expense) async {
    if (_submitting) return _duplicateResult();
    if (!_validExpense(expense)) {
      return _failure('Expense details are invalid.');
    }
    if (!_trips.any((item) => item.id == expense.tripId)) {
      return _failure('Expense refers to a trip that does not exist.');
    }
    final index =
        _expenses.indexWhere((item) => item.id == expense.id);
    if (index < 0) {
      return _failure('Expense was not found.');
    }
    return _submit(() async {
      final proposed = List<Expense>.from(_expenses);
      proposed[index] = expense;
      return _persist(_trips, proposed);
    });
  }

  Future<StorageResult<void>> deleteExpense(
    String expenseId, {
    String? tripId,
  }) async {
    if (_submitting) return _duplicateResult();
    final expense = _expenses.where(
          (item) => item.id == expenseId,
        ).firstOrNull;
    if (expense == null) {
      return _failure('Expense was not found.');
    }
    if (tripId != null && expense.tripId != tripId) {
      return _failure('Expense belongs to another trip.');
    }
    return _submit(() async {
      final proposed =
          _expenses.where((item) => item.id != expenseId).toList();
      final result = await _persist(_trips, proposed);
      if (result.isSuccess) _pendingDeletedExpense = expense;
      return result;
    });
  }

  Future<StorageResult<void>> undoDeleteExpense() async {
    if (_submitting) return _duplicateResult();
    final expense = _pendingDeletedExpense;
    if (expense == null) {
      return _failure('There is no deleted expense to restore.');
    }
    return _submit(() async {
      final proposed = List<Expense>.from(_expenses)..add(expense);
      final result = await _persist(_trips, proposed);
      if (result.isSuccess) _pendingDeletedExpense = null;
      return result;
    });
  }

  int tripTotalPaise(String tripId) => _expenses
      .where((item) => item.tripId == tripId)
      .fold(0, (total, item) => total + item.amountPaise);

  Map<ExpenseCategory, int> categoryTotals(String tripId) {
    final totals = <ExpenseCategory, int>{
      for (final category in ExpenseCategory.values) category: 0,
    };
    for (final expense in _expenses.where((item) => item.tripId == tripId)) {
      totals[expense.category] =
          (totals[expense.category] ?? 0) + expense.amountPaise;
    }
    return totals;
  }

  int expenseCount(String tripId) =>
      _expenses.where((item) => item.tripId == tripId).length;

  Expense? highestExpense(String tripId) {
    Expense? highest;
    for (final expense in _expenses.where((item) => item.tripId == tripId)) {
      if (highest == null || expense.amountPaise > highest.amountPaise) {
        highest = expense;
      }
    }
    return highest;
  }

  double? costPerKilometrePaise(String tripId) {
    final trip = _trips.where((item) => item.id == tripId).firstOrNull;
    if (trip == null ||
        !trip.distanceKm.isFinite ||
        trip.distanceKm <= 0) {
      return null;
    }
    return tripTotalPaise(tripId) / trip.distanceKm;
  }

  double categoryPercentage(String tripId, ExpenseCategory category) {
    final total = tripTotalPaise(tripId);
    if (total <= 0) return 0;
    final categoryTotal = categoryTotals(tripId)[category] ?? 0;
    return categoryTotal / total * 100;
  }

  Future<StorageResult<void>> _submit(
    Future<StorageResult<void>> Function() action,
  ) async {
    _submitting = true;
    notifyListeners();
    try {
      final result = await action();
      _submitting = false;
      if (result.isFailure) {
        _errorMessage = result.message;
        notifyListeners();
      } else {
        notifyListeners();
      }
      return result;
    } on Exception catch (error) {
      _submitting = false;
      _errorMessage = 'Unable to update trip data: $error';
      notifyListeners();
      return StorageResult(
        status: StorageStatus.failure,
        message: _errorMessage!,
      );
    }
  }

  Future<StorageResult<void>> _persist(
    List<Trip> trips,
    List<Expense> expenses,
  ) async {
    final result = await _storage.saveAll(trips, expenses);
    if (result.isFailure) {
      return result;
    }
    _trips = List<Trip>.from(trips);
    _expenses = List<Expense>.from(expenses);
    _status = TripProviderStatus.loaded;
    _errorMessage = null;
    _warningMessage = null;
    return result;
  }

  StorageResult<void> _duplicateResult() => const StorageResult(
        status: StorageStatus.failure,
        message: 'Another update is already in progress.',
      );

  StorageResult<void> _failure(String message) => StorageResult(
        status: StorageStatus.failure,
        message: message,
      );

  bool _validTrip(Trip trip) {
    return trip.id.trim().isNotEmpty &&
        trip.name.trim().isNotEmpty &&
        trip.origin.trim().isNotEmpty &&
        trip.destination.trim().isNotEmpty &&
        trip.distanceKm.isFinite &&
        trip.distanceKm >= 0;
  }

  bool _validExpense(Expense expense) {
    return expense.id.trim().isNotEmpty &&
        expense.tripId.trim().isNotEmpty &&
        expense.amountPaise >= 0;
  }
}
