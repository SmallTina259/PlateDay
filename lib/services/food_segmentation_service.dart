import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_subject_segmentation/google_mlkit_subject_segmentation.dart';

/// 单个被分割出来的食物主体（透明背景 PNG 字节）。
class SegmentedSubject {
  const SegmentedSubject({
    required this.startX,
    required this.startY,
    required this.width,
    required this.height,
    required this.pngBytes,
  });

  final int startX;
  final int startY;
  final int width;
  final int height;
  final Uint8List pngBytes;

  int get area => width * height;
}

/// 食物分割结果，包含合并后的完整前景图以及拆分后的独立主体列表。
class FoodSegmentationResult {
  const FoodSegmentationResult({
    required this.foregroundPngBytes,
    required this.subjects,
  });

  /// 整张图中所有前景主体合并后的透明背景 PNG。
  final Uint8List foregroundPngBytes;

  /// 按面积从大到小排序的独立主体列表（多盘菜场景可用于点选）。
  final List<SegmentedSubject> subjects;

  /// 默认优先返回合并前景；也可按需取最大主体。
  bool get hasMultipleSubjects => subjects.length > 1;
}

class FoodSegmentationException implements Exception {
  const FoodSegmentationException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => 'FoodSegmentationException: $message';
}

/// 双端系统级食物主体分割服务。
///
/// - Android：基于 Google ML Kit Subject Segmentation（离线端侧推理）
/// - iOS：预留系统 Vision (`VNGenerateForegroundInstanceMaskRequest`) 桥接通道
class FoodSegmentationService {
  static const MethodChannel _iosVisionChannel = MethodChannel(
    'com.smalltina259.plateday/vision_segmentation',
  );

  SubjectSegmenter? _androidSegmenter;

  SubjectSegmenter _getAndroidSegmenter() {
    return _androidSegmenter ??= SubjectSegmenter(
      options: SubjectSegmenterOptions(
        enableForegroundBitmap: true,
        enableForegroundConfidenceMask: false,
        enableMultipleSubjects: SubjectResultOptions(
          enableConfidenceMask: false,
          enableSubjectBitmap: true,
        ),
      ),
    );
  }

  /// 从本地图片路径分割出食物主体。
  Future<FoodSegmentationResult> segmentFromFile(String imagePath) async {
    final file = File(imagePath);
    if (!await file.exists()) {
      throw FoodSegmentationException('图片文件不存在: $imagePath');
    }

    if (Platform.isAndroid) {
      return _segmentOnAndroid(imagePath);
    }
    if (Platform.isIOS) {
      return _segmentOnIos(imagePath);
    }
    throw const FoodSegmentationException('当前平台不支持系统级图像分割');
  }

  Future<FoodSegmentationResult> _segmentOnAndroid(String imagePath) async {
    try {
      final inputImage = InputImage.fromFilePath(imagePath);
      final result = await _getAndroidSegmenter().processImage(inputImage);

      final subjects = result.subjects
          .where((s) => s.bitmap != null && s.width > 0 && s.height > 0)
          .map(
            (s) => SegmentedSubject(
              startX: s.startX,
              startY: s.startY,
              width: s.width,
              height: s.height,
              pngBytes: s.bitmap!,
            ),
          )
          .toList()
        ..sort((a, b) => b.area.compareTo(a.area));

      final foreground = result.foregroundBitmap ??
          (subjects.isNotEmpty ? subjects.first.pngBytes : null);
      if (foreground == null) {
        throw const FoodSegmentationException('未在图片中识别到清晰的食物主体');
      }

      return FoodSegmentationResult(
        foregroundPngBytes: foreground,
        subjects: subjects,
      );
    } on FoodSegmentationException {
      rethrow;
    } catch (e) {
      throw FoodSegmentationException('Android 主体分割失败，请确认设备已就绪 ML Kit 模型', e);
    }
  }

  Future<FoodSegmentationResult> _segmentOnIos(String imagePath) async {
    try {
      final bytes = await _iosVisionChannel.invokeMethod<Uint8List>(
        'segmentForeground',
        {'imagePath': imagePath},
      );
      if (bytes == null || bytes.isEmpty) {
        throw const FoodSegmentationException('未在图片中识别到清晰的食物主体');
      }
      return FoodSegmentationResult(
        foregroundPngBytes: bytes,
        subjects: const [],
      );
    } on MissingPluginException catch (e) {
      throw FoodSegmentationException('iOS Vision 原生桥接尚未配置', e);
    } catch (e) {
      throw FoodSegmentationException('iOS 主体分割失败', e);
    }
  }

  Future<void> dispose() async {
    final segmenter = _androidSegmenter;
    _androidSegmenter = null;
    if (segmenter != null) {
      await segmenter.close();
    }
  }
}

final foodSegmentationServiceProvider = Provider<FoodSegmentationService>((ref) {
  final service = FoodSegmentationService();
  ref.onDispose(() {
    service.dispose();
  });
  return service;
});
