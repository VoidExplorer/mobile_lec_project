import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/habit_tip.dart';

class HabitTipService {
  static const _assetPath = 'assets/data/habit_tips.json';

  static Future<List<HabitTip>> loadTips({AssetBundle? assetBundle}) async {
    final bundle = assetBundle ?? rootBundle;
    final jsonString = await bundle.loadString(_assetPath);
    final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
    final tipsJson = decoded['tips'] as List<dynamic>;

    return tipsJson
        .map((item) => HabitTip.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
