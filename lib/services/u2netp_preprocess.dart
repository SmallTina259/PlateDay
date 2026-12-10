import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

const int u2netInputSize = 320;

/// 预处理结果：供 ONNX 推理的 NCHW Float32 张量 + 已纠正方向的 RGBA 源图字节。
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

/// 后处理入参：源图 RGBA + 模型输出的 320x320 显著性概率图。
class U2NetPostprocessRequest {
  const U2NetPostprocessRequest({
    required this.rgbaBytes,
    required this.width,
    required this.height,
    required this.mask320,
  });

  final Uint8List rgbaBytes;
  final int width;
  final int height;
  final Float32List mask320;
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

  // U2NetP 预处理：先除以最大像素值，再按 ImageNet 均值与标准差归一化（NCHW）
  const planeSize = u2netInputSize * u2netInputSize;
  final tensor = Float32List(3 * planeSize);
  const meanR = 0.485;
  const meanG = 0.456;
  const meanB = 0.406;
  const stdR = 0.229;
  const stdG = 0.224;
  const stdB = 0.225;

  var idx = 0;
  for (var y = 0; y < u2netInputSize; y++) {
    for (var x = 0; x < u2netInputSize; x++) {
      final p = resized.getPixel(x, y);
      final r = p.r / 255.0;
      final g = p.g / 255.0;
      final b = p.b / 255.0;
      tensor[idx] = (r - meanR) / stdR;
      tensor[planeSize + idx] = (g - meanG) / stdG;
      tensor[2 * planeSize + idx] = (b - meanB) / stdB;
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

/// 在后台 Isolate 中把 320x320 概率图归一化、双线性放大并写入源图 Alpha 通道。
Uint8List applyU2NetMaskToPng(U2NetPostprocessRequest req) {
  var minVal = double.infinity;
  var maxVal = double.negativeInfinity;
  for (final v in req.mask320) {
    if (v < minVal) minVal = v;
    if (v > maxVal) maxVal = v;
  }
  final range = (maxVal - minVal) > 1e-6 ? (maxVal - minVal) : 1.0;

  // 先生成 320x320 灰度掩码，再用双线性插值放大到源图尺寸，边缘更平滑
  final maskImg = img.Image(
    width: u2netInputSize,
    height: u2netInputSize,
    numChannels: 1,
  );
  var i = 0;
  for (var y = 0; y < u2netInputSize; y++) {
    for (var x = 0; x < u2netInputSize; x++) {
      final norm = ((req.mask320[i++] - minVal) / range).clamp(0.0, 1.0);
      // 软阈值去雾：过滤极淡背景噪点，保留边缘抗锯齿
      final clean = ((norm - 0.18) / (0.82 - 0.18)).clamp(0.0, 1.0);
      maskImg.setPixelR(x, y, (clean * 255).round());
    }
  }

  final upscaledMask = img.copyResize(
    maskImg,
    width: req.width,
    height: req.height,
    interpolation: img.Interpolation.linear,
  );

  final out = img.Image.fromBytes(
    width: req.width,
    height: req.height,
    bytes: req.rgbaBytes.buffer,
    numChannels: 4,
  );

  var foregroundPixels = 0;
  for (var y = 0; y < req.height; y++) {
    for (var x = 0; x < req.width; x++) {
      final alpha = upscaledMask.getPixel(x, y).r.toInt();
      if (alpha > 24) foregroundPixels++;
      final p = out.getPixel(x, y);
      out.setPixelRgba(x, y, p.r, p.g, p.b, alpha);
    }
  }

  if (foregroundPixels < math.max(64, (req.width * req.height * 0.002).round())) {
    throw const FormatException('未在图片中识别到清晰的食物主体');
  }

  return Uint8List.fromList(img.encodePng(out, level: 2));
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
