import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/meal_entry.dart';
import '../../providers/meal_providers.dart';
import '../../services/food_segmentation_service.dart';
import '../../services/sticker_processor_service.dart';
import '../../services/u2netp_preprocess.dart';
import '../../theme/plateday_theme.dart';
import '../../widgets/plate_common_widgets.dart';
import 'sticker_preview_card.dart';
import 'sticker_refine_bar.dart';
import 'sticker_refine_canvas.dart';

/// 制作贴纸工作台：拍照/选图 -> 离线 AI 分割 -> 餐次与备注 -> 收进今日餐盘。
class StickerStudioPage extends ConsumerStatefulWidget {
  const StickerStudioPage({super.key});

  @override
  ConsumerState<StickerStudioPage> createState() => _StickerStudioPageState();
}

class _StickerStudioPageState extends ConsumerState<StickerStudioPage> {
  final _picker = ImagePicker();
  final _titleController = TextEditingController();
  final _noteController = TextEditingController();

  bool _isBusy = false;
  String _busyLabel = '';
  String? _errorMessage;
  String? _sourceImagePath;
  FoodSegmentationResult? _segResult;
  Uint8List? _foregroundPngBytes;
  Uint8List? _previewBytes;
  String? _metaSummary;
  late MealType _mealType;
  bool _addWhiteBorder = true;

  // 微调状态
  bool _isRefining = false;
  bool _isRestoreMode = false;
  double _threshold = 0.22;
  double _brushRadiusRatio = 0.055;
  final List<MaskBrushStroke> _strokes = [];
  int _refineSeq = 0;

  @override
  void initState() {
    super.initState();
    _mealType = MealType.suggestForHour(DateTime.now().hour);
    final prefs = ref.read(userPreferencesProvider).value;
    _addWhiteBorder = prefs?.defaultWhiteBorder ?? true;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickAndSegment(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 92,
    );
    if (picked == null || !mounted) return;

    setState(() {
      _isBusy = true;
      _busyLabel = '正在离线抠出食物主体…';
      _errorMessage = null;
      _sourceImagePath = picked.path;
      _segResult = null;
      _foregroundPngBytes = null;
      _previewBytes = null;
      _metaSummary = null;
      _isRefining = false;
      _threshold = 0.22;
      _strokes.clear();
    });

    final sw = Stopwatch()..start();
    try {
      final seg = await ref
          .read(foodSegmentationServiceProvider)
          .segmentFromFile(picked.path);
      sw.stop();
      if (!mounted) return;
      _segResult = seg;
      _foregroundPngBytes = seg.foregroundPngBytes;
      await _renderPreview(segMs: sw.elapsedMilliseconds);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _errorMessage = e.toString();
      });
    }
  }

  Future<void> _renderPreview({int? segMs}) async {
    final fg = _foregroundPngBytes;
    if (fg == null) return;
    setState(() {
      _isBusy = true;
      _busyLabel = '正在生成贴纸质感…';
    });
    try {
      final preview = await ref
          .read(stickerProcessorServiceProvider)
          .renderPreview(
            foregroundPngBytes: fg,
            addWhiteBorder: _addWhiteBorder,
          );
      if (!mounted) return;
      final segInfo = segMs != null ? '离线分割 ${segMs}ms · ' : '';
      setState(() {
        _isBusy = false;
        _previewBytes = preview.bytes;
        _metaSummary = '$segInfo${preview.width}×${preview.height}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _errorMessage = '贴纸预览生成失败：$e';
      });
    }
  }

  Future<void> _applyRefinement({bool rebuildSticker = false}) async {
    final seg = _segResult;
    if (seg == null) return;
    final seq = ++_refineSeq;
    try {
      final refinedPng = await ref
          .read(foodSegmentationServiceProvider)
          .refineForeground(
            baseResult: seg,
            threshold: _threshold,
            strokes: List<MaskBrushStroke>.of(_strokes),
          );
      if (!mounted || seq != _refineSeq) return;
      setState(() => _foregroundPngBytes = refinedPng);
      if (rebuildSticker) {
        await _renderPreview();
      }
    } catch (e) {
      if (!mounted || seq != _refineSeq) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e')),
      );
    }
  }

  Future<void> _toggleRefineMode() async {
    if (_segResult == null) return;
    if (_isRefining) {
      setState(() => _isRefining = false);
      await _renderPreview();
    } else {
      setState(() => _isRefining = true);
    }
  }

  Future<void> _saveToPlate() async {
    final src = _sourceImagePath;
    final fg = _foregroundPngBytes;
    if (src == null || fg == null) return;

    setState(() {
      _isBusy = true;
      _busyLabel = '正在压缩 WebP 并收进今日餐盘…';
    });

    try {
      final assets = await ref
          .read(stickerProcessorServiceProvider)
          .saveStickerAndOriginalAsWebp(
            sourceOriginalPath: src,
            foregroundPngBytes: fg,
            addWhiteBorder: _addWhiteBorder,
          );
      await ref.read(mealActionsProvider).addMeal(
            assets: assets,
            mealType: _mealType,
            title: _titleController.text,
            note: _noteController.text,
          );
      if (!mounted) return;
      context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isBusy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('保存失败：$e')),
      );
    }
  }

  InputDecoration _inputStyle(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: PlateText.meta,
    filled: true,
    fillColor: PlateColors.surface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: PlateColors.hairline),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: PlateColors.ink),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 16, 4),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(LucideIcons.arrowLeft, size: 20),
                  ),
                  const Text('制作食物贴纸', style: PlateText.rowTitle),
                  const Spacer(),
                  PlateChip(
                    icon: LucideIcons.camera,
                    label: '拍照',
                    onTap: _isBusy ? null : () => _pickAndSegment(ImageSource.camera),
                  ),
                  const SizedBox(width: 8),
                  PlateChip(
                    icon: LucideIcons.image,
                    label: '相册',
                    onTap: _isBusy ? null : () => _pickAndSegment(ImageSource.gallery),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                physics: _isRefining
                    ? const NeverScrollableScrollPhysics()
                    : null,
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                children: [
                  SizedBox(
                    height: _isRefining ? 300 : 260,
                    child: _isRefining &&
                            _segResult != null &&
                            _sourceImagePath != null &&
                            _foregroundPngBytes != null
                        ? StickerRefineCanvas(
                            sourceImagePath: _sourceImagePath!,
                            foregroundPngBytes: _foregroundPngBytes!,
                            imageWidth: _segResult!.width,
                            imageHeight: _segResult!.height,
                            isRestoreMode: _isRestoreMode,
                            brushRadiusRatio: _brushRadiusRatio,
                            onStrokeCompleted: (stroke) {
                              setState(() => _strokes.add(stroke));
                              _applyRefinement();
                            },
                          )
                        : StickerPreviewCard(
                            isBusy: _isBusy,
                            busyLabel: _busyLabel,
                            previewBytes: _previewBytes,
                            errorMessage: _errorMessage,
                            metaSummary: _metaSummary,
                          ),
                  ),
                  if (_isRefining) ...[
                    const SizedBox(height: 12),
                    StickerRefineBar(
                      isRestoreMode: _isRestoreMode,
                      threshold: _threshold,
                      brushRadiusRatio: _brushRadiusRatio,
                      canUndo: _strokes.isNotEmpty,
                      canReset:
                          _strokes.isNotEmpty || (_threshold - 0.22).abs() > 0.01,
                      onModeChanged: (restore) =>
                          setState(() => _isRestoreMode = restore),
                      onThresholdChanged: (v) => setState(() => _threshold = v),
                      onThresholdChangeEnd: (_) => _applyRefinement(),
                      onBrushSizeChanged: (v) =>
                          setState(() => _brushRadiusRatio = v),
                      onUndo: () {
                        setState(() => _strokes.removeLast());
                        _applyRefinement();
                      },
                      onReset: () {
                        setState(() {
                          _strokes.clear();
                          _threshold = 0.22;
                        });
                        _applyRefinement();
                      },
                    ),
                  ],
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (_segResult != null)
                        PlateChip(
                          icon: _isRefining
                              ? LucideIcons.check
                              : LucideIcons.slidersHorizontal,
                          label: _isRefining ? '完成微调' : '微调边缘',
                          selected: _isRefining,
                          onTap: _isBusy ? null : _toggleRefineMode,
                        ),
                      for (final type in MealType.values)
                        PlateChip(
                          label: type.label,
                          selected: _mealType == type,
                          onTap: () => setState(() => _mealType = type),
                        ),
                      PlateChip(
                        icon: LucideIcons.sticker,
                        label: '纯白描边',
                        selected: _addWhiteBorder,
                        onTap: _isBusy
                            ? null
                            : () {
                                setState(() => _addWhiteBorder = !_addWhiteBorder);
                                _renderPreview();
                              },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _titleController,
                    textInputAction: TextInputAction.next,
                    decoration: _inputStyle('这餐吃了什么？（例如：番茄肥牛面）'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _noteController,
                    maxLines: 2,
                    decoration: _inputStyle('记一句此刻的心情或味道（选填）'),
                  ),
                ],
              ),
            ),
            Container(
              color: PlateColors.canvas,
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
              child: SizedBox(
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
                          : _saveToPlate),
                  child: Text(
                    _previewBytes == null ? '从相册选一张食物照片' : '收进今日餐盘',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
