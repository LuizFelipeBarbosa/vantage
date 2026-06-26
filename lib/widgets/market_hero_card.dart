import 'package:flutter/material.dart';

import '../design/vantage_tokens.dart';
import '../render/render_data.dart';
import 'vantage_surface.dart';

class MarketHeroCard extends StatelessWidget {
  const MarketHeroCard({required this.market, super.key});

  final MarketSummary market;

  @override
  Widget build(BuildContext context) {
    final probability = market.probability.clamp(0, 100).toDouble();
    final resolved = market.resolutionLabel;

    return VantageSurface(
      backgroundColor: VColors.panel.withValues(alpha: 0.96),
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
                    Wrap(
                      spacing: VSpace.s,
                      runSpacing: VSpace.s,
                      children: [
                        VantagePill(
                          label: market.category,
                          color: VColors.iris,
                        ),
                        VantagePill(
                          label: market.status,
                          color: market.isResolved
                              ? VColors.resolved
                              : VColors.rise,
                        ),
                      ],
                    ),
                    const SizedBox(height: VSpace.l),
                    Text(
                      market.title,
                      style: vUi(25, w: FontWeight.w600).copyWith(height: 1.08),
                    ),
                    if (market.subtitle != null) ...[
                      const SizedBox(height: VSpace.s),
                      Text(
                        market.subtitle!,
                        style: vUi(
                          14,
                          c: VColors.textDim,
                        ).copyWith(height: 1.35),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: VSpace.l),
              _ProbabilityReadout(probability: probability, resolved: resolved),
            ],
          ),
          const SizedBox(height: VSpace.xl),
          ClipRRect(
            borderRadius: BorderRadius.circular(VRadius.ctrl),
            child: LinearProgressIndicator(
              minHeight: 7,
              value: probability / 100,
              backgroundColor: VColors.graticule.withValues(alpha: 0.65),
              valueColor: AlwaysStoppedAnimation<Color>(
                market.isResolved ? VColors.resolved : VColors.rise,
              ),
            ),
          ),
          const SizedBox(height: VSpace.l),
          Wrap(
            spacing: VSpace.s,
            runSpacing: VSpace.s,
            children: [
              if (market.volume != null)
                _MetricPill(label: 'Volume', value: market.volume!),
              if (market.liquidity != null)
                _MetricPill(label: 'Liquidity', value: market.liquidity!),
              if (market.spread != null)
                _MetricPill(label: 'Spread', value: market.spread!),
              if (market.resolutionProbability != null)
                _MetricPill(
                  label: 'Resolved',
                  value: '${market.resolutionProbability!.round()}%',
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProbabilityReadout extends StatelessWidget {
  const _ProbabilityReadout({required this.probability, this.resolved});

  final double probability;
  final String? resolved;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 86, maxWidth: 112),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '${probability.toStringAsFixed(1)}%',
            textAlign: TextAlign.right,
            style: vMono(24, w: FontWeight.w700, c: VColors.rise),
          ),
          const SizedBox(height: VSpace.xs),
          Text(
            resolved ?? 'implied',
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
            style: vMono(11, c: VColors.textFaint),
          ),
        ],
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: VColors.panel2.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(VRadius.ctrl),
        border: Border.all(color: VColors.graticule),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: VSpace.m,
          vertical: VSpace.s,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: vMono(10, c: VColors.textFaint)),
            const SizedBox(width: VSpace.s),
            Text(value, style: vMono(11, c: VColors.text)),
          ],
        ),
      ),
    );
  }
}
