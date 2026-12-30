import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/calculation.dart';

class HistoryService {
  static const _key = 'rain_calculation_history';

  Future<List<RainCalculation>> load() async {
    final preferences = await SharedPreferences.getInstance();
    final encoded = preferences.getStringList(_key) ?? [];
    return encoded
        .map(
          (item) => RainCalculation.fromJson(
            jsonDecode(item) as Map<String, Object?>,
          ),
        )
        .toList();
  }

  Future<void> save(List<RainCalculation> calculations) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(
      _key,
      calculations.map((item) => jsonEncode(item.toJson())).toList(),
    );
  }
}
