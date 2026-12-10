import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

import 'u2netp_preprocess.dart';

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

/// 食物分割结果，包含默认阈值前景 PNG 及用于实时微调的原始 RGBA 与连续概率掩码。
class FoodSegmentationResult {
  const FoodSegmentationResult({
    required this.foregroundPngBytes,
    required this.subjects,
    required this.rgbaBytes,
    required this.baseMask,
    required this.width,
    required this.height,
  });

  final Uint8List foregroundPngBytes;
  final List<SegmentedSubject> subjects;

  /// 已纠正 EXIF 方向的源图 RGBA 字节（供微调画布复用，避免重复推理）。
  final Uint8List rgbaBytes;

  /// 模型输出的连续概率掩码（0..255，width * height）。
  final Uint8List baseMask;
  final int width;
  final int height;

  bool get hasMultipleSubjects => subjects.length > 1;
}

class FoodSegmentationException implements Exception {
  const FoodSegmentationException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => cause != null
      ? 'FoodSegmentationException: $message\n($cause)'
      : 'FoodSegmentationException: $message';
}

/// 跨平台纯离线食物主体分割服务（基于 LiteRT / TFLite + U²-Netp 轻量模型）。
class FoodSegmentationService {
  static const String _modelAssetPath = 'assets/models/u2netp.tflite';

  Future<Interpreter>? _interpreterFuture;

  Future<Interpreter> _getInterpreter() {
    return _interpreterFuture ??= Interpreter.fromAsset(
      _modelAssetPath,
      options: InterpreterOptions()..threads = 4,
    );
  }

  /// 从本地图片路径离线分割出食物主体，并返回可实时微调的连续掩码。
  Future<FoodSegmentationResult> segmentFromFile(String imagePath) async {
    final file = File(imagePath);
    if (!await file.exists()) {
      throw FoodSegmentationException('图片文件不存在: $imagePath');
    }

    try {
      final rawBytes = await file.readAsBytes();
      final prep = await compute(preprocessForU2NetP, rawBytes);

      final interpreter = await _getInterpreter();
      final mask320 = Float32List(u2netInputSize * u2netInputSize);
      interpreter.run(prep.inputTensor.buffer, mask320.buffer);

      final baseMask = await compute(
        buildUpscaledBaseMask,
        U2NetMaskBuildRequest(
          width: prep.width,
          height: prep.height,
          mask320: mask320,
        ),
      );

      final pngBytes = await compute(
        applyMaskWithRefinements,
        MaskApplyRequest(
          rgbaBytes: prep.rgbaBytes,
          baseMask: baseMask,
          width: prep.width,
          height: prep.height,
        ),
      );

      return FoodSegmentationResult(
        foregroundPngBytes: pngBytes,
        rgbaBytes: prep.rgbaBytes,
        baseMask: baseMask,
        width: prep.width,
        height: prep.height,
        subjects: [
          SegmentedSubject(
            startX: 0,
            startY: 0,
            width: prep.width,
            height: prep.height,
            pngBytes: pngBytes,
          ),
        ],
      );
    } on FoodSegmentationException {
      rethrow;
    } catch (e) {
      throw FoodSegmentationException('端侧食物分割失败', e);
    }
  }

  /// 基于已有的连续概率掩码，快速应用「边缘阈值」和「擦除/补回画笔」生成新前景 PNG。
  Future<Uint8List> refineForeground({
    required FoodSegmentationResult baseResult,
    required double threshold,
    required List<MaskBrushStroke> strokes,
  }) {
    return compute(
      applyMaskWithRefinements,
      MaskApplyRequest(
        rgbaBytes: baseResult.rgbaBytes,
        baseMask: baseResult.baseMask,
        width: baseResult.width,
        height: baseResult.height,
        threshold: threshold,
        strokes: strokes,
      ),
    );
  }

  Future<void> dispose() async {
    final future = _interpreterFuture;
    _interpreterFuture = null;
    if (future != null) {
      final interpreter = await future;
      interpreter.close();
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
