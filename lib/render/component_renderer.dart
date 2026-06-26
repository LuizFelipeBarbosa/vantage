import 'package:flutter/widgets.dart';

import '../data/seed_repository.dart';
import '../design/vantage_tokens.dart';
import '../models/models.dart';
import '../widgets/agent_narrative_card.dart';
import '../widgets/evidence_drawer.dart';
import '../widgets/market_hero_card.dart';
import '../widgets/normalized_overlay_chart.dart';
import '../widgets/outcome_replay.dart';
import '../widgets/probability_timeline.dart';
import '../widgets/similar_resolved_markets.dart';
import 'render_data.dart'
    show
        EvidenceItem,
        IndexRange,
        LayerDescriptor,
        MarketSummary,
        OverlaySeries,
        ProbabilitySeries,
        TimelineEvent;

typedef AskSubmit = void Function(String question);
typedef EvidenceTap = void Function(Evidence evidence);
typedef LayerTap = void Function(LayerDescriptor layer);
typedef ExplainWindowTap = void Function(IndexRange range);
typedef ReplayCursorChanged = void Function(int? index);

final class VantageRenderCallbacks {
  const VantageRenderCallbacks({
    this.onAsk,
    this.onEvidenceTap,
    this.onLayerTap,
    this.onExplainWindow,
    this.onReplayCursorChanged,
  });

  final AskSubmit? onAsk;
  final EvidenceTap? onEvidenceTap;
  final LayerTap? onLayerTap;
  final ExplainWindowTap? onExplainWindow;
  final ReplayCursorChanged? onReplayCursorChanged;
}

Widget renderComponent(
  ComponentSpec spec,
  MarketBundle data, {
  VantageRenderCallbacks callbacks = const VantageRenderCallbacks(),
}) {
  return switch (spec) {
    MarketHeroSpec(:final marketId) => switch (_marketSummary(data, marketId)) {
      final market? => MarketHeroCard(market: market),
      null => const SizedBox.shrink(),
    },
    ProbabilityTimelineSpec(:final seriesId, :final annotations) =>
      switch (_probabilitySeries(data, seriesId)) {
        final series? => SeismographCard(
          series: series,
          events: _timelineEvents(data, annotations, series),
          onExplainWindow: callbacks.onExplainWindow,
          onCursorChanged: callbacks.onReplayCursorChanged,
        ),
        null => const SizedBox.shrink(),
      },
    OutcomeReplaySpec(:final seriesId) => switch (_probabilitySeries(
      data,
      seriesId,
    )) {
      final series? => OutcomeReplay(
        series: series,
        onCursorChanged: callbacks.onReplayCursorChanged,
      ),
      null => const SizedBox.shrink(),
    },
    NormalizedOverlaySpec(
      :final baseSeriesId,
      :final overlayIds,
      :final normalization,
      :final annotations,
    ) =>
      switch (_probabilitySeries(data, baseSeriesId)) {
        final base? => NormalizedOverlayChart(
          baseSeries: base,
          overlays: overlayIds
              .map((id) => _overlaySeries(data, id))
              .whereType<OverlaySeries>()
              .toList(growable: false),
          normalization: normalization,
          events: _timelineEvents(data, annotations, base),
        ),
        null => const SizedBox.shrink(),
      },
    AgentNarrativeSpec s => AgentNarrativeCard(
      spec: s,
      onEvidenceTap: callbacks.onEvidenceTap,
    ),
    SimilarResolvedSpec(:final marketIds) => SimilarResolvedMarkets(
      markets: _marketSummaries(data, marketIds),
    ),
    EvidenceDrawerSpec(:final refs) => EvidenceDrawer(
      evidence: _evidenceItems(data, refs),
    ),
    UnknownComponentSpec() => const SizedBox.shrink(),
  };
}

class DashboardView extends StatelessWidget {
  const DashboardView({
    required this.spec,
    required this.data,
    this.callbacks = const VantageRenderCallbacks(),
    super.key,
  });

  final DashboardSpec spec;
  final MarketBundle data;
  final VantageRenderCallbacks callbacks;

  @override
  Widget build(BuildContext context) {
    final children = spec.components
        .map((component) {
          return Padding(
            padding: const EdgeInsets.only(bottom: VSpace.l),
            child: renderComponent(component, data, callbacks: callbacks),
          );
        })
        .where((widget) => widget.child is! SizedBox)
        .toList(growable: false);

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            VSpace.l,
            VSpace.l,
            VSpace.l,
            VSpace.xxl,
          ),
          sliver: SliverList(delegate: SliverChildListDelegate(children)),
        ),
      ],
    );
  }
}

MarketSummary? _marketSummary(
  MarketBundle data,
  String marketId, {
  String? pattern,
}) {
  try {
    final market = data.market(marketId);
    final series = data.series(market.probabilitySeriesId);
    final values = series.values;
    final probability = values.isEmpty ? 0.0 : values.last;
    final resolvedProbability = switch (market.resolution) {
      MarketResolution.yes => 100.0,
      MarketResolution.no => 0.0,
      null => null,
    };

    return MarketSummary(
      id: market.id,
      title: market.title,
      category: market.category,
      status: switch (market.status) {
        MarketStatus.live => 'live',
        MarketStatus.resolved => 'resolved',
      },
      probability: probability,
      subtitle: '${market.platform} · ${market.ticker}',
      volume: _compactCurrency(market.volume),
      liquidity: _compactCurrency(market.liquidity),
      spread: '${(market.spreadBps / 100).toStringAsFixed(2)}%',
      resolutionLabel: switch (market.resolution) {
        MarketResolution.yes => 'YES',
        MarketResolution.no => 'NO',
        null => 'live',
      },
      resolutionProbability: resolvedProbability,
      pattern: pattern,
      series: values,
    );
  } on Object {
    return null;
  }
}

List<MarketSummary> _marketSummaries(
  MarketBundle data,
  List<String> marketIds,
) {
  return marketIds
      .map((id) => _marketSummary(data, id))
      .whereType<MarketSummary>()
      .toList(growable: false);
}

ProbabilitySeries? _probabilitySeries(MarketBundle data, String seriesId) {
  try {
    final series = data.series(seriesId);
    return ProbabilitySeries(
      id: series.id,
      label: series.label,
      points: series.values,
      timestamps: series.timestamps,
      staleRanges: _indexStaleRanges(series),
    );
  } on Object {
    return null;
  }
}

OverlaySeries? _overlaySeries(MarketBundle data, String seriesId) {
  try {
    final series = data.series(seriesId);
    return OverlaySeries(
      id: series.id,
      label: series.label,
      points: series.values,
      timestamps: series.timestamps,
      staleRanges: _indexStaleRanges(series),
    );
  } on Object {
    return null;
  }
}

List<IndexRange> _indexStaleRanges(DataSeries series) {
  final ranges = <IndexRange>[];
  var start = -1;

  for (var index = 0; index < series.points.length; index += 1) {
    final point = series.points[index];
    final stale =
        point.isStale ||
        series.staleRanges.any((range) => range.contains(point.timestamp));
    if (stale && start == -1) {
      start = index;
    }
    if ((!stale || index == series.points.length - 1) && start != -1) {
      final end = stale ? index : index - 1;
      ranges.add(IndexRange(start, end));
      start = -1;
    }
  }

  return ranges;
}

List<TimelineEvent> _timelineEvents(
  MarketBundle data,
  List<String> ids,
  ProbabilitySeries series,
) {
  final events = <TimelineEvent>[];
  for (final id in ids) {
    try {
      final event = data.event(id);
      events.add(
        TimelineEvent(
          id: event.id,
          index: _nearestIndex(series.timestamps, event.timestamp),
          label: event.label,
          description: event.description,
          sourceUrl: event.sourceUrl,
        ),
      );
    } on Object {
      continue;
    }
  }
  return events;
}

List<EvidenceItem> _evidenceItems(MarketBundle data, List<String> refs) {
  return refs
      .map((ref) => _evidenceItem(data, ref))
      .whereType<EvidenceItem>()
      .toList();
}

EvidenceItem? _evidenceItem(MarketBundle data, String ref) {
  final separator = ref.indexOf(':');
  if (separator <= 0 || separator >= ref.length - 1) {
    return null;
  }
  final kind = ref.substring(0, separator);
  final id = ref.substring(separator + 1);
  try {
    return switch (kind) {
      'event' => () {
        final event = data.event(id);
        return EvidenceItem(
          label: event.label,
          ref: ref,
          sourceUrl: event.sourceUrl,
          description: event.description,
          caveat: 'Event timing is curated seed metadata for the prototype.',
        );
      }(),
      'market' => () {
        final market = data.market(id);
        return EvidenceItem(
          label: market.title,
          ref: ref,
          description: market.rules,
          caveat: 'Market data is bundled demo seed data.',
        );
      }(),
      'series' => () {
        final series = data.series(id);
        return EvidenceItem(
          label: series.label,
          ref: ref,
          description: series.source,
          caveat: 'Series was pre-ingested for the P0 scaffold.',
        );
      }(),
      _ => null,
    };
  } on Object {
    return null;
  }
}

int _nearestIndex(List<DateTime> timestamps, DateTime target) {
  if (timestamps.isEmpty) {
    return 0;
  }
  var bestIndex = 0;
  var bestDistance = target.difference(timestamps.first).abs();
  for (var index = 1; index < timestamps.length; index += 1) {
    final distance = target.difference(timestamps[index]).abs();
    if (distance < bestDistance) {
      bestDistance = distance;
      bestIndex = index;
    }
  }
  return bestIndex;
}

String _compactCurrency(int value) {
  if (value >= 1000000) {
    return '\$${(value / 1000000).toStringAsFixed(1)}M';
  }
  if (value >= 1000) {
    return '\$${(value / 1000).toStringAsFixed(0)}K';
  }
  return '\$$value';
}
