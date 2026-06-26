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
import '../widgets/vantage_surface.dart';

class MarketDetailScreen extends ConsumerStatefulWidget {
  const MarketDetailScreen({required this.marketId, super.key});

  final String marketId;

  @override
  ConsumerState<MarketDetailScreen> createState() => _MarketDetailScreenState();
}

class _MarketDetailScreenState extends ConsumerState<MarketDetailScreen> {
  final List<ComponentSpec> _agentComponents = <ComponentSpec>[];
  final List<LayerDescriptor> _layers = <LayerDescriptor>[_baseLayer()];
  bool _agentPending = false;
  String? _agentError;

  static LayerDescriptor _baseLayer() {
    return LayerDescriptor(
      id: 'base',
      label: 'Probability',
      color: VColors.lBinary,
      kind: 'base',
    );
  }

  @override
  void didUpdateWidget(covariant MarketDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.marketId == widget.marketId) {
      return;
    }
    _agentComponents.clear();
    _layers
      ..clear()
      ..add(_baseLayer());
    _agentPending = false;
    _agentError = null;
  }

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

            return Column(
              children: [
                Expanded(
                  child: DashboardView(
                    spec: mergedSpec,
                    data: data,
                    callbacks: VantageRenderCallbacks(
                      onExplainWindow: (range) => _explainWindow(range, data),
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
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    VSpace.l,
                    0,
                    VSpace.l,
                    MediaQuery.paddingOf(context).bottom + VSpace.l,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_agentError case final message?) ...[
                        _AgentErrorBanner(message: message),
                        const SizedBox(height: VSpace.s),
                      ],
                      LayerRail(
                        layers: _layers,
                        onAddLayer: _agentPending
                            ? null
                            : () => _submitOverlay(data),
                      ),
                      const SizedBox(height: VSpace.s),
                      AskBar(
                        enabled: !_agentPending,
                        loading: _agentPending,
                        suggestions: _askSuggestions(data),
                        onSubmitted: (question) => _submitAsk(question, data),
                      ),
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

  void _explainWindow(IndexRange range, MarketBundle data) {
    final baseSeriesId = _baseProbabilitySeriesId(data);
    if (baseSeriesId == null) {
      _showAgentError('Unable to resolve the base probability series.');
      return;
    }

    _sendAgentRequest(
      AgentRequest(
        marketId: widget.marketId,
        intent: AgentIntent.explainMove,
        question: 'Explain the selected window',
        activeLayers: _activeLayerSeriesIds(data),
        context: <String, Object?>{
          'window': <int>[range.start, range.end],
        },
      ),
      data,
    );
  }

  void _submitAsk(String question, MarketBundle data) {
    if (_agentPending) {
      return;
    }

    final lower = question.toLowerCase();
    final intent = _intentForQuestion(lower, data);
    if (intent == null) {
      _showAgentError(_capabilityCopy(data));
      return;
    }

    final context = <String, Object?>{};
    if (intent == AgentIntent.overlay) {
      final overlay = _overlayCandidateForQuestion(lower, data);
      if (overlay == null) {
        _showAgentError(_noOverlayCopy(data));
        return;
      }
      context['overlayIds'] = <String>[overlay.id];
    }

    _sendAgentRequest(
      AgentRequest(
        marketId: widget.marketId,
        intent: intent,
        question: question,
        activeLayers: _activeLayerSeriesIds(data),
        context: context,
      ),
      data,
    );
  }

  void _submitOverlay(MarketBundle data) {
    final overlay = _preferredOverlayCandidate(data);
    if (overlay == null) {
      _showAgentError(_noOverlayCopy(data));
      return;
    }
    _submitAsk('Overlay ${overlay.label}', data);
  }

  AgentIntent? _intentForQuestion(String lowerQuestion, MarketBundle data) {
    if (lowerQuestion.contains('analog') || lowerQuestion.contains('similar')) {
      return AgentIntent.analogs;
    }
    if (lowerQuestion.contains('overlay') ||
        lowerQuestion.contains('compare') ||
        lowerQuestion.contains('comparison') ||
        _overlayCandidateForQuestion(lowerQuestion, data) != null) {
      return AgentIntent.overlay;
    }
    if (lowerQuestion.contains('explain') ||
        lowerQuestion.contains('why') ||
        lowerQuestion.contains('move') ||
        lowerQuestion.contains('window') ||
        lowerQuestion.contains('happened')) {
      return AgentIntent.explainMove;
    }
    return null;
  }

  List<String> _askSuggestions(MarketBundle data) {
    return <String>[
      'Explain latest move',
      if (_preferredOverlayCandidate(data) case final overlay?)
        'Overlay ${overlay.label}',
      if (data.analogsForMarket(widget.marketId).isNotEmpty)
        'Show similar resolved markets',
    ];
  }

  DataSeries? _preferredOverlayCandidate(MarketBundle data) {
    final candidates = data.overlayCandidatesForMarket(widget.marketId);
    for (final candidate in candidates) {
      if (_layers.every((layer) => layer.id != candidate.id)) {
        return candidate;
      }
    }
    return candidates.isEmpty ? null : candidates.first;
  }

  DataSeries? _overlayCandidateForQuestion(
    String lowerQuestion,
    MarketBundle data,
  ) {
    final candidates = data.overlayCandidatesForMarket(widget.marketId);
    final inactiveCandidates = candidates
        .where(
          (candidate) => _layers.every((layer) => layer.id != candidate.id),
        )
        .toList(growable: false);
    final eligibleCandidates = inactiveCandidates.isEmpty
        ? candidates
        : inactiveCandidates;
    for (final candidate in eligibleCandidates) {
      final haystack = '${candidate.id} ${candidate.label} ${candidate.source}'
          .toLowerCase();
      if (_words(lowerQuestion).any(haystack.contains)) {
        return candidate;
      }
    }
    if (lowerQuestion.contains('overlay') ||
        lowerQuestion.contains('compare') ||
        lowerQuestion.contains('comparison')) {
      return eligibleCandidates.isEmpty ? null : eligibleCandidates.first;
    }
    return null;
  }

  Iterable<String> _words(String value) {
    const ignored = <String>{
      'compare',
      'comparison',
      'data',
      'latest',
      'market',
      'move',
      'odds',
      'overlay',
      'series',
      'show',
    };
    return value
        .split(RegExp(r'[^a-z0-9]+'))
        .where((word) => word.length >= 3 && !ignored.contains(word));
  }

  String _capabilityCopy(MarketBundle data) {
    final actions = <String>[
      'explain moves',
      if (_preferredOverlayCandidate(data) != null) 'overlay a seeded series',
      if (data.analogsForMarket(widget.marketId).isNotEmpty)
        'show similar resolved markets',
    ];
    return 'Vantage can ${_joinCopy(actions)} for this seeded market.';
  }

  String _noOverlayCopy(MarketBundle data) {
    final market = data.market(widget.marketId);
    return 'No overlay series is available for ${market.title}. Try explaining a move or showing similar resolved markets.';
  }

  String _joinCopy(List<String> values) {
    if (values.isEmpty) {
      return 'answer seeded-market questions';
    }
    if (values.length == 1) {
      return values.single;
    }
    if (values.length == 2) {
      return '${values.first} or ${values.last}';
    }
    return '${values.take(values.length - 1).join(', ')}, or ${values.last}';
  }

  Future<void> _sendAgentRequest(
    AgentRequest request,
    MarketBundle data,
  ) async {
    if (_agentPending) {
      return;
    }

    setState(() {
      _agentPending = true;
      _agentError = null;
    });

    try {
      final response = await ref.read(agentClientProvider).ask(request);
      if (!mounted) {
        return;
      }
      setState(() {
        _agentComponents.addAll(response.components);
        _syncLayersFromComponents(response.components, data);
        _agentError = null;
      });
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      _showAgentError(_formatAgentError(error));
    } finally {
      if (mounted) {
        setState(() => _agentPending = false);
      }
    }
  }

  List<String> _activeLayerSeriesIds(MarketBundle data) {
    final ids = <String>[];
    final baseSeriesId = _baseProbabilitySeriesId(data);
    if (baseSeriesId != null) {
      ids.add(baseSeriesId);
    }
    for (final layer in _layers) {
      if (layer.id != 'base' && !ids.contains(layer.id)) {
        ids.add(layer.id);
      }
    }
    return ids;
  }

  String? _baseProbabilitySeriesId(MarketBundle data) {
    try {
      return data.market(widget.marketId).probabilitySeriesId;
    } on Object {
      return null;
    }
  }

  void _syncLayersFromComponents(
    List<ComponentSpec> components,
    MarketBundle data,
  ) {
    for (final component in components) {
      if (component case NormalizedOverlaySpec(:final overlayIds)) {
        for (final overlayId in overlayIds) {
          if (_layers.any((layer) => layer.id == overlayId)) {
            continue;
          }
          _layers.add(
            LayerDescriptor(
              id: overlayId,
              label: _seriesLabel(overlayId, data),
              color: _layerColor(_layers.length),
              kind: _seriesKindLabel(overlayId, data),
            ),
          );
        }
      }
    }
  }

  String _seriesLabel(String seriesId, MarketBundle data) {
    try {
      return data.series(seriesId).label;
    } on Object {
      return seriesId;
    }
  }

  String _seriesKindLabel(String seriesId, MarketBundle data) {
    try {
      return data.series(seriesId).isExternal ? 'external' : 'comparison';
    } on Object {
      return 'layer';
    }
  }

  Color _layerColor(int index) {
    const colors = [
      VColors.lExternal,
      VColors.lNumeric,
      VColors.lMulti,
      VColors.lNews,
    ];
    return colors[index % colors.length];
  }

  void _showAgentError(String message) {
    if (!mounted) {
      return;
    }
    setState(() {
      _agentError = message;
    });
  }

  String _formatAgentError(Object error) {
    final text = error.toString();
    for (final prefix in const ['Exception: ', 'Bad state: ']) {
      if (text.startsWith(prefix)) {
        return text.substring(prefix.length);
      }
    }
    return text;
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

class _AgentErrorBanner extends StatelessWidget {
  const _AgentErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return VantageSurface(
      padding: const EdgeInsets.all(VSpace.m),
      borderColor: VColors.fall.withValues(alpha: 0.7),
      backgroundColor: VColors.fall.withValues(alpha: 0.1),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: VColors.fall, size: 18),
          const SizedBox(width: VSpace.s),
          Expanded(
            child: Text(
              message,
              style: vUi(13, c: VColors.text).copyWith(height: 1.3),
            ),
          ),
        ],
      ),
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
