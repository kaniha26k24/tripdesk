import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tripdesk/app.dart';
import 'package:tripdesk/main.dart';
import 'package:tripdesk/providers/trip_provider.dart';
import 'package:tripdesk/routes/app_routes.dart';
import 'package:tripdesk/services/storage_result.dart';
import 'package:tripdesk/services/storage_service.dart';

void main() {
  testWidgets('App shell renders navigation', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => TripProvider(),
        child: const TripdeskApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('tripdesk'), findsOneWidget);
    expect(find.text('Calculate'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Guide'), findsOneWidget);
  });

  testWidgets('Calculator validates required values', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => TripProvider(),
        child: const TripdeskApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Calculate'));
    await tester.pump();
    await tester.tap(find.text('Calculate and save'));
    await tester.pump();
    expect(find.text('Enter a valid roof area'), findsOneWidget);
  });

  testWidgets('Root starts with provider and loaded content', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const TripdeskRoot());
    await tester.pumpAndSettle();
    expect(find.text('tripdesk'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('Startup error can retry and show content', (tester) async {
    final storage = FakeStartupStorage();
    final provider = TripProvider(storage: storage);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const TripdeskApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Trip data could not be loaded'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    storage.loadResult = StorageResult(
      status: StorageStatus.success,
      message: 'Loaded.',
      data: StoredTripDeskData(trips: [], expenses: []),
    );
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('tripdesk'), findsOneWidget);
    expect(find.text('Trip data could not be loaded'), findsNothing);
  });

  testWidgets('Deleted trip route shows unavailable screen', (tester) async {
    final provider = TripProvider(storage: FakeStartupStorage());
    final route = AppRoutes.onGenerateRoute(
      const RouteSettings(
        name: AppRoutes.tripDetails,
        arguments: TripDetailsRouteArgs(tripId: 'deleted-trip'),
      ),
      provider,
    );
    expect(route, isNotNull);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) =>
              (route as MaterialPageRoute<dynamic>).builder(context),
        ),
      ),
    );
    expect(find.text('This trip no longer exists.'), findsOneWidget);
    expect(find.text('Go to Home'), findsOneWidget);
  });
}

class FakeStartupStorage extends StorageService {
  StorageResult<StoredTripDeskData> loadResult = StorageResult(
    status: StorageStatus.failure,
    message: 'Saved data could not be read.',
  );

  @override
  Future<StorageResult<StoredTripDeskData>> loadAll() async => loadResult;
}
