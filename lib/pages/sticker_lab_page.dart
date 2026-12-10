import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../services/food_segmentation_service.dart';
import '../services/sticker_processor_service.dart';
import '../theme/plateday_theme.dart';
import 'sticker_lab_widgets.dart';

/// 拍照 / 选图 -> AI 食物分割 -> 白边预览 -> 保存 WebP 贴纸实测页。
class StickerLabPage extends ConsumerStatefulWidget {
  const StickerLabPage({super.key});

  @override
  ConsumerState<StickerLabPage> createState() => _StickerLabPageState();
}

class _StickerLabPageState extends ConsumerState<StickerLabPage> {
  final _picker = ImagePicker();

  bool _isBusy = false;
  String _busyLabel = '';
  String? _errorMessage;
  String? _sourceImagePath;
  FoodSegmentationResult? _segResult;
  int _selectedSubjectIndex = -1; // -1 表示合并前景，>= 0 表示独立主体
  bool _addWhiteBorder = true;
  Uint8List? _previewBytes;
  String? _metaSummary;

  Uint8List? get _activeForegroundBytes {
    final res = _segResult;
    if (res == null) return null;
    if (_selectedSubjectIndex >= 0 &&
        _selectedSubjectIndex < res.subjects.length) {
      return res.subjects[_selectedSubjectIndex].pngBytes;
    }
    return res.foregroundPngBytes;
  }

  Future<void> _pickAndSegment(ImageSource source) async {
    final picked = await _picker.pickImage(source: source);
    if (picked == null || !mounted) return;

    setState(() {
      _isBusy = true;
      _busyLabel = '正在用端侧模型分割食物主体…';
      _errorMessage = null;
      _sourceImagePath = picked.path;
      _segResult = null;
      _previewBytes = null;
      _metaSummary = null;
      _selectedSubjectIndex = -1;
    });

    final sw = Stopwatch()..start();
    try {
      final seg = await ref
          .read(foodSegmentationServiceProvider)
          .segmentFromFile(picked.path);
      sw.stop();
      if (!mounted) return;
      _segResult = seg;
      await _refreshPreview(segMs: sw.elapsedMilliseconds);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _errorMessage = e.toString();
      });
    }
  }

  Future<void> _refreshPreview({int? segMs}) async {
    final fg = _activeForegroundBytes;
    if (fg == null) return;
    setState(() {
      _isBusy = true;
      _busyLabel = '正在生成贴纸预览…';
    });

    try {
      final preview = await ref
          .read(stickerProcessorServiceProvider)
          .renderPreview(
            foregroundPngBytes: fg,
            addWhiteBorder: _addWhiteBorder,
          );
      if (!mounted) return;
      final segInfo = segMs != null ? '分割耗时 ${segMs}ms · ' : '';
      final count = _segResult?.subjects.length ?? 0;
      setState(() {
        _isBusy = false;
        _previewBytes = preview.bytes;
        _metaSummary =
            '$segInfo尺寸 ${preview.width}×${preview.height} · 检测到 $count 个主体';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _errorMessage = '贴纸渲染失败：$e';
      });
    }
  }

  Future<void> _saveWebp() async {
    final src = _sourceImagePath;
    final fg = _activeForegroundBytes;
    if (src == null || fg == null) return;

    setState(() {
      _isBusy = true;
      _busyLabel = '正在压缩为 WebP 并落盘…';
    });

    try {
      final saved = await ref
          .read(stickerProcessorServiceProvider)
          .saveStickerAndOriginalAsWebp(
            sourceOriginalPath: src,
            foregroundPngBytes: fg,
            addWhiteBorder: _addWhiteBorder,
          );
      final stickerKb =
          (await File(saved.stickerWebpPath).length() / 1024).toStringAsFixed(1);
      final origKb =
          (await File(saved.originalWebpPath).length() / 1024).toStringAsFixed(1);
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _metaSummary = '已存 WebP：贴纸 ${stickerKb}KB · 原图 ${origKb}KB';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已保存 WebP 贴纸（${stickerKb}KB）')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isBusy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('保存失败：$e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final subjects = _segResult?.subjects ?? const [];
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(LucideIcons.sparkles, size: 15, color: PlateColors.clay),
                  SizedBox(width: 6),
                  Text(
                    'PlateDay · 分割实测',
                    style: TextStyle(fontSize: 13, color: PlateColors.tertiary),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                '食物贴纸实验台',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: PlateColors.ink,
                ),
              ),
              const SizedBox(height: 18),
              Expanded(
                child: StickerPreviewCard(
                  isBusy: _isBusy,
                  busyLabel: _busyLabel,
                  previewBytes: _previewBytes,
                  errorMessage: _errorMessage,
                  metaSummary: _metaSummary,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  SunkChipButton(
                    icon: LucideIcons.camera,
                    label: '拍照',
                    onTap: _isBusy ? null : () => _pickAndSegment(ImageSource.camera),
                  ),
                  SunkChipButton(
                    icon: LucideIcons.image,
                    label: '相册选图',
                    onTap: _isBusy ? null : () => _pickAndSegment(ImageSource.gallery),
                  ),
                  if (_segResult != null)
                    SunkChipButton(
                      icon: LucideIcons.sticker,
                      label: '纯白描边',
                      selected: _addWhiteBorder,
                      onTap: _isBusy
                          ? null
                          : () {
                              setState(() => _addWhiteBorder = !_addWhiteBorder);
                              _refreshPreview();
                            },
                    ),
                  if (subjects.length > 1) ...[
                    SunkChipButton(
                      label: '全部前景',
                      selected: _selectedSubjectIndex == -1,
                      onTap: _isBusy
                          ? null
                          : () {
                              setState(() => _selectedSubjectIndex = -1);
                              _refreshPreview();
                            },
                    ),
                    for (var i = 0; i < subjects.length; i++)
                      SunkChipButton(
                        label: '主体 ${i + 1}',
                        selected: _selectedSubjectIndex == i,
                        onTap: _isBusy
                            ? null
                            : () {
                                setState(() => _selectedSubjectIndex = i);
                                _refreshPreview();
                              },
                      ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: PlateColors.cta,
                    foregroundColor: PlateColors.ctaInk,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  onPressed: _isBusy
                      ? null
                      : (_previewBytes == null
                          ? () => _pickAndSegment(ImageSource.gallery)
                          : _saveWebp),
                  child: Text(
                    _previewBytes == null ? '选一张食物照片试试' : '保存为 WebP 贴纸',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
