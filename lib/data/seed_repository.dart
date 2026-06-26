import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/models.dart';

final class MarketBundle {
  MarketBundle({
    required List<Market> markets,
    required List<DataSeries> series,
    required List<EventTick> events,
    required List<MarketAnalog> analogs,
  }) : markets = List<Market>.unmodifiable(markets),
       seriesList = List<DataSeries>.unmodifiable(series),
       events = List<EventTick>.unmodifiable(events),
       analogs = List<MarketAnalog>.unmodifiable(analogs),
       _marketsById = _indexBy(markets, (market) => market.id, 'market'),
       _seriesById = _indexBy(series, (item) => item.id, 'series'),
       _eventsById = _indexBy(events, (event) => event.id, 'event') {
    _validateReferences();
  }

  final List<Market> markets;
  final List<DataSeries> seriesList;
  final List<EventTick> events;
  final List<MarketAnalog> analogs;
  final Map<String, Market> _marketsById;
  final Map<String, DataSeries> _seriesById;
  final Map<String, EventTick> _eventsById;

  Market market(String id) {
    final value = _marketsById[id];
    if (value == null) {
      throw StateError('Unknown market "$id".');
    }
    return value;
  }

  DataSeries series(String id) {
    final value = _seriesById[id];
    if (value == null) {
      throw StateError('Unknown series "$id".');
    }
    return value;
  }

  EventTick event(String id) {
    final value = _eventsById[id];
    if (value == null) {
      throw StateError('Unknown event "$id".');
    }
    return value;
  }

  List<EventTick> eventsForMarket(String marketId) {
    final ids = market(marketId).eventIds;
    return List<EventTick>.unmodifiable(ids.map(event));
  }

  List<MarketAnalog> analogsForMarket(String marketId) {
    market(marketId);
    return List<MarketAnalog>.unmodifiable(
      analogs.where((analog) => analog.marketId == marketId),
    );
  }

  List<DataSeries> overlayCandidatesForMarket(String marketId) {
    final value = market(marketId);
    final candidates = <DataSeries>[];
    final seen = <String>{value.probabilitySeriesId};

    void addSeries(String seriesId) {
      if (!seen.add(seriesId)) {
        return;
      }
      final candidate = _seriesById[seriesId];
      if (candidate != null) {
        candidates.add(candidate);
      }
    }

    for (final event in eventsForMarket(marketId)) {
      for (final seriesId in event.seriesIds) {
        addSeries(seriesId);
      }
    }
    for (final analog in analogsForMarket(marketId)) {
      addSeries(market(analog.analogMarketId).probabilitySeriesId);
    }

    return List<DataSeries>.unmodifiable(candidates);
  }

  DashboardSpec defaultDashboardFor(String marketId) {
    final value = market(marketId);
    final eventIds = eventsForMarket(
      marketId,
    ).map((event) => event.id).toList();

    return DashboardSpec(
      dashboardTitle: value.title,
      baseMarketId: value.id,
      components: <ComponentSpec>[
        ComponentSpec.marketHero(marketId: value.id),
        ComponentSpec.probabilityTimeline(
          seriesId: value.probabilitySeriesId,
          annotations: eventIds,
        ),
        ComponentSpec.outcomeReplay(
          marketId: value.id,
          seriesId: value.probabilitySeriesId,
        ),
      ],
      evidence: [
        for (final event in eventsForMarket(marketId))
          Evidence(
            label: event.label,
            ref: event.ref,
            sourceUrl: event.sourceUrl,
            note: event.description,
          ),
      ],
    );
  }

  void _validateReferences() {
    for (final market in markets) {
      if (!_seriesById.containsKey(market.probabilitySeriesId)) {
        throw FormatException(
          'Market "${market.id}" references missing series '
          '"${market.probabilitySeriesId}".',
        );
      }
      for (final eventId in market.eventIds) {
        final event = _eventsById[eventId];
        if (event == null) {
          throw FormatException(
            'Market "${market.id}" references missing event "$eventId".',
          );
        }
        if (event.marketId != market.id) {
          throw FormatException(
            'Event "$eventId" belongs to "${event.marketId}", '
            'not "${market.id}".',
          );
        }
      }
    }

    for (final item in seriesList) {
      final marketId = item.marketId;
      if (marketId != null && !_marketsById.containsKey(marketId)) {
        throw FormatException(
          'Series "${item.id}" references missing market "$marketId".',
        );
      }
    }

    for (final event in events) {
      if (!_marketsById.containsKey(event.marketId)) {
        throw FormatException(
          'Event "${event.id}" references missing market "${event.marketId}".',
        );
      }
      for (final seriesId in event.seriesIds) {
        if (!_seriesById.containsKey(seriesId)) {
          throw FormatException(
            'Event "${event.id}" references missing series "$seriesId".',
          );
        }
      }
    }

    for (final analog in analogs) {
      if (!_marketsById.containsKey(analog.marketId)) {
        throw FormatException(
          'Analog references missing base market "${analog.marketId}".',
        );
      }
      if (!_marketsById.containsKey(analog.analogMarketId)) {
        throw FormatException(
          'Analog references missing analog market "${analog.analogMarketId}".',
        );
      }
      for (final eventId in analog.eventIds) {
        if (!_eventsById.containsKey(eventId)) {
          throw FormatException(
            'Analog "${analog.marketId}" -> "${analog.analogMarketId}" '
            'references missing event "$eventId".',
          );
        }
      }
    }
  }

  static Map<String, T> _indexBy<T>(
    List<T> items,
    String Function(T item) getId,
    String label,
  ) {
    final map = <String, T>{};
    for (final item in items) {
      final id = getId(item);
      if (map.containsKey(id)) {
        throw FormatException('Duplicate $label id "$id".');
      }
      map[id] = item;
    }
    return Map<String, T>.unmodifiable(map);
  }
}

final class SeedRepository {
  const SeedRepository(this.bundle);

  static const marketsAsset = 'assets/markets.json';
  static const seriesAsset = 'assets/series.json';
  static const eventsAsset = 'assets/events.json';
  static const analogsAsset = 'assets/analogs.json';

  final MarketBundle bundle;

  static Future<SeedRepository> load({AssetBundle? assetBundle}) async {
    final bundle = assetBundle ?? rootBundle;
    final markets = await _loadList(bundle, marketsAsset, Market.fromJson);
    final series = await _loadList(bundle, seriesAsset, DataSeries.fromJson);
    final events = await _loadList(bundle, eventsAsset, EventTick.fromJson);
    final analogs = await _loadList(
      bundle,
      analogsAsset,
      MarketAnalog.fromJson,
    );

    return SeedRepository(
      MarketBundle(
        markets: markets,
        series: series,
        events: events,
        analogs: analogs,
      ),
    );
  }

  List<Market> get markets => bundle.markets;

  Market market(String id) => bundle.market(id);

  DataSeries series(String id) => bundle.series(id);

  List<EventTick> eventsForMarket(String id) => bundle.eventsForMarket(id);

  List<MarketAnalog> analogsForMarket(String id) => bundle.analogsForMarket(id);

  List<DataSeries> overlayCandidatesForMarket(String id) {
    return bundle.overlayCandidatesForMarket(id);
  }

  DashboardSpec defaultDashboardFor(String marketId) {
    return bundle.defaultDashboardFor(marketId);
  }

  static Future<List<T>> _loadList<T>(
    AssetBundle bundle,
    String asset,
    T Function(Map<String, dynamic> json) fromJson,
  ) async {
    final source = await bundle.loadString(asset);
    final decoded = jsonDecode(source);
    if (decoded is! List) {
      throw FormatException('Expected "$asset" to contain a JSON list.');
    }
    return List<T>.unmodifiable(
      decoded.map((item) {
        if (item is! Map) {
          throw FormatException('Expected "$asset" entries to be objects.');
        }
        return fromJson(Map<String, dynamic>.from(item));
      }),
    );
  }
}
