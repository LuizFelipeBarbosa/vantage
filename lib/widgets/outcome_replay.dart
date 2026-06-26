import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../design/vantage_tokens.dart';
import '../render/render_data.dart';
import 'vantage_surface.dart';

class OutcomeReplay extends StatefulWidget {
  const OutcomeReplay({
    required this.series,
    this.initialIndex = 0,
    this.onCursorChanged,
    super.key,
  });

  final ProbabilitySeries series;
  final int initialIndex;
  final ValueChanged<int?>? onCursorChanged;

  @override
  State<OutcomeReplay> createState() => _OutcomeReplayState();
}

class _OutcomeReplayState extends State<OutcomeReplay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    final value = _valueForIndex(widget.initialIndex);
    _controller = AnimationController.unbounded(vsync: this, value: value)
      ..addListener(_notifyCursor)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _playing = false);
        }
      });
  }

  @override
  void didUpdateWidget(covariant OutcomeReplay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.series.id != widget.series.id) {
      _controller.value = _valueForIndex(widget.initialIndex);
      _playing = false;
      _notifyCursor();
    }
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_notifyCursor)
      ..dispose();
    super.dispose();
  }

  void _notifyCursor() {
    widget.onCursorChanged?.call(_indexForValue(_controller.value));
  }

  Future<void> _togglePlay() async {
    if (_playing) {
      _controller.stop();
      setState(() => _playing = false);
      return;
    }

    if (widget.series.points.length <= 1) {
      return;
    }

    if (_controller.value >= 1) {
      _controller.value = 0;
    }

    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    setState(() => _playing = true);
    if (reducedMotion) {
      _controller.value = 1;
      setState(() => _playing = false);
      return;
    }

    final remaining = (1 - _controller.value).clamp(0.0, 1.0).toDouble();
    final durationMs = (remaining * 5200).clamp(420, 5200).round();
    await _controller.animateTo(
      1,
      duration: Duration(milliseconds: durationMs),
      curve: VMotion.ease,
    );
  }

  void _step(int delta) {
    final current = _indexForValue(_controller.value) ?? 0;
    final next = (current + delta).clamp(
      0,
      math.max(0, widget.series.length - 1),
    );
    _controller.value = _valueForIndex(next.toInt());
    setState(() => _playing = false);
  }

  void _seek(double value) {
    _controller.stop();
    _controller.value = value.clamp(0.0, 1.0).toDouble();
    setState(() => _playing = false);
  }

  double _valueForIndex(int index) {
    if (widget.series.length <= 1) {
      return 0;
    }
    final safeIndex = index.clamp(0, widget.series.length - 1).toInt();
    return safeIndex / (widget.series.length - 1);
  }

  int? _indexForValue(double value) {
    if (widget.series.length == 0) {
      return null;
    }
    if (widget.series.length == 1) {
      return 0;
    }
    return (value.clamp(0.0, 1.0) * (widget.series.length - 1))
        .round()
        .clamp(0, widget.series.length - 1)
        .toInt();
  }

  @override
  Widget build(BuildContext context) {
    return VantageSurface(
      padding: const EdgeInsets.all(VSpace.m),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final index = _indexForValue(_controller.value);
          final probability = _probabilityAt(index);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton.filled(
                    tooltip: _playing ? 'Pause replay' : 'Play replay',
                    onPressed: _togglePlay,
                    icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
                    style: IconButton.styleFrom(
                      backgroundColor: VColors.rise,
                      foregroundColor: VColors.ink,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Step back',
                    onPressed: () => _step(-1),
                    icon: const Icon(Icons.skip_previous),
                    color: VColors.textDim,
                  ),
                  IconButton(
                    tooltip: 'Step forward',
                    onPressed: () => _step(1),
                    icon: const Icon(Icons.skip_next),
                    color: VColors.textDim,
                  ),
                  const Spacer(),
                  Text(
                    probability == null
                        ? '--.-%'
                        : '${probability.toStringAsFixed(1)}%',
                    style: vMono(18, w: FontWeight.w700, c: VColors.rise),
                  ),
                ],
              ),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 4,
                  activeTrackColor: VColors.rise,
                  inactiveTrackColor: VColors.graticule,
                  thumbColor: VColors.text,
                  overlayColor: VColors.rise.withValues(alpha: 0.16),
                ),
                child: Slider(
                  min: 0,
                  max: 1,
                  value: _controller.value.clamp(0.0, 1.0).toDouble(),
                  onChanged: _seek,
                ),
              ),
              Row(
                children: [
                  Text(_dateLabel(0), style: vMono(10, c: VColors.textFaint)),
                  const Spacer(),
                  Text(
                    _dateLabel(widget.series.timestamps.length - 1),
                    style: vMono(10, c: VColors.textFaint),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  double? _probabilityAt(int? index) {
    if (index == null || widget.series.points.isEmpty) {
      return null;
    }
    final safeIndex = index.clamp(0, widget.series.points.length - 1).toInt();
    return widget.series.points[safeIndex];
  }

  String _dateLabel(int index) {
    if (widget.series.timestamps.isEmpty) {
      return 'sample';
    }
    final safeIndex = index
        .clamp(0, widget.series.timestamps.length - 1)
        .toInt();
    final date = widget.series.timestamps[safeIndex];
    return '${date.month.toString().padLeft(2, '0')}/'
        '${date.day.toString().padLeft(2, '0')}';
  }
}
