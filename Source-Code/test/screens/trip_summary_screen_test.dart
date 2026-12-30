import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:tripdesk/models/expense.dart';
import 'package:tripdesk/models/trip.dart';
import 'package:tripdesk/providers/trip_provider.dart';
import 'package:tripdesk/screens/trips/trip_summary_screen.dart';
import 'package:tripdesk/services/storage_result.dart';
import 'package:tripdesk/services/storage_service.dart';
import 'package:tripdesk/utils/trip_share_text.dart';

void main() {
  testWidgets('summary shows route date distance totals and highest',
      (tester) async {
    final trip = Trip(
      id: 'trip-1',
      name: 'Office',
      origin: 'Home',
      destination: 'Office',
      startDate: DateTime.utc(2026, 12, 30),
      distanceKm: 100,
    );
    final fuel = Expense(
      id: 'expense-fuel',
      tripId: 'trip-1',
      category: ExpenseCategory.fuel,
      amountPaise: 20000,
      date: DateTime.utc(2026),
    );
    final toll = Expense(
      id: 'expense-toll',
      tripId: 'trip-1',
      category: ExpenseCategory.toll,
      amountPaise: 10000,
      date: DateTime.utc(2026),
    );
    final storage = FakeSummaryStorage()
      ..loadResult = StorageResult(
        status: StorageStatus.success,
        message: 'Loaded.',
        data: StoredTripDeskData(
          trips: [trip],
          expenses: [fuel, toll],
        ),
      );
    final provider = TripProvider(storage: storage);
    await provider.loadData();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(
          home: TripSummaryScreen(tripId: 'trip-1'),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Home → Office'), findsOneWidget);
    expect(find.text('30 Dec 2026 • 100.0 km'), findsOneWidget);
    expect(find.text('2 expenses'), findsOneWidget);
    expect(find.text('₹300.00'), findsWidgets);
    expect(find.text('Fuel'), findsOneWidget);
    expect(find.text('Toll'), findsOneWidget);
    expect(find.text('66.7%'), findsOneWidget);
    expect(find.text('33.3%'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Cost per kilometre'),
      300,
    );
    await tester.pump();
    expect(find.text('₹3.00/km'), findsOneWidget);
  });

  testWidgets('no expenses and zero distance are handled safely',
      (tester) async {
    final trip = Trip(
      id: 'trip-1',
      name: 'Office',
      origin: 'Home',
      destination: 'Office',
      startDate: DateTime.utc(2026),
      distanceKm: 0,
    );
    final storage = FakeSummaryStorage()
      ..loadResult = StorageResult(
        status: StorageStatus.success,
        message: 'Loaded.',
        data: StoredTripDeskData(trips: [trip], expenses: []),
      );
    final provider = TripProvider(storage: storage);
    await provider.loadData();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(
          home: TripSummaryScreen(tripId: 'trip-1'),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('0 expenses'), findsOneWidget);
    expect(find.text('₹0.00'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('Cost per kilometre'),
      300,
    );
    await tester.pump();
    expect(find.text('Unavailable'), findsOneWidget);
    expect(find.text('No expenses'), findsOneWidget);
    expect(find.text('0.0%'), findsWidgets);
  });

  testWidgets('share success and unavailable are platform-reported',
      (tester) async {
    final trip = Trip(
      id: 'trip-1',
      name: 'Office',
      origin: 'Home',
      destination: 'Office',
      startDate: DateTime.utc(2026),
      distanceKm: 10,
    );
    final storage = FakeSummaryStorage()
      ..loadResult = StorageResult(
        status: StorageStatus.success,
        message: 'Loaded.',
        data: StoredTripDeskData(trips: [trip], expenses: []),
      );
    final provider = TripProvider(storage: storage);
    await provider.loadData();
    ShareResultStatus? status;
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          home: TripSummaryScreen(
            tripId: 'trip-1',
            shareText: (params) async {
              status = ShareResultStatus.success;
              return const ShareResult('', ShareResultStatus.success);
            },
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.byTooltip('Share trip summary'));
    await tester.pumpAndSettle();
    expect(status, ShareResultStatus.success);
    expect(
      find.text('Share platform reported success.'),
      findsOneWidget,
    );
  });

  testWidgets('share text contains readable summary fields', (tester) async {
    final trip = Trip(
      id: 'trip-1',
      name: 'Office',
      origin: 'Home',
      destination: 'Office',
      startDate: DateTime.utc(2026, 12, 30),
      distanceKm: 100,
    );
    final storage = FakeSummaryStorage()
      ..loadResult = StorageResult(
        status: StorageStatus.success,
        message: 'Loaded.',
        data: StoredTripDeskData(trips: [trip], expenses: []),
      );
    final provider = TripProvider(storage: storage);
    await provider.loadData();
    final text = TripShareText.build(trip, provider);
    expect(text, contains('Trip: Office'));
    expect(text, contains('Route: Home → Office'));
    expect(text, contains('Date: 30 Dec 2026'));
    expect(text, contains('Distance: 100.0 km'));
    expect(text, contains('Total: ₹0.00'));
    expect(text, contains('Toll: ₹0.00'));
    expect(text, contains('Cost per kilometre: ₹0.00/km'));
  });

  testWidgets('share unavailable is graceful', (tester) async {
    final trip = Trip(
      id: 'trip-1',
      name: 'Office',
      origin: 'Home',
      destination: 'Office',
      startDate: DateTime.utc(2026),
      distanceKm: 10,
    );
    final storage = FakeSummaryStorage()
      ..loadResult = StorageResult(
        status: StorageStatus.success,
        message: 'Loaded.',
        data: StoredTripDeskData(trips: [trip], expenses: []),
      );
    final provider = TripProvider(storage: storage);
    await provider.loadData();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          home: TripSummaryScreen(
            tripId: 'trip-1',
            shareText: (_) async => ShareResult.unavailable,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.byTooltip('Share trip summary'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'The platform did not report whether sharing succeeded.',
      ),
      findsOneWidget,
    );

  });

  testWidgets('share error is graceful', (tester) async {
    final trip = Trip(
      id: 'trip-1',
      name: 'Office',
      origin: 'Home',
      destination: 'Office',
      startDate: DateTime.utc(2026),
      distanceKm: 10,
    );
    final storage = FakeSummaryStorage()
      ..loadResult = StorageResult(
        status: StorageStatus.success,
        message: 'Loaded.',
        data: StoredTripDeskData(trips: [trip], expenses: []),
      );
    final provider = TripProvider(storage: storage);
    await provider.loadData();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          home: TripSummaryScreen(
            tripId: 'trip-1',
            shareText: (_) async => throw Exception('No target'),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.byTooltip('Share trip summary'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not share'), findsOneWidget);
  });
}

class FakeSummaryStorage extends StorageService {
  StorageResult<StoredTripDeskData> loadResult = StorageResult(
    status: StorageStatus.success,
    message: 'Loaded.',
    data: StoredTripDeskData(trips: [], expenses: []),
  );

  @override
  Future<StorageResult<StoredTripDeskData>> loadAll() async => loadResult;
}
