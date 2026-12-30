import 'package:material_ui/material_ui.dart';

import '../providers/trip_provider.dart';
import '../screens/expenses/add_edit_expense_screen.dart';
import '../screens/home/trip_home_screen.dart';
import '../screens/invalid_route_screen.dart';
import '../screens/trips/add_edit_trip_screen.dart';
import '../screens/trips/trip_details_screen.dart';
import '../screens/trips/trip_summary_screen.dart';
import '../screens/tools/rainwater_calculator_route.dart';
import '../screens/tools/rainwater_history_route.dart';
import '../screens/guide_screen.dart';

abstract final class AppRoutes {
  static const home = '/home';
  static const tripAdd = '/trip/add';
  static const tripEdit = '/trip/edit';
  static const tripDetails = '/trip/details';
  static const expenseAdd = '/expense/add';
  static const expenseEdit = '/expense/edit';
  static const tripSummary = '/trip/summary';
  static const calculator = '/calculator';
  static const history = '/history';
  static const guide = '/guide';

  static bool _hasExpenseForTrip(
    TripProvider? provider,
    String tripId,
    String expenseId,
  ) {
    if (provider == null) return false;
    return provider.expenses.any(
      (expense) =>
          expense.id == expenseId && expense.tripId == tripId,
    );
  }

  static Route<dynamic>? onGenerateRoute(
    RouteSettings settings,
    TripProvider? provider,
  ) {
    switch (settings.name) {
      case home:
        return _page(settings, const TripHomeScreen());
      case tripAdd:
        return _page(settings, const AddEditTripScreen());
      case tripEdit:
        final args = settings.arguments;
        if (args is! TripEditRouteArgs || args.tripId.isEmpty) {
          return _invalid(settings, 'Invalid trip edit request.');
        }

        if (!_hasTrip(provider, args.tripId)) {
          return _invalid(settings, 'This trip no longer exists.');
        }
        return _page(settings, AddEditTripScreen(tripId: args.tripId));
      case tripDetails:
        final args = settings.arguments;
        if (args is! TripDetailsRouteArgs || args.tripId.isEmpty) {
          return _invalid(settings, 'Invalid trip details request.');
        }
        if (!_hasTrip(provider, args.tripId)) {
          return _invalid(settings, 'This trip no longer exists.');
        }
        return _page(settings, TripDetailsScreen(tripId: args.tripId));
      case expenseAdd:
        final args = settings.arguments;
        if (args is! ExpenseEditRouteArgs || args.tripId.isEmpty) {
          return _invalid(settings, 'Invalid expense request.');
        }
        if (!_hasTrip(provider, args.tripId)) {
          return _invalid(settings, 'This trip no longer exists.');
        }
        return _page(
          settings,
          ExpenseFormScreen(tripId: args.tripId),
        );
      case expenseEdit:
        final args = settings.arguments;
        if (args is! ExpenseEditRouteArgs ||
            args.tripId.isEmpty ||
            args.expenseId == null ||
            args.expenseId!.isEmpty) {
          return _invalid(settings, 'Invalid expense edit request.');
        }
        if (!_hasTrip(provider, args.tripId)) {
          return _invalid(settings, 'This trip no longer exists.');
        }
        if (!_hasExpenseForTrip(
          provider,
          args.tripId,
          args.expenseId!,
        )) {
          return _invalid(settings, 'This expense no longer exists.');
        }
        return _page(
          settings,
          ExpenseFormScreen(
            tripId: args.tripId,
            expenseId: args.expenseId,
          ),
        );
      case tripSummary:
        final args = settings.arguments;
        if (args is! TripSummaryRouteArgs || args.tripId.isEmpty) {
          return _invalid(settings, 'Invalid trip summary request.');
        }
        if (!_hasTrip(provider, args.tripId)) {
          return _invalid(settings, 'This trip no longer exists.');
        }
        return _page(settings, TripSummaryScreen(tripId: args.tripId));
      case calculator:
        return _page(settings, const RainwaterCalculatorRoute());
      case history:
        return _page(settings, const RainwaterHistoryRoute());
      case guide:
        return _page(settings, const GuideScreen());
      default:
        return _invalid(settings, 'This screen does not exist.');
    }
  }

  static bool _hasTrip(TripProvider? provider, String tripId) {
    if (provider == null) return false;
    return provider.trips.any((trip) => trip.id == tripId);
  }

  static Route<dynamic> _page(RouteSettings settings, Widget child) {
    return MaterialPageRoute(
      settings: settings,
      builder: (_) => child,
    );
  }

  static Route<dynamic> _invalid(
    RouteSettings settings,
    String message,
  ) {
    return _page(
      settings,
      InvalidRouteScreen(message: message),
    );
  }
}

class TripEditRouteArgs {
  const TripEditRouteArgs({required this.tripId});

  final String tripId;
}

class TripDetailsRouteArgs {
  const TripDetailsRouteArgs({required this.tripId});

  final String tripId;
}

class ExpenseEditRouteArgs {
  const ExpenseEditRouteArgs({
    required this.tripId,
    this.expenseId,
  });

  final String tripId;
  final String? expenseId;
}

class TripSummaryRouteArgs {
  const TripSummaryRouteArgs({required this.tripId});

  final String tripId;
}
