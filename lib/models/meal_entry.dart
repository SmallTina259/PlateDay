/// 餐次分类。
enum MealType {
  breakfast('breakfast', '早餐'),
  lunch('lunch', '午餐'),
  dinner('dinner', '晚餐'),
  snack('snack', '加餐');

  const MealType(this.code, this.label);

  final String code;
  final String label;

  static MealType fromCode(String code) {
    return MealType.values.firstWhere(
      (e) => e.code == code,
      orElse: () => MealType.lunch,
    );
  }

  /// 按当前小时推荐默认餐次。
  static MealType suggestForHour(int hour) {
    if (hour >= 5 && hour < 10) return MealType.breakfast;
    if (hour >= 10 && hour < 15) return MealType.lunch;
    if (hour >= 17 && hour < 21) return MealType.dinner;
    return MealType.snack;
  }
}

/// 单条饮食贴纸记录。
class MealEntry {
  const MealEntry({
    required this.id,
    required this.dateKey,
    required this.createdAt,
    required this.mealType,
    required this.title,
    required this.note,
    required this.stickerWebpPath,
    required this.originalWebpPath,
    required this.rotationDeg,
    required this.width,
    required this.height,
  });

  final String id;

  /// 本地自然日索引，格式 YYYY-MM-DD。
  final String dateKey;
  final DateTime createdAt;
  final MealType mealType;
  final String title;
  final String note;
  final String stickerWebpPath;
  final String originalWebpPath;

  /// 手账贴纸的自然倾角（-4.0 ~ +4.0 度）。
  final double rotationDeg;
  final int width;
  final int height;

  Map<String, Object?> toMap() => {
    'id': id,
    'date_key': dateKey,
    'created_at': createdAt.millisecondsSinceEpoch,
    'meal_type': mealType.code,
    'title': title,
    'note': note,
    'sticker_path': stickerWebpPath,
    'original_path': originalWebpPath,
    'rotation_deg': rotationDeg,
    'width': width,
    'height': height,
  };

  factory MealEntry.fromMap(Map<String, Object?> map) {
    return MealEntry(
      id: map['id']! as String,
      dateKey: map['date_key']! as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at']! as int),
      mealType: MealType.fromCode(map['meal_type']! as String),
      title: (map['title'] as String?) ?? '',
      note: (map['note'] as String?) ?? '',
      stickerWebpPath: map['sticker_path']! as String,
      originalWebpPath: map['original_path']! as String,
      rotationDeg: (map['rotation_deg'] as num?)?.toDouble() ?? 0.0,
      width: (map['width'] as int?) ?? 0,
      height: (map['height'] as int?) ?? 0,
    );
  }
}
