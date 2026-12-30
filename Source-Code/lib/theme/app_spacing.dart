import 'package:material_ui/material_ui.dart';

abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  static const EdgeInsets pagePadding = EdgeInsets.symmetric(
    horizontal: xl,
    vertical: xl,
  );
  static const EdgeInsets cardPadding = EdgeInsets.all(xl);
  static const EdgeInsets buttonPadding = EdgeInsets.symmetric(
    horizontal: xl,
    vertical: lg,
  );
}

abstract final class AppRadii {
  static const double small = 8;
  static const double medium = 12;
  static const double large = 20;
  static const double extraLarge = 28;
}

abstract final class AppSizes {
  static const double touchTarget = 48;
  static const double icon = 24;
  static const double navigationHeight = 72;
}
