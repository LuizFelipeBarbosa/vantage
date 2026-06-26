import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantage_p0/data/data.dart';
import 'package:vantage_p0/design/vantage_theme.dart';
import 'package:vantage_p0/models/models.dart';
import 'package:vantage_p0/render/render_data.dart' show IndexRange;
import 'package:vantage_p0/screens/market_detail_screen.dart';
import 'package:vantage_p0/widgets/ask_bar.dart';
import 'package:vantage_p0/widgets/layer_rail.dart';
import 'package:vantage_p0/widgets/probability_timeline.dart';

void main() {
  testWidgets('detail screen routes agent requests through AgentGateway', (
    tester,
  ) async {
    final fake = _FakeAgentGateway((request) {
      if (request.question.contains('backend error')) {
        throw StateError('Backend offline');
      }
      return switch (request.intent) {
        AgentIntent.explainMove => _windowSpec(),
        AgentIntent.overlay => _overlaySpec(request),
        AgentIntent.analogs => _analogsSpec(),
      };
    });
    await _pumpDetail(tester, fake);

    final chart = tester.widget<SeismographCard>(find.byType(SeismographCard));
    chart.onExplainWindow!(const IndexRange(2, 4));
    await _flushAgent(tester);

    expect(fake.requests, hasLength(1));
    final explain = fake.requests.single;
    expect(explain.intent, AgentIntent.explainMove);
    expect(explain.marketId, _marketId);
    expect(explain.activeLayers, const <String>['fed-cut-sep-2024:prob']);
    expect(explain.context['window'], const <int>[2, 4]);

    final askBar = tester.widget<AskBar>(find.byType(AskBar));
    expect(askBar.suggestions, contains('Explain latest move'));
    expect(askBar.suggestions, contains('Overlay WTI crude front-month'));
    expect(askBar.suggestions, contains('Show similar resolved markets'));

    _submitAsk(tester, 'Explain latest move');
    await _flushAgent(tester);

    expect(fake.requests.last.intent, AgentIntent.explainMove);
    expect(fake.requests.last.context, isEmpty);

    _submitAsk(tester, 'Overlay WTI crude front-month');
    await _flushAgent(tester);
    _submitAsk(tester, 'Overlay WTI odds');
    await _flushAgent(tester);

    final overlayRequests = fake.requests
        .where((request) => request.intent == AgentIntent.overlay)
        .toList(growable: false);
    expect(overlayRequests, hasLength(2));
    expect(overlayRequests.first.context['overlayIds'], const <String>[
      'wti_crude',
    ]);
    expect(overlayRequests.last.context['overlayIds'], const <String>[
      'wti-above-90-jun-2024:prob',
    ]);
    expect(overlayRequests.first.activeLayers.first, 'fed-cut-sep-2024:prob');
    expect(overlayRequests.last.activeLayers, contains('wti_crude'));
    await _scrollToText(tester, 'Backend overlay narrative');
    expect(find.text('Backend overlay narrative'), findsWidgets);
    expect(find.text('NORMALIZED OVERLAY'), findsWidgets);
    expect(
      find.descendant(
        of: find.byType(LayerRail),
        matching: find.text('WTI crude front-month'),
      ),
      findsOneWidget,
    );

    _submitAsk(tester, 'Show similar resolved markets');
    await _flushAgent(tester);

    final analog = fake.requests.last;
    expect(analog.intent, AgentIntent.analogs);
    expect(analog.context, isEmpty);
    await _scrollToText(tester, 'Backend analog narrative');
    expect(find.text('SIMILAR RESOLVED MARKETS'), findsOneWidget);
    expect(find.text('Backend analog narrative'), findsOneWidget);

    final requestCountBeforeUnsupported = fake.requests.length;
    _submitAsk(tester, 'What should I buy?');
    await tester.pump(const Duration(milliseconds: 100));

    expect(fake.requests, hasLength(requestCountBeforeUnsupported));
    expect(find.textContaining('Vantage can explain moves'), findsOneWidget);
    expect(find.textContaining('The scaffold recognizes'), findsNothing);

    _submitAsk(tester, 'Overlay WTI crude front-month backend error');
    await _flushAgent(tester);

    expect(fake.requests, hasLength(requestCountBeforeUnsupported + 1));
    expect(find.text('Backend offline'), findsOneWidget);
  });

  testWidgets('detail screen chooses category-specific overlay candidates', (
    tester,
  ) async {
    final fake = _FakeAgentGateway((request) {
      return switch (request.intent) {
        AgentIntent.explainMove => _windowSpec(marketId: request.marketId),
        AgentIntent.overlay => _overlaySpec(request),
        AgentIntent.analogs => _analogsSpec(),
      };
    });
    await _pumpDetail(tester, fake, marketId: 'biden-nominee-2024');

    final askBar = tester.widget<AskBar>(find.byType(AskBar));
    expect(askBar.suggestions, contains('Overlay WTI > \$90 odds'));
    expect(askBar.suggestions, contains('Show similar resolved markets'));

    _submitAsk(tester, 'Overlay bitcoin comparison');
    await _flushAgent(tester);

    final request = fake.requests.single;
    expect(request.marketId, 'biden-nominee-2024');
    expect(request.intent, AgentIntent.overlay);
    expect(request.context['overlayIds'], const <String>['btc-100k-2024:prob']);
    await _scrollToText(tester, 'Backend overlay narrative');
    expect(find.text('NORMALIZED OVERLAY'), findsWidgets);
    expect(
      find.descendant(
        of: find.byType(LayerRail),
        matching: find.text('comparison'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('detail screen resets agent state when market changes', (
    tester,
  ) async {
    final fake = _FakeAgentGateway((request) {
      return switch (request.intent) {
        AgentIntent.explainMove => _windowSpec(marketId: request.marketId),
        AgentIntent.overlay => _overlaySpec(request),
        AgentIntent.analogs => _analogsSpec(),
      };
    });

    await tester.pumpWidget(_detailHarness(fake, _marketId, keyed: false));
    await _pumpUntilFound(tester, find.byType(AskBar));
    await tester.pump(const Duration(milliseconds: 500));

    _submitAsk(tester, 'Overlay WTI crude front-month');
    await _flushAgent(tester);
    expect(
      find.descendant(
        of: find.byType(LayerRail),
        matching: find.text('WTI crude front-month'),
      ),
      findsOneWidget,
    );

    await tester.pumpWidget(
      _detailHarness(fake, 'biden-nominee-2024', keyed: false),
    );
    await _pumpUntilFound(tester, find.byType(AskBar));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Backend overlay narrative'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(LayerRail),
        matching: find.text('WTI crude front-month'),
      ),
      findsNothing,
    );
    expect(
      tester.widget<AskBar>(find.byType(AskBar)).suggestions,
      contains('Overlay WTI > \$90 odds'),
    );
  });
}

const _marketId = 'fed-cut-sep-2024';

Future<void> _pumpDetail(
  WidgetTester tester,
  AgentGateway gateway, {
  String marketId = _marketId,
}) async {
  await tester.pumpWidget(_detailHarness(gateway, marketId));
  await _pumpUntilFound(tester, find.byType(AskBar));
  await tester.pump(const Duration(milliseconds: 500));
}

Widget _detailHarness(
  AgentGateway gateway,
  String marketId, {
  bool keyed = true,
}) {
  return ProviderScope(
    overrides: [
      agentClientProvider.overrideWithValue(gateway),
      seedRepositoryProvider.overrideWith(
        (ref) async => _loadRepositoryFromDisk(),
      ),
    ],
    child: MaterialApp(
      key: keyed ? ValueKey<String>('detail-app-$marketId') : null,
      theme: buildVantageTheme(),
      home: MarketDetailScreen(
        key: keyed ? ValueKey<String>('detail-screen-$marketId') : null,
        marketId: marketId,
      ),
    ),
  );
}

SeedRepository _loadRepositoryFromDisk() {
  return SeedRepository(
    MarketBundle(
      markets: _readAssetList('assets/markets.json', Market.fromJson),
      series: _readAssetList('assets/series.json', DataSeries.fromJson),
      events: _readAssetList('assets/events.json', EventTick.fromJson),
      analogs: _readAssetList('assets/analogs.json', MarketAnalog.fromJson),
    ),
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

Future<void> _pumpUntilFound(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 120; i += 1) {
    await tester.pump(const Duration(milliseconds: 50));
    if (finder.evaluate().isNotEmpty) {
      return;
    }
  }
  expect(finder, findsWidgets);
}

Future<void> _flushAgent(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> _scrollToText(WidgetTester tester, String text) async {
  await tester.scrollUntilVisible(
    find.text(text),
    500,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pump(const Duration(milliseconds: 100));
}

void _submitAsk(WidgetTester tester, String question) {
  final askBar = tester.widget<AskBar>(find.byType(AskBar));
  askBar.onSubmitted!(question);
}

DashboardSpec _windowSpec({String marketId = _marketId}) {
  return DashboardSpec(
    dashboardTitle: 'Window response',
    baseMarketId: marketId,
    components: <ComponentSpec>[
      ComponentSpec.agentNarrative(
        text: 'Backend window narrative',
        confidence: Confidence.medium,
        caveat: 'Backend caveat.',
      ),
    ],
  );
}

DashboardSpec _overlaySpec(AgentRequest request) {
  final overlayIds = List<String>.from(
    request.context['overlayIds']! as List<Object?>,
  );
  return DashboardSpec(
    dashboardTitle: 'Overlay response',
    baseMarketId: request.marketId,
    components: <ComponentSpec>[
      ComponentSpec.normalizedOverlay(
        baseSeriesId: '${request.marketId}:prob',
        overlayIds: overlayIds,
      ),
      ComponentSpec.agentNarrative(
        text: 'Backend overlay narrative',
        confidence: Confidence.medium,
        caveat: 'Backend caveat.',
      ),
    ],
  );
}

DashboardSpec _analogsSpec() {
  return DashboardSpec(
    dashboardTitle: 'Analog response',
    baseMarketId: _marketId,
    components: <ComponentSpec>[
      ComponentSpec.similarResolved(
        marketIds: const <String>['biden-nominee-2024', 'btc-100k-2024'],
      ),
      ComponentSpec.agentNarrative(
        text: 'Backend analog narrative',
        confidence: Confidence.medium,
        caveat: 'Backend caveat.',
      ),
    ],
  );
}

final class _FakeAgentGateway implements AgentGateway {
  _FakeAgentGateway(this._responder);

  final FutureOr<DashboardSpec> Function(AgentRequest request) _responder;
  final List<AgentRequest> requests = <AgentRequest>[];

  @override
  Future<DashboardSpec> ask(AgentRequest request) async {
    requests.add(request);
    return _responder(request);
  }
}
