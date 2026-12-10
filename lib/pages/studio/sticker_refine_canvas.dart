import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../services/u2netp_preprocess.dart';
import '../../theme/plateday_theme.dart';

/// 交互式涂抹微调画布：半透明原图底 + 1:1 对齐前景 + 60fps 实时笔触轨迹。
class StickerRefineCanvas extends StatefulWidget {
  const StickerRefineCanvas({
    super.key,
    required this.sourceImagePath,
    required this.foregroundPngBytes,
    required this.imageWidth,
    required this.imageHeight,
    required this.isRestoreMode,
    required this.brushRadiusRatio,
    required this.onStrokeCompleted,
  });

  final String sourceImagePath;
  final Uint8List foregroundPngBytes;
  final int imageWidth;
  final int imageHeight;

  /// true = 补回原图；false = 擦掉多余区域。
  final bool isRestoreMode;
  final double brushRadiusRatio;
  final ValueChanged<MaskBrushStroke> onStrokeCompleted;

  @override
  State<StickerRefineCanvas> createState() => _StickerRefineCanvasState();
}

class _StickerRefineCanvasState extends State<StickerRefineCanvas> {
  final List<Offset> _activePoints = [];

  void _addPoint(Offset localPos, Size boxSize) {
    final x = localPos.dx.clamp(0.0, boxSize.width);
    final y = localPos.dy.clamp(0.0, boxSize.height);
    setState(() => _activePoints.add(Offset(x, y)));
  }

  void _commitStroke(Size boxSize) {
    if (_activePoints.isEmpty || boxSize.width <= 0 || boxSize.height <= 0) {
      return;
    }
    final normalized = <double>[];
    for (final pt in _activePoints) {
      normalized
        ..add((pt.dx / boxSize.width).clamp(0.0, 1.0))
        ..add((pt.dy / boxSize.height).clamp(0.0, 1.0));
    }
    final stroke = MaskBrushStroke(
      points: normalized,
      radiusRatio: widget.brushRadiusRatio,
      isRestore: widget.isRestoreMode,
    );
    setState(() => _activePoints.clear());
    widget.onStrokeCompleted(stroke);
  }

  @override
  Widget build(BuildContext context) {
    final ratio = widget.imageWidth / widget.imageHeight;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: PlateColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: PlateColors.hairline),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: ratio,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final boxSize = constraints.biggest;
                    return GestureDetector(
                      onPanStart: (d) => _addPoint(d.localPosition, boxSize),
                      onPanUpdate: (d) => _addPoint(d.localPosition, boxSize),
                      onPanEnd: (_) => _commitStroke(boxSize),
                      onPanCancel: () => setState(() => _activePoints.clear()),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            // 半透明原图底，方便看清哪里漏抠或误抠
                            Opacity(
                              opacity: 0.28,
                              child: Image.file(
                                File(widget.sourceImagePath),
                                fit: BoxFit.fill,
                              ),
                            ),
                            // 当前抠出的前景图（1:1 精确对齐）
                            Image.memory(
                              widget.foregroundPngBytes,
                              fit: BoxFit.fill,
                              gaplessPlayback: true,
                            ),
                            // 实时手指轨迹
                            CustomPaint(
                              painter: _ActiveStrokePainter(
                                points: _activePoints,
                                strokeWidth:
                                    widget.brushRadiusRatio * boxSize.width * 2,
                                color: widget.isRestoreMode
                                    ? const Color(0x885DB872)
                                    : PlateColors.clay.withValues(alpha: 0.55),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.isRestoreMode
                ? '手指涂抹可补回漏抠的食物边缘'
                : '手指涂抹可擦掉多余的背景或餐具',
            style: PlateText.meta,
          ),
        ],
      ),
    );
  }
}

class _ActiveStrokePainter extends CustomPainter {
  const _ActiveStrokePainter({
    required this.points,
    required this.strokeWidth,
    required this.color,
  });

  final List<Offset> points;
  final double strokeWidth;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    if (points.length == 1) {
      canvas.drawCircle(
        points.first,
        strokeWidth / 2,
        paint..style = PaintingStyle.fill,
      );
      return;
    }

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ActiveStrokePainter oldDelegate) => true;
}
