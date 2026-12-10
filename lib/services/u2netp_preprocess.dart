import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

const int u2netInputSize = 320;

/// 单条手绘微调笔画（使用 0..1 归一化坐标，避免不同分辨率错位）。
class MaskBrushStroke {
  const MaskBrushStroke({
    required this.points,
    required this.radiusRatio,
    required this.isRestore,
  });

  /// 连续点位 [x0, y0, x1, y1, ...]，取值范围 0.0 ~ 1.0。
  final List<double> points;

  /// 画笔半径占图像宽度的比例。
  final double radiusRatio;

  /// true = 补回原图前景；false = 擦掉多余区域。
  final bool isRestore;
}

class U2NetPreprocessOutput {
  const U2NetPreprocessOutput({
    required this.inputTensor,
    required this.rgbaBytes,
    required this.width,
    required this.height,
  });

  final Float32List inputTensor;
  final Uint8List rgbaBytes;
  final int width;
  final int height;
}

class U2NetMaskBuildRequest {
  const U2NetMaskBuildRequest({
    required this.width,
    required this.height,
    required this.mask320,
  });

  final int width;
  final int height;
  final Float32List mask320;
}

class MaskApplyRequest {
  const MaskApplyRequest({
    required this.rgbaBytes,
    required this.baseMask,
    required this.width,
    required this.height,
    this.threshold = 0.22,
    this.strokes = const [],
  });

  final Uint8List rgbaBytes;
  final Uint8List baseMask;
  final int width;
  final int height;

  /// 边缘松紧阈值（0.05 ~ 0.65，越高越收紧，越低越保留浅色边缘）。
  final double threshold;
  final List<MaskBrushStroke> strokes;
}

/// 在后台 Isolate 中完成图片解码、EXIF 方向纠正、缩放与 U2NetP NCHW 归一化。
U2NetPreprocessOutput preprocessForU2NetP(Uint8List rawImageBytes) {
  final decoded = img.decodeImage(rawImageBytes);
  if (decoded == null) {
    throw const FormatException('无法解码图片文件');
  }

  final oriented = img.bakeOrientation(decoded);
  final workImage = _capMaxDimension(oriented, 1024);
  final resized = img.copyResize(
    workImage,
    width: u2netInputSize,
    height: u2netInputSize,
    interpolation: img.Interpolation.linear,
  );

  const planeSize = u2netInputSize * u2netInputSize;
  final tensor = Float32List(3 * planeSize);
  var idx = 0;
  for (var y = 0; y < u2netInputSize; y++) {
    for (var x = 0; x < u2netInputSize; x++) {
      final p = resized.getPixel(x, y);
      tensor[idx] = (p.r / 255.0 - 0.485) / 0.229;
      tensor[planeSize + idx] = (p.g / 255.0 - 0.456) / 0.224;
      tensor[2 * planeSize + idx] = (p.b / 255.0 - 0.406) / 0.225;
      idx++;
    }
  }

  final rgba = workImage.convert(numChannels: 4);
  return U2NetPreprocessOutput(
    inputTensor: tensor,
    rgbaBytes: Uint8List.fromList(rgba.toUint8List()),
    width: rgba.width,
    height: rgba.height,
  );
}

/// 将 320x320 模型概率图归一化并双线性放大到源图尺寸，返回 0..255 连续概率掩码。
Uint8List buildUpscaledBaseMask(U2NetMaskBuildRequest req) {
  var minVal = double.infinity;
  var maxVal = double.negativeInfinity;
  for (final v in req.mask320) {
    if (v < minVal) minVal = v;
    if (v > maxVal) maxVal = v;
  }
  final range = (maxVal - minVal) > 1e-6 ? (maxVal - minVal) : 1.0;

  final maskImg = img.Image(
    width: u2netInputSize,
    height: u2netInputSize,
    numChannels: 1,
  );
  var i = 0;
  for (var y = 0; y < u2netInputSize; y++) {
    for (var x = 0; x < u2netInputSize; x++) {
      final norm = ((req.mask320[i++] - minVal) / range).clamp(0.0, 1.0);
      maskImg.setPixelR(x, y, (norm * 255).round());
    }
  }

  final upscaled = img.copyResize(
    maskImg,
    width: req.width,
    height: req.height,
    interpolation: img.Interpolation.linear,
  );

  final out = Uint8List(req.width * req.height);
  var k = 0;
  for (var y = 0; y < req.height; y++) {
    for (var x = 0; x < req.width; x++) {
      out[k++] = upscaled.getPixel(x, y).r.toInt();
    }
  }
  return out;
}

/// 根据「边缘阈值」与「手绘擦除/补回笔画」快速合成带透明通道的新前景 PNG。
Uint8List applyMaskWithRefinements(MaskApplyRequest req) {
  final w = req.width;
  final h = req.height;
  final low = req.threshold.clamp(0.02, 0.75);
  final high = (low + 0.35).clamp(low + 0.1, 0.98);
  final span = high - low;

  final alphaMap = Uint8List(w * h);
  for (var i = 0; i < alphaMap.length; i++) {
    final norm = req.baseMask[i] / 255.0;
    final clean = ((norm - low) / span).clamp(0.0, 1.0);
    alphaMap[i] = (clean * 255).round();
  }

  for (final stroke in req.strokes) {
    _paintStrokeOnMask(alphaMap, w, h, stroke);
  }

  final rgbaCopy = Uint8List.fromList(req.rgbaBytes);
  var foregroundPixels = 0;
  for (var i = 0; i < alphaMap.length; i++) {
    final a = alphaMap[i];
    if (a > 24) foregroundPixels++;
    rgbaCopy[i * 4 + 3] = a;
  }

  if (foregroundPixels == 0) {
    throw const FormatException('当前没有保留任何食物前景，请调低边缘松紧或点重置');
  }

  final out = img.Image.fromBytes(
    width: w,
    height: h,
    bytes: rgbaCopy.buffer,
    numChannels: 4,
  );
  return Uint8List.fromList(img.encodePng(out, level: 2));
}

void _paintStrokeOnMask(
  Uint8List alphaMap,
  int w,
  int h,
  MaskBrushStroke stroke,
) {
  final pts = stroke.points;
  if (pts.length < 2) return;
  final radius = math.max(3, (stroke.radiusRatio * w).round());
  final r2 = radius * radius;
  final value = stroke.isRestore ? 255 : 0;

  void stampCircle(int cx, int cy) {
    final minX = math.max(0, cx - radius);
    final maxX = math.min(w - 1, cx + radius);
    final minY = math.max(0, cy - radius);
    final maxY = math.min(h - 1, cy + radius);
    for (var y = minY; y <= maxY; y++) {
      final dy = y - cy;
      final row = y * w;
      for (var x = minX; x <= maxX; x++) {
        final dx = x - cx;
        if (dx * dx + dy * dy <= r2) {
          alphaMap[row + x] = value;
        }
      }
    }
  }

  var prevX = (pts[0] * w).round();
  var prevY = (pts[1] * h).round();
  stampCircle(prevX, prevY);

  final step = math.max(1.0, radius * 0.4);
  for (var i = 2; i + 1 < pts.length; i += 2) {
    final nextX = (pts[i] * w).round();
    final nextY = (pts[i + 1] * h).round();
    final dx = (nextX - prevX).toDouble();
    final dy = (nextY - prevY).toDouble();
    final dist = math.sqrt(dx * dx + dy * dy);
    final segments = math.max(1, (dist / step).ceil());
    for (var s = 1; s <= segments; s++) {
      final t = s / segments;
      stampCircle(
        (prevX + (nextX - prevX) * t).round(),
        (prevY + (nextY - prevY) * t).round(),
      );
    }
    prevX = nextX;
    prevY = nextY;
  }
}

img.Image _capMaxDimension(img.Image src, int maxDim) {
  if (src.width <= maxDim && src.height <= maxDim) return src;
  if (src.width >= src.height) {
    return img.copyResize(
      src,
      width: maxDim,
      interpolation: img.Interpolation.average,
    );
  }
  return img.copyResize(
    src,
    height: maxDim,
    interpolation: img.Interpolation.average,
  );
}
