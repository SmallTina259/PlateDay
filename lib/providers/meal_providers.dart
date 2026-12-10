import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/meal_database.dart';
import '../models/meal_entry.dart';
import '../services/sticker_processor_service.dart';
import '../utils/chinese_date_format.dart';

final mealDatabaseProvider = Provider<MealDatabase>((ref) {
  final db = MealDatabase();
  ref.onDispose(() {
    db.close();
  });
  return db;
});

/// 全局设置：是否默认开启贴纸纯白描边、是否随机自然倾角。
class UserPreferences {
  const UserPreferences({
    this.defaultWhiteBorder = true,
    this.enableNaturalTilt = true,
  });

  final bool defaultWhiteBorder;
  final bool enableNaturalTilt;

  UserPreferences copyWith({
    bool? defaultWhiteBorder,
    bool? enableNaturalTilt,
  }) {
    return UserPreferences(
      defaultWhiteBorder: defaultWhiteBorder ?? this.defaultWhiteBorder,
      enableNaturalTilt: enableNaturalTilt ?? this.enableNaturalTilt,
    );
  }
}

class UserPreferencesNotifier extends AsyncNotifier<UserPreferences> {
  static const _kWhiteBorder = 'pref_default_white_border';
  static const _kNaturalTilt = 'pref_enable_natural_tilt';

  @override
  Future<UserPreferences> build() async {
    final prefs = await SharedPreferences.getInstance();
    return UserPreferences(
      defaultWhiteBorder: prefs.getBool(_kWhiteBorder) ?? true,
      enableNaturalTilt: prefs.getBool(_kNaturalTilt) ?? true,
    );
  }

  Future<void> setWhiteBorder(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kWhiteBorder, value);
    final current = state.value ?? const UserPreferences();
    state = AsyncData(current.copyWith(defaultWhiteBorder: value));
  }

  Future<void> setNaturalTilt(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kNaturalTilt, value);
    final current = state.value ?? const UserPreferences();
    state = AsyncData(current.copyWith(enableNaturalTilt: value));
  }
}

final userPreferencesProvider =
    AsyncNotifierProvider<UserPreferencesNotifier, UserPreferences>(
      UserPreferencesNotifier.new,
    );

/// 今日日期的饮食记录列表。
final todayMealsProvider = FutureProvider<List<MealEntry>>((ref) async {
  final db = ref.watch(mealDatabaseProvider);
  return db.getMealsByDate(formatDateKey(DateTime.now()));
});

/// 本月（YYYY-MM）的全部饮食记录列表。
final currentMonthMealsProvider = FutureProvider<List<MealEntry>>((ref) async {
  final db = ref.watch(mealDatabaseProvider);
  return db.getMealsByMonth(formatYearMonth(DateTime.now()));
});

/// 全部贴纸总数。
final totalMealCountProvider = FutureProvider<int>((ref) async {
  final db = ref.watch(mealDatabaseProvider);
  return db.getTotalCount();
});

/// 饮食记录写入与删除动作封装。
class MealActions {
  MealActions(this._ref);

  final Ref _ref;
  final _random = math.Random();

  Future<MealEntry> addMeal({
    required SavedStickerAssets assets,
    required MealType mealType,
    required String title,
    required String note,
  }) async {
    final now = DateTime.now();
    final prefs =
        _ref.read(userPreferencesProvider).value ?? const UserPreferences();
    final tilt = prefs.enableNaturalTilt
        ? (_random.nextDouble() * 8.0) - 4.0
        : 0.0;

    final entry = MealEntry(
      id: assets.id,
      dateKey: formatDateKey(now),
      createdAt: now,
      mealType: mealType,
      title: title.trim().isEmpty ? mealType.label : title.trim(),
      note: note.trim(),
      stickerWebpPath: assets.stickerWebpPath,
      originalWebpPath: assets.originalWebpPath,
      rotationDeg: tilt,
      width: assets.width,
      height: assets.height,
    );

    await _ref.read(mealDatabaseProvider).insertMeal(entry);
    _invalidateAll();
    return entry;
  }

  Future<void> deleteMeal(MealEntry entry) async {
    await _ref.read(mealDatabaseProvider).deleteMeal(entry.id);
    await _ref.read(stickerProcessorServiceProvider).deleteAssets(
      stickerWebpPath: entry.stickerWebpPath,
      originalWebpPath: entry.originalWebpPath,
    );
    _invalidateAll();
  }

  void _invalidateAll() {
    _ref.invalidate(todayMealsProvider);
    _ref.invalidate(currentMonthMealsProvider);
    _ref.invalidate(totalMealCountProvider);
  }
}

final mealActionsProvider = Provider<MealActions>(MealActions.new);
