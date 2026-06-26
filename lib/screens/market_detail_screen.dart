import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/data.dart';
import '../design/vantage_tokens.dart';
import '../models/models.dart';
import '../render/component_renderer.dart';
import '../render/render_data.dart'
    show EvidenceItem, IndexRange, LayerDescriptor;
import '../widgets/ask_bar.dart';
import '../widgets/evidence_drawer.dart';
import '../widgets/layer_rail.dart';

class MarketDetailScreen extends ConsumerStatefulWidget {
  const MarketDetailScreen({required this.marketId, super.key});

  final String marketId;

  @override
  ConsumerState<MarketDetailScreen> createState() => _MarketDetailScreenState();
}

class _MarketDetailScreenState extends ConsumerState<MarketDetailScreen> {
  final List<ComponentSpec> _agentComponents = <ComponentSpec>[];
  final List<LayerDescriptor> _layers = <LayerDescriptor>[
    LayerDescriptor(
      id: 'base',
      label: 'Probability',
      color: VColors.lBinary,
      kind: 'base',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final bundle = ref.watch(seedBundleProvider);
    final dashboard = ref.watch(dashboardSpecProvider(widget.marketId));

    return Scaffold(
      appBar: AppBar(
        title: Text('Vantage', style: vUi(18, w: FontWeight.w700)),
        backgroundColor: VColors.ink,
        surfaceTintColor: Colors.transparent,
      ),
      body: bundle.when(
        data: (data) => dashboard.when(
          data: (spec) {
            final mergedSpec = DashboardSpec(
              dashboardTitle: spec.dashboardTitle,
              baseMarketId: spec.baseMarketId,
              generatedAt: spec.generatedAt,
              evidence: spec.evidence,
              components: <ComponentSpec>[
                ...spec.components,
                ..._agentComponents,
              ],
            );

            return Stack(
              children: [
                Positioned.fill(
                  child: DashboardView(
                    spec: mergedSpec,
                    data: data,
                    callbacks: VantageRenderCallbacks(
                      onExplainWindow: _explainWindow,
                      onEvidenceTap: (evidence) {
                        showEvidenceDrawer(
                          context,
                          title: evidence.label,
                          evidence: [_evidenceItem(evidence)],
                        );
                      },
                    ),
                  ),
                ),
                Positioned(
                  left: VSpace.l,
                  right: VSpace.l,
                  bottom: MediaQuery.paddingOf(context).bottom + VSpace.l,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      LayerRail(
                        layers: _layers,
                        onAddLayer: () => _submitAsk('Overlay WTI crude'),
                      ),
                      const SizedBox(height: VSpace.s),
                      AskBar(onSubmitted: _submitAsk),
                    ],
                  ),
                ),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => _LoadError(message: error.toString()),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => _LoadError(message: error.toString()),
      ),
    );
  }

  void _explainWindow(IndexRange range) {
    final repository = switch (ref.read(seedRepositoryProvider)) {
      AsyncData(:final value) => value,
      _ => null,
    };
    if (repository == null) {
      return;
    }
    final market = repository.market(widget.marketId);
    final events = repository.eventsForMarket(widget.marketId);
    final selectedEvents = events.take(2).toList(growable: false);
    final eventLabels = selectedEvents
        .map((event) => event.label)
        .join(' and ');

    setState(() {
      _agentComponents.add(
        ComponentSpec.agentNarrative(
          text: eventLabels.isEmpty
              ? 'The selected window moved as recorded in the bundled trace.'
              : 'The selected window moved around $eventLabels in the bundled trace.',
          confidence: selectedEvents.isEmpty
              ? Confidence.low
              : Confidence.medium,
          caveat:
              'This scaffold ties the explanation to curated event metadata; it does not infer causality.',
          evidence: [
            for (final event in selectedEvents)
              Evidence(
                label: event.label,
                ref: event.ref,
                sourceUrl: event.sourceUrl,
              ),
            Evidence(label: market.ticker, ref: 'market:${market.id}'),
          ],
        ),
      );
    });
  }

  void _submitAsk(String question) {
    final repository = switch (ref.read(seedRepositoryProvider)) {
      AsyncData(:final value) => value,
      _ => null,
    };
    if (repository == null) {
      return;
    }
    final market = repository.market(widget.marketId);
    final lower = question.toLowerCase();

    if (lower.contains('analog') || lower.contains('similar')) {
      final analogMarketIds = repository
          .analogsForMarket(widget.marketId)
          .map((analog) => analog.analogMarketId)
          .toList(growable: false);
      setState(() {
        _agentComponents.add(
          ComponentSpec.similarResolved(marketIds: analogMarketIds),
        );
        _agentComponents.add(
          ComponentSpec.agentNarrative(
            text:
                'These are curated resolved analogs for ${market.ticker}; use them as comparison frames, not forecasts.',
            confidence: analogMarketIds.isEmpty
                ? Confidence.low
                : Confidence.medium,
            caveat:
                'The analog list is hand curated for the prototype and is not a statistical similarity score.',
            evidence: [
              for (final id in analogMarketIds)
                Evidence(
                  label: repository.market(id).ticker,
                  ref: 'market:$id',
                ),
            ],
          ),
        );
      });
      return;
    }

    final overlayId = lower.contains('wti') ? 'wti_crude' : null;
    if (overlayId == null) {
      setState(() {
        _agentComponents.add(
          ComponentSpec.agentNarrative(
            text: 'The scaffold recognizes overlay and analog requests for P0.',
            confidence: Confidence.low,
            caveat:
                'Wire the backend client to expand this into a broader natural-language agent loop.',
          ),
        );
      });
      return;
    }

    final events = repository.eventsForMarket(widget.marketId);
    setState(() {
      _layers.add(
        const LayerDescriptor(
          id: 'wti_crude',
          label: 'WTI crude',
          color: VColors.lExternal,
          kind: 'external',
        ),
      );
      _agentComponents.add(
        ComponentSpec.normalizedOverlay(
          baseSeriesId: market.probabilitySeriesId,
          overlayIds: const <String>['wti_crude'],
          normalization: 'zScore',
          annotations: events.map((event) => event.id).take(3).toList(),
        ),
      );
      _agentComponents.add(
        ComponentSpec.agentNarrative(
          text:
              'WTI crude is added as a normalized external layer beside ${market.ticker}. Read the shared movement as context rather than a causal claim.',
          confidence: Confidence.medium,
          caveat:
              'The overlay is z-scored client-side from bundled seed data; no live ingestion is running.',
          evidence: [
            Evidence(label: 'WTI crude', ref: 'series:$overlayId'),
            for (final event in events.take(2))
              Evidence(
                label: event.label,
                ref: event.ref,
                sourceUrl: event.sourceUrl,
              ),
          ],
        ),
      );
    });
  }

  EvidenceItem _evidenceItem(Evidence evidence) {
    return EvidenceItem(
      label: evidence.label,
      ref: evidence.ref,
      sourceUrl: evidence.sourceUrl,
      description: evidence.note,
      caveat: 'Evidence refs are validated against the bundled seed dataset.',
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(VSpace.l),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: vUi(14, c: VColors.fall),
        ),
      ),
    );
  }
}
