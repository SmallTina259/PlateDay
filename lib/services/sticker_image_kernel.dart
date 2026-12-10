import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Isolate 入参：原始透明前景 PNG 字节与贴纸加工参数。
class StickerKernelRequest {
  const StickerKernelRequest({
    required this.foregroundPngBytes,
    this.maxDimension = 768,
    this.addWhiteBorder = true,
    this.borderWidth = 14,
    this.alphaThreshold = 24,
  });

  final Uint8List foregroundPngBytes;
  final int maxDimension;
  final bool addWhiteBorder;
  final int borderWidth;
  final int alphaThreshold;
}

/// Isolate 出参：加工后的透明 PNG 字节及最终宽高。
class StickerKernelOutput {
  const StickerKernelOutput({
    required this.pngBytes,
    required this.width,
    required this.height,
  });

  final Uint8List pngBytes;
  final int width;
  final int height;
}

/// 在后台 Isolate 中执行：裁切透明留白 -> 等比缩放 -> 叠加纯白贴纸外描边。
StickerKernelOutput buildStickerPngInIsolate(StickerKernelRequest req) {
  final decoded = img.decodePng(req.foregroundPngBytes);
  if (decoded == null) {
    throw const FormatException('无法解码分割后的前景 PNG 图像');
  }

  final trimmed = _trimTransparentBounds(decoded, req.alphaThreshold);
  final resized = _resizeToMaxDimension(trimmed, req.maxDimension);

  final finalImage = req.addWhiteBorder && req.borderWidth > 0
      ? _applyWhiteOutline(resized, req.borderWidth, req.alphaThreshold)
      : resized;

  final pngBytes = Uint8List.fromList(img.encodePng(finalImage, level: 3));
  return StickerKernelOutput(
    pngBytes: pngBytes,
    width: finalImage.width,
    height: finalImage.height,
  );
}

img.Image _trimTransparentBounds(img.Image src, int alphaThreshold) {
  var minX = src.width;
  var minY = src.height;
  var maxX = -1;
  var maxY = -1;

  for (var y = 0; y < src.height; y++) {
    for (var x = 0; x < src.width; x++) {
      if (src.getPixel(x, y).a > alphaThreshold) {
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
      }
    }
  }

  if (maxX < minX || maxY < minY) {
    return src;
  }

  return img.copyCrop(
    src,
    x: minX,
    y: minY,
    width: maxX - minX + 1,
    height: maxY - minY + 1,
  );
}

img.Image _resizeToMaxDimension(img.Image src, int maxDimension) {
  if (src.width <= maxDimension && src.height <= maxDimension) {
    return src;
  }
  if (src.width >= src.height) {
    return img.copyResize(
      src,
      width: maxDimension,
      interpolation: img.Interpolation.average,
    );
  }
  return img.copyResize(
    src,
    height: maxDimension,
    interpolation: img.Interpolation.average,
  );
}

/// 对 Alpha 通道做圆形膨胀，生成圆润平滑的纯白贴纸描边，再叠绘原前景图。
img.Image _applyWhiteOutline(img.Image src, int radius, int alphaThreshold) {
  final pad = radius + 2;
  final outW = src.width + pad * 2;
  final outH = src.height + pad * 2;

  // 提取二值前景掩码用于快速膨胀计算
  final mask = Uint8List(outW * outH);
  for (var y = 0; y < src.height; y++) {
    final rowOffset = (y + pad) * outW + pad;
    for (var x = 0; x < src.width; x++) {
      if (src.getPixel(x, y).a > alphaThreshold) {
        mask[rowOffset + x] = 1;
      }
    }
  }

  // 预计算圆形核偏移表
  final offsets = <int>[];
  final r2 = radius * radius;
  for (var dy = -radius; dy <= radius; dy++) {
    for (var dx = -radius; dx <= radius; dx++) {
      if (dx * dx + dy * dy <= r2) {
        offsets
          ..add(dx)
          ..add(dy);
      }
    }
  }

  final out = img.Image(width: outW, height: outH, numChannels: 4);
  for (var y = 0; y < outH; y++) {
    final row = y * outW;
    for (var x = 0; x < outW; x++) {
      if (mask[row + x] != 1) continue;
      out.setPixelRgba(x, y, 255, 255, 255, 255);
      final isEdge = (x == 0 || mask[row + x - 1] == 0) ||
          (x == outW - 1 || mask[row + x + 1] == 0) ||
          (y == 0 || mask[row - outW + x] == 0) ||
          (y == outH - 1 || mask[row + outW + x] == 0);
      if (!isEdge) continue;
      for (var i = 0; i < offsets.length; i += 2) {
        final nx = x + offsets[i];
        final ny = y + offsets[i + 1];
        if (nx >= 0 && nx < outW && ny >= 0 && ny < outH) {
          out.setPixelRgba(nx, ny, 255, 255, 255, 255);
        }
      }
    }
  }

  // 将原食物主体带抗锯齿边缘完整叠绘到白色描边之上
  img.compositeImage(out, src, dstX: pad, dstY: pad);
  return out;
}
