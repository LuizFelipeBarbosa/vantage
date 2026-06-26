import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vantage_p0/data/data.dart';
import 'package:vantage_p0/models/models.dart';

void main() {
  test('seed assets parse into a validated bundle', () {
    final bundle = _loadBundleFromDisk();

    expect(bundle.markets, hasLength(5));
    expect(bundle.markets.where((market) => market.isResolved), hasLength(4));
    expect(bundle.markets.where((market) => market.isLive), hasLength(1));
    expect(bundle.series('wti_crude').isExternal, isTrue);
    expect(bundle.eventsForMarket('fed-cut-sep-2024'), isNotEmpty);

    for (final analog in bundle.analogs) {
      expect(bundle.market(analog.analogMarketId).isResolved, isTrue);
    }

    final dashboard = bundle.defaultDashboardFor('fed-cut-sep-2024');
    expect(dashboard.baseMarketId, 'fed-cut-sep-2024');
    expect(dashboard.components.whereType<MarketHeroSpec>(), hasLength(1));
    expect(
      dashboard.components.whereType<ProbabilityTimelineSpec>(),
      hasLength(1),
    );
    expect(dashboard.components.whereType<OutcomeReplaySpec>(), hasLength(1));
  });

  test('all seeded markets have market-specific dashboards and overlays', () {
    final bundle = _loadBundleFromDisk();
    final categories = <String>{};

    for (final market in bundle.markets) {
      categories.add(market.category);
      final dashboard = bundle.defaultDashboardFor(market.id);
      expect(dashboard.baseMarketId, market.id);
      expect(
        dashboard.components.whereType<MarketHeroSpec>().single.marketId,
        market.id,
      );
      expect(
        dashboard.components
            .whereType<ProbabilityTimelineSpec>()
            .single
            .seriesId,
        market.probabilitySeriesId,
      );
      expect(
        dashboard.components.whereType<OutcomeReplaySpec>().single.marketId,
        market.id,
      );
    }

    expect(categories, containsAll(<String>['Rates', 'Politics', 'Crypto']));
    expect(
      bundle.overlayCandidatesForMarket('fed-cut-sep-2024').first.id,
      ['wti_crude'].single,
    );
    expect(
      bundle.overlayCandidatesForMarket('biden-nominee-2024').first.id,
      'wti-above-90-jun-2024:prob',
    );
    expect(
      bundle.overlayCandidatesForMarket('btc-100k-2024').first.id,
      'fed-cut-sep-2024:prob',
    );
  });

  test('normalization aligns z-score and percent-change points', () {
    final bundle = _loadBundleFromDisk();
    final service = const NormalizationService();
    final base = bundle.series('fed-cut-sep-2024:prob');
    final wti = bundle.series('wti_crude');

    final zScore = service.zScore(
      baseSeries: base,
      overlaySeries: <DataSeries>[wti],
    );
    expect(zScore.base.points, hasLength(15));
    expect(zScore.overlays.single.points, hasLength(15));
    expect(zScore.base.points.any((point) => point.isStale), isTrue);
    expect(zScore.overlays.single.points.any((point) => point.isStale), isTrue);

    final percentChange = service.percentChange(
      baseSeries: base,
      overlaySeries: <DataSeries>[wti],
    );
    expect(percentChange.base.points.first.normalizedValue, 0);
    expect(percentChange.overlays.single.points.first.normalizedValue, 0);
    expect(
      percentChange.base.points.last.normalizedValue,
      closeTo(163.157, 0.001),
    );
  });
}

MarketBundle _loadBundleFromDisk() {
  return MarketBundle(
    markets: _readAssetList('assets/markets.json', Market.fromJson),
    series: _readAssetList('assets/series.json', DataSeries.fromJson),
    events: _readAssetList('assets/events.json', EventTick.fromJson),
    analogs: _readAssetList('assets/analogs.json', MarketAnalog.fromJson),
  );
}

List<T> _readAssetList<T>(
  String path,
  T Function(Map<String, dynamic> json) fromJson,
) {
  final decoded = jsonDecode(File(path).readAsStringSync());
  if (decoded is! List) {
    throw FormatException('Expected "$path" to contain a JSON list.');
  }
  return [
    for (final item in decoded)
      fromJson(Map<String, dynamic>.from(item as Map)),
  ];
}
