import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import 'sticker_image_kernel.dart';

/// 贴纸与原图均已压缩为 WebP 并落盘后的结果。
class SavedStickerAssets {
  const SavedStickerAssets({
    required this.id,
    required this.stickerWebpPath,
    required this.originalWebpPath,
    required this.width,
    required this.height,
  });

  final String id;
  final String stickerWebpPath;
  final String originalWebpPath;
  final int width;
  final int height;
}

/// 内存中实时预览用的贴纸结果（例如在工作台切换「白边开关」时）。
class StickerPreviewResult {
  const StickerPreviewResult({
    required this.bytes,
    required this.width,
    required this.height,
  });

  final Uint8List bytes;
  final int width;
  final int height;
}

/// 负责贴纸加工（裁切留白 + 纯白外描边）以及原图/贴纸的 WebP 压缩落盘。
class StickerProcessorService {
  StickerProcessorService({Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final Uuid _uuid;

  /// 生成用于工作台实时预览的贴纸字节（不写磁盘）。
  Future<StickerPreviewResult> renderPreview({
    required Uint8List foregroundPngBytes,
    bool addWhiteBorder = true,
    int borderWidth = 14,
    int maxDimension = 768,
  }) async {
    final output = await compute(
      buildStickerPngInIsolate,
      StickerKernelRequest(
        foregroundPngBytes: foregroundPngBytes,
        addWhiteBorder: addWhiteBorder,
        borderWidth: borderWidth,
        maxDimension: maxDimension,
      ),
    );
    return StickerPreviewResult(
      bytes: output.pngBytes,
      width: output.width,
      height: output.height,
    );
  }

  /// 将分割出的食物前景加工成贴纸，并与原图一起压缩为 WebP 写入应用私有目录。
  Future<SavedStickerAssets> saveStickerAndOriginalAsWebp({
    required String sourceOriginalPath,
    required Uint8List foregroundPngBytes,
    bool addWhiteBorder = true,
    int borderWidth = 14,
    int stickerMaxDimension = 768,
    int stickerWebpQuality = 88,
    int originalMaxDimension = 1440,
    int originalWebpQuality = 82,
  }) async {
    final id = _uuid.v4();
    final dirs = await _ensureAssetDirectories();

    final kernelOutput = await compute(
      buildStickerPngInIsolate,
      StickerKernelRequest(
        foregroundPngBytes: foregroundPngBytes,
        addWhiteBorder: addWhiteBorder,
        borderWidth: borderWidth,
        maxDimension: stickerMaxDimension,
      ),
    );

    final stickerWebpPath = p.join(dirs.stickersDir.path, '$id.webp');
    final stickerWebpBytes = await FlutterImageCompress.compressWithList(
      kernelOutput.pngBytes,
      format: CompressFormat.webp,
      quality: stickerWebpQuality,
    );
    await File(stickerWebpPath).writeAsBytes(stickerWebpBytes, flush: true);

    final originalWebpPath = p.join(dirs.originalsDir.path, '$id.webp');
    final compressedOriginal = await FlutterImageCompress.compressAndGetFile(
      sourceOriginalPath,
      originalWebpPath,
      format: CompressFormat.webp,
      quality: originalWebpQuality,
      minWidth: originalMaxDimension,
      minHeight: originalMaxDimension,
    );
    if (compressedOriginal == null) {
      throw StateError('原图压缩为 WebP 失败: $sourceOriginalPath');
    }

    return SavedStickerAssets(
      id: id,
      stickerWebpPath: stickerWebpPath,
      originalWebpPath: compressedOriginal.path,
      width: kernelOutput.width,
      height: kernelOutput.height,
    );
  }

  /// 删除记录时同步清理对应的贴纸和原图 WebP 文件。
  Future<void> deleteAssets({
    required String stickerWebpPath,
    required String originalWebpPath,
  }) async {
    for (final filePath in [stickerWebpPath, originalWebpPath]) {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
      }
    }
  }

  Future<({Directory stickersDir, Directory originalsDir})>
      _ensureAssetDirectories() async {
    final appDir = await getApplicationDocumentsDirectory();
    final root = Directory(p.join(appDir.path, 'plateday'));
    final stickersDir = Directory(p.join(root.path, 'stickers'));
    final originalsDir = Directory(p.join(root.path, 'originals'));

    if (!await stickersDir.exists()) {
      await stickersDir.create(recursive: true);
    }
    if (!await originalsDir.exists()) {
      await originalsDir.create(recursive: true);
    }
    return (stickersDir: stickersDir, originalsDir: originalsDir);
  }
}

final stickerProcessorServiceProvider = Provider<StickerProcessorService>(
  (ref) => StickerProcessorService(),
);
