import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../design/vantage_tokens.dart';
import '../render/render_data.dart';
import 'vantage_surface.dart';

class ProbabilityTimeline extends StatelessWidget {
  const ProbabilityTimeline({
    required this.series,
    this.events = const <TimelineEvent>[],
    this.onExplainWindow,
    this.onCursorChanged,
    super.key,
  });

  final ProbabilitySeries series;
  final List<TimelineEvent> events;
  final ValueChanged<IndexRange>? onExplainWindow;
  final ValueChanged<int?>? onCursorChanged;

  @override
  Widget build(BuildContext context) {
    return SeismographCard(
      series: series,
      events: events,
      onExplainWindow: onExplainWindow,
      onCursorChanged: onCursorChanged,
    );
  }
}

class SeismographCard extends StatefulWidget {
  const SeismographCard({
    required this.series,
    this.events = const <TimelineEvent>[],
    this.onExplainWindow,
    this.onCursorChanged,
    super.key,
  });

  final ProbabilitySeries series;
  final List<TimelineEvent> events;
  final ValueChanged<IndexRange>? onExplainWindow;
  final ValueChanged<int?>? onCursorChanged;

  @override
  State<SeismographCard> createState() => _SeismographCardState();
}

class _SeismographCardState extends State<SeismographCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _drawController;
  int? _cursorIndex;
  int? _selectionAnchor;
  IndexRange? _selectedRange;

  @override
  void initState() {
    super.initState();
    _drawController = AnimationController(
      vsync: this,
      duration: VMotion.traceDraw,
    )..forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _drawController.value = 1;
    }
  }

  @override
  void didUpdateWidget(covariant SeismographCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.series.id != widget.series.id ||
        !listEquals(oldWidget.series.points, widget.series.points)) {
      _cursorIndex = null;
      _selectedRange = null;
      _selectionAnchor = null;
      if (MediaQuery.disableAnimationsOf(context)) {
        _drawController.value = 1;
      } else {
        _drawController
          ..reset()
          ..forward();
      }
    }
  }

  @override
  void dispose() {
    _drawController.dispose();
    super.dispose();
  }

  void _setCursorFromDx(double dx, double width) {
    final index = SeismographPainter.indexForDx(
      dx: dx,
      width: width,
      count: widget.series.length,
    );
    setState(() => _cursorIndex = index);
    widget.onCursorChanged?.call(index);
  }

  void _startSelection(double dx, double width) {
    final index = SeismographPainter.indexForDx(
      dx: dx,
      width: width,
      count: widget.series.length,
    );
    if (index == null) {
      return;
    }
    setState(() {
      _selectionAnchor = index;
      _selectedRange = IndexRange(index, index);
      _cursorIndex = index;
    });
  }

  void _updateSelection(double dx, double width) {
    final anchor = _selectionAnchor;
    if (anchor == null) {
      return;
    }
    final index = SeismographPainter.indexForDx(
      dx: dx,
      width: width,
      count: widget.series.length,
    );
    if (index == null) {
      return;
    }
    setState(() {
      _cursorIndex = index;
      _selectedRange = IndexRange(
        math.min(anchor, index),
        math.max(anchor, index),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final series = widget.series;
    final cursor = _cursorIndex ?? math.max(0, series.points.length - 1);
    final cursorProbability = _probabilityAt(cursor);
    final stale = _isStale(cursor);

    return VantageSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const VantageSectionLabel(label: 'Probability timeline'),
                    const SizedBox(height: VSpace.s),
                    Text(series.label, style: vUi(20, w: FontWeight.w600)),
                  ],
                ),
              ),
              const SizedBox(width: VSpace.l),
              _TimelineLcd(
                probability: cursorProbability,
                stale: stale,
                timestamp: _timestampAt(cursor),
              ),
            ],
          ),
          const SizedBox(height: VSpace.l),
          SizedBox(
            height: 258,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanDown: (details) {
                    _setCursorFromDx(details.localPosition.dx, width);
                  },
                  onPanUpdate: (details) {
                    _setCursorFromDx(details.localPosition.dx, width);
                  },
                  onPanEnd: (_) => widget.onCursorChanged?.call(_cursorIndex),
                  onLongPressStart: (details) {
                    _startSelection(details.localPosition.dx, width);
                  },
                  onLongPressMoveUpdate: (details) {
                    _updateSelection(details.localPosition.dx, width);
                  },
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: AnimatedBuilder(
                          animation: _drawController,
                          builder: (context, _) {
                            return CustomPaint(
                              painter: SeismographPainter(
                                probs: series.points,
                                staleRanges: series.staleRanges,
                                events: widget.events,
                                drawProgress: _drawController.value,
                                cursorIndex: _cursorIndex,
                                selectedRange: _selectedRange,
                              ),
                            );
                          },
                        ),
                      ),
                      if (_selectedRange case final range?)
                        Positioned(
                          right: VSpace.s,
                          top: VSpace.s,
                          child: _ExplainButton(
                            range: range,
                            onTap: widget.onExplainWindow == null
                                ? null
                                : () => widget.onExplainWindow!(range),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: VSpace.m),
          Row(
            children: [
              _LegendSwatch(color: VColors.rise, label: 'probability'),
              const SizedBox(width: VSpace.m),
              _LegendSwatch(color: VColors.textFaint, label: 'stale window'),
              const Spacer(),
              Text(
                '${series.points.length} samples',
                style: vMono(11, c: VColors.textFaint),
              ),
            ],
          ),
        ],
      ),
    );
  }

  double? _probabilityAt(int index) {
    if (widget.series.points.isEmpty) {
      return null;
    }
    final safeIndex = index.clamp(0, widget.series.points.length - 1).toInt();
    return widget.series.points[safeIndex];
  }

  DateTime? _timestampAt(int index) {
    if (widget.series.timestamps.isEmpty) {
      return null;
    }
    final safeIndex = index
        .clamp(0, widget.series.timestamps.length - 1)
        .toInt();
    return widget.series.timestamps[safeIndex];
  }

  bool _isStale(int index) {
    return widget.series.staleRanges.any((range) => range.contains(index));
  }
}

class SeismographPainter extends CustomPainter {
  SeismographPainter({
    required this.probs,
    required this.staleRanges,
    required this.events,
    required this.drawProgress,
    required this.cursorIndex,
    this.selectedRange,
  });

  static const double padL = 42;
  static const double padT = 18;
  static const double padR = 16;
  static const double padB = 30;

  final List<double> probs;
  final List<IndexRange> staleRanges;
  final List<TimelineEvent> events;
  final double drawProgress;
  final int? cursorIndex;
  final IndexRange? selectedRange;

  static int? indexForDx({
    required double dx,
    required double width,
    required int count,
  }) {
    if (count <= 0) {
      return null;
    }
    if (count == 1) {
      return 0;
    }
    final innerW = math.max(1.0, width - padL - padR);
    final t = ((dx - padL) / innerW).clamp(0.0, 1.0);
    return (t * (count - 1)).round().clamp(0, count - 1).toInt();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      padL,
      padT,
      math.max(1.0, size.width - padL - padR),
      math.max(1.0, size.height - padT - padB),
    );

    _drawGraticule(canvas, rect);

    if (probs.isEmpty) {
      _drawEmpty(canvas, rect);
      return;
    }

    _drawSelection(canvas, rect);
    _drawStaleRanges(canvas, rect);
    _drawAreaWash(canvas, rect);
    _drawEvents(canvas, rect);
    _drawTrace(canvas, rect);
    _drawCursor(canvas, rect);
  }

  @override
  bool shouldRepaint(covariant SeismographPainter oldDelegate) {
    return oldDelegate.drawProgress != drawProgress ||
        oldDelegate.cursorIndex != cursorIndex ||
        oldDelegate.selectedRange != selectedRange ||
        !listEquals(oldDelegate.probs, probs) ||
        !listEquals(oldDelegate.staleRanges, staleRanges) ||
        !listEquals(oldDelegate.events, events);
  }

  Offset _point(Rect rect, double index) {
    final t = probs.length <= 1 ? 0.0 : index / (probs.length - 1);
    final lower = index.floor().clamp(0, probs.length - 1).toInt();
    final upper = index.ceil().clamp(0, probs.length - 1).toInt();
    final mix = index - lower;
    final prob = ui.lerpDouble(probs[lower], probs[upper], mix) ?? probs[lower];
    final p = prob.clamp(0, 100).toDouble();
    return Offset(
      rect.left + t * rect.width,
      rect.top + (1 - p / 100) * rect.height,
    );
  }

  double _visibleIndex() {
    if (probs.length <= 1) {
      return 0;
    }
    return (probs.length - 1) * drawProgress.clamp(0.0, 1.0).toDouble();
  }

  bool _isStaleIndex(int index) {
    return staleRanges.any((range) => range.contains(index));
  }

  void _drawGraticule(Canvas canvas, Rect rect) {
    final gridPaint = Paint()
      ..color = VColors.graticule.withValues(alpha: 0.72)
      ..strokeWidth = 1;
    final labelStyle = vMono(10, c: VColors.textFaint);

    for (var step = 0; step <= 4; step++) {
      final y = rect.top + rect.height * step / 4;
      canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), gridPaint);
      final value = 100 - step * 25;
      _paintText(
        canvas,
        '$value',
        Offset(0, y - 7),
        labelStyle,
        width: padL - 8,
        align: TextAlign.right,
      );
    }

    for (var step = 0; step <= 4; step++) {
      final x = rect.left + rect.width * step / 4;
      canvas.drawLine(
        Offset(x, rect.top),
        Offset(x, rect.bottom),
        gridPaint..color = VColors.graticule.withValues(alpha: 0.34),
      );
    }

    _drawDashedLine(
      canvas,
      Offset(rect.left, rect.center.dy),
      Offset(rect.right, rect.center.dy),
      Paint()
        ..color = VColors.textFaint.withValues(alpha: 0.5)
        ..strokeWidth = 1,
      dash: 6,
      gap: 5,
    );
  }

  void _drawEmpty(Canvas canvas, Rect rect) {
    _paintText(
      canvas,
      'No signal',
      rect.center - const Offset(48, 10),
      vUi(14, c: VColors.textFaint),
      width: 96,
      align: TextAlign.center,
    );
  }

  void _drawSelection(Canvas canvas, Rect rect) {
    final range = selectedRange;
    if (range == null || probs.length <= 1) {
      return;
    }
    final x0 = _point(rect, range.start.toDouble()).dx;
    final x1 = _point(rect, range.end.toDouble()).dx;
    final selectionRect = Rect.fromLTRB(
      math.min(x0, x1),
      rect.top,
      math.max(x0, x1),
      rect.bottom,
    );
    canvas.drawRect(
      selectionRect,
      Paint()..color = VColors.iris.withValues(alpha: 0.12),
    );
  }

  void _drawStaleRanges(Canvas canvas, Rect rect) {
    final hatchPaint = Paint()
      ..color = VColors.textFaint.withValues(alpha: 0.23)
      ..strokeWidth = 1;
    final fillPaint = Paint()
      ..color = VColors.panel2.withValues(alpha: 0.34)
      ..style = PaintingStyle.fill;

    for (final range in staleRanges) {
      if (range.end < 0 || range.start >= probs.length) {
        continue;
      }
      final start = range.start.clamp(0, probs.length - 1).toInt();
      final end = range.end.clamp(0, probs.length - 1).toInt();
      final x0 = _point(rect, start.toDouble()).dx;
      final x1 = _point(rect, end.toDouble()).dx;
      final staleRect = Rect.fromLTRB(
        math.min(x0, x1),
        rect.top,
        math.max(x0, x1),
        rect.bottom,
      );
      canvas.drawRect(staleRect, fillPaint);

      for (var x = staleRect.left - rect.height; x < staleRect.right; x += 9) {
        canvas.drawLine(
          Offset(x, staleRect.bottom),
          Offset(x + rect.height, staleRect.top),
          hatchPaint,
        );
      }
    }
  }

  void _drawAreaWash(Canvas canvas, Rect rect) {
    final visible = _visibleIndex();
    if (visible <= 0 || probs.length < 2) {
      return;
    }

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          VColors.rise.withValues(alpha: 0.16),
          VColors.rise.withValues(alpha: 0.02),
        ],
      ).createShader(rect);

    var segmentStart = 0;
    final fullEnd = visible.floor().clamp(0, probs.length - 1).toInt();
    while (segmentStart <= fullEnd) {
      while (segmentStart <= fullEnd && _isStaleIndex(segmentStart)) {
        segmentStart++;
      }
      if (segmentStart > fullEnd) {
        break;
      }
      var segmentEnd = segmentStart;
      while (segmentEnd + 1 <= fullEnd && !_isStaleIndex(segmentEnd + 1)) {
        segmentEnd++;
      }
      if (segmentEnd > segmentStart) {
        final path = Path()
          ..moveTo(_point(rect, segmentStart.toDouble()).dx, rect.bottom);
        for (var i = segmentStart; i <= segmentEnd; i++) {
          final p = _point(rect, i.toDouble());
          path.lineTo(p.dx, p.dy);
        }
        path.lineTo(_point(rect, segmentEnd.toDouble()).dx, rect.bottom);
        path.close();
        canvas.drawPath(path, fillPaint);
      }
      segmentStart = segmentEnd + 1;
    }
  }

  void _drawEvents(Canvas canvas, Rect rect) {
    final linePaint = Paint()
      ..color = VColors.lEvent.withValues(alpha: 0.64)
      ..strokeWidth = 1;
    final labelStyle = vMono(10, c: VColors.textDim);

    for (final event in events) {
      if (event.index < 0 || event.index >= probs.length) {
        continue;
      }
      final x = _point(rect, event.index.toDouble()).dx;
      _drawDashedLine(
        canvas,
        Offset(x, rect.top),
        Offset(x, rect.bottom),
        linePaint,
        dash: 4,
        gap: 5,
      );
      _paintText(
        canvas,
        event.label,
        Offset(
          (x - 32).clamp(rect.left, rect.right - 64).toDouble(),
          rect.bottom + 8,
        ),
        labelStyle,
        width: 64,
        align: TextAlign.center,
      );
    }
  }

  void _drawTrace(Canvas canvas, Rect rect) {
    if (probs.length < 2) {
      return;
    }

    final visible = _visibleIndex();
    final solidPaint = Paint()
      ..color = VColors.rise
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final dottedPaint = Paint()
      ..color = VColors.textFaint.withValues(alpha: 0.7)
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round;

    final lastWhole = visible.floor().clamp(0, probs.length - 1).toInt();
    for (var i = 0; i < lastWhole; i++) {
      final a = _point(rect, i.toDouble());
      final b = _point(rect, (i + 1).toDouble());
      if (_isStaleIndex(i) || _isStaleIndex(i + 1)) {
        _drawDottedLine(canvas, a, b, dottedPaint);
      } else {
        canvas.drawLine(a, b, solidPaint);
      }
    }

    if (visible > lastWhole && lastWhole < probs.length - 1) {
      final a = _point(rect, lastWhole.toDouble());
      final b = _point(rect, visible);
      if (_isStaleIndex(lastWhole) || _isStaleIndex(lastWhole + 1)) {
        _drawDottedLine(canvas, a, b, dottedPaint);
      } else {
        canvas.drawLine(a, b, solidPaint);
      }
    }
  }

  void _drawCursor(Canvas canvas, Rect rect) {
    final index = cursorIndex ?? _visibleIndex().round();
    if (probs.isEmpty || index < 0 || index >= probs.length) {
      return;
    }

    final point = _point(rect, index.toDouble());
    final cursorPaint = Paint()
      ..color = VColors.iris.withValues(alpha: 0.68)
      ..strokeWidth = 1.1;
    canvas.drawLine(
      Offset(point.dx, rect.top),
      Offset(point.dx, rect.bottom),
      cursorPaint,
    );

    canvas.drawCircle(
      point,
      11,
      Paint()
        ..color = VColors.rise.withValues(alpha: 0.2)
        ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 8),
    );
    canvas.drawCircle(point, 4.5, Paint()..color = VColors.rise);
    canvas.drawCircle(
      point,
      7.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = VColors.text.withValues(alpha: 0.62),
    );
  }

  void _drawDashedLine(
    Canvas canvas,
    Offset start,
    Offset end,
    Paint paint, {
    required double dash,
    required double gap,
  }) {
    final delta = end - start;
    final distance = delta.distance;
    if (distance <= 0) {
      return;
    }
    final direction = delta / distance;
    var traveled = 0.0;
    while (traveled < distance) {
      final from = start + direction * traveled;
      final to = start + direction * math.min(traveled + dash, distance);
      canvas.drawLine(from, to, paint);
      traveled += dash + gap;
    }
  }

  void _drawDottedLine(Canvas canvas, Offset start, Offset end, Paint paint) {
    final delta = end - start;
    final distance = delta.distance;
    if (distance <= 0) {
      return;
    }
    final direction = delta / distance;
    for (var traveled = 0.0; traveled <= distance; traveled += 7) {
      canvas.drawCircle(start + direction * traveled, 1.5, paint);
    }
  }

  void _paintText(
    Canvas canvas,
    String text,
    Offset offset,
    TextStyle style, {
    required double width,
    TextAlign align = TextAlign.left,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textAlign: align,
      maxLines: 1,
      ellipsis: '...',
    )..layout(maxWidth: width);
    painter.paint(canvas, offset);
  }
}

class _TimelineLcd extends StatelessWidget {
  const _TimelineLcd({
    required this.probability,
    required this.stale,
    required this.timestamp,
  });

  final double? probability;
  final bool stale;
  final DateTime? timestamp;

  @override
  Widget build(BuildContext context) {
    final date = timestamp == null
        ? 'sample'
        : '${timestamp!.month.toString().padLeft(2, '0')}/'
              '${timestamp!.day.toString().padLeft(2, '0')}';

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(VRadius.ctrl),
        border: Border.all(color: VColors.graticule),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: VSpace.m,
          vertical: VSpace.s,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              stale || probability == null
                  ? '--.-%'
                  : '${probability!.toStringAsFixed(1)}%',
              style: vMono(
                18,
                w: FontWeight.w700,
                c: stale ? VColors.textFaint : VColors.rise,
              ),
            ),
            Text(date, style: vMono(10, c: VColors.textFaint)),
          ],
        ),
      ),
    );
  }
}

class _ExplainButton extends StatelessWidget {
  const _ExplainButton({required this.range, this.onTap});

  final IndexRange range;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: VColors.iris,
      borderRadius: BorderRadius.circular(VRadius.ctrl),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: VSpace.m,
            vertical: VSpace.s,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.search, size: 15, color: VColors.ink),
              const SizedBox(width: VSpace.xs),
              Text(
                '${range.start}-${range.end}',
                style: vMono(11, w: FontWeight.w700, c: VColors.ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegendSwatch extends StatelessWidget {
  const _LegendSwatch({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 18,
          height: 3,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: VSpace.s),
        Text(label, style: vMono(10, c: VColors.textFaint)),
      ],
    );
  }
}
