import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:plateday/services/sticker_image_kernel.dart';
import 'package:plateday/services/u2netp_preprocess.dart';

void main() {
  test('applyMaskWithRefinements throws when foreground is completely empty', () {
    const w = 16;
    const h = 16;
    final rgba = Uint8List(w * h * 4)..fillRange(0, w * h * 4, 200);
    final emptyMask = Uint8List(w * h);

    expect(
      () => applyMaskWithRefinements(
        MaskApplyRequest(
          rgbaBytes: rgba,
          baseMask: emptyMask,
          width: w,
          height: h,
        ),
      ),
      throwsA(isA<FormatException>()),
    );
  });

  test('brush erase and restore modify mask and outline wraps contour', () {
    const w = 32;
    const h = 32;
    final rgba = Uint8List(w * h * 4);
    final baseMask = Uint8List(w * h);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = (y * w + x) * 4;
        rgba[i] = 220;
        rgba[i + 1] = 100;
        rgba[i + 2] = 60;
        rgba[i + 3] = 255;
        if (x >= 10 && x <= 21 && y >= 10 && y <= 21) {
          baseMask[y * w + x] = 255;
        }
      }
    }

    final refinedPng = applyMaskWithRefinements(
      MaskApplyRequest(
        rgbaBytes: rgba,
        baseMask: baseMask,
        width: w,
        height: h,
        strokes: const [
          MaskBrushStroke(points: [0.5, 0.5], radiusRatio: 0.1, isRestore: false),
          MaskBrushStroke(points: [0.15, 0.15], radiusRatio: 0.1, isRestore: true),
        ],
      ),
    );

    final refined = img.decodePng(refinedPng)!;
    expect(refined.getPixel(16, 16).a, 0); // 中心被擦除
    expect(refined.getPixel(5, 5).a, 255); // 左上被补回

    final sticker = buildStickerPngInIsolate(
      StickerKernelRequest(
        foregroundPngBytes: refinedPng,
        addWhiteBorder: true,
        borderWidth: 4,
      ),
    );
    final out = img.decodePng(sticker.pngBytes)!;
    expect(out.width, greaterThan(12));
    // 轮廓外扩区域应为纯白不透明
    expect(out.getPixel(5, 5).a, 255);
  });
}
