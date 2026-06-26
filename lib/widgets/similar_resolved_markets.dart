import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../design/vantage_tokens.dart';
import '../render/render_data.dart';
import 'vantage_surface.dart';

class SimilarResolvedRow extends StatelessWidget {
  const SimilarResolvedRow({required this.markets, super.key});

  final List<MarketSummary> markets;

  @override
  Widget build(BuildContext context) {
    return SimilarResolvedMarkets(markets: markets);
  }
}

class SimilarResolvedMarkets extends StatelessWidget {
  const SimilarResolvedMarkets({required this.markets, super.key});

  final List<MarketSummary> markets;

  @override
  Widget build(BuildContext context) {
    return VantageSurface(
      padding: const EdgeInsets.symmetric(vertical: VSpace.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: VSpace.l),
            child: VantageSectionLabel(label: 'Similar resolved markets'),
          ),
          const SizedBox(height: VSpace.m),
          if (markets.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: VSpace.l),
              child: Text(
                'No resolved analogs returned.',
                style: vUi(14, c: VColors.textFaint),
              ),
            )
          else
            SizedBox(
              height: 232,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: VSpace.l),
                scrollDirection: Axis.horizontal,
                itemBuilder: (context, index) {
                  return _ResolvedMarketCard(market: markets[index]);
                },
                separatorBuilder: (context, index) =>
                    const SizedBox(width: VSpace.m),
                itemCount: markets.length,
              ),
            ),
        ],
      ),
    );
  }
}

class _ResolvedMarketCard extends StatelessWidget {
  const _ResolvedMarketCard({required this.market});

  final MarketSummary market;

  @override
  Widget build(BuildContext context) {
    final resolvedYes =
        (market.resolutionProbability ?? market.probability) >= 50;
    final chipColor = resolvedYes ? VColors.resolved : VColors.fall;

    return Container(
      width: 268,
      padding: const EdgeInsets.all(VSpace.m),
      decoration: BoxDecoration(
        color: VColors.panel2.withValues(alpha: 0.76),
        borderRadius: BorderRadius.circular(VRadius.card),
        border: Border.all(color: VColors.graticule),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  market.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: vUi(15, w: FontWeight.w600).copyWith(height: 1.15),
                ),
              ),
              const SizedBox(width: VSpace.s),
              VantagePill(label: resolvedYes ? 'YES' : 'NO', color: chipColor),
            ],
          ),
          const SizedBox(height: VSpace.m),
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: VColors.ink.withValues(alpha: 0.26),
                borderRadius: BorderRadius.circular(VRadius.ctrl),
                border: Border.all(
                  color: VColors.graticule.withValues(alpha: 0.8),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(VSpace.s),
                child: _MiniTrace(points: market.series),
              ),
            ),
          ),
          const SizedBox(height: VSpace.m),
          Text(
            market.pattern ?? market.category,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: vUi(12, c: VColors.textDim).copyWith(height: 1.25),
          ),
        ],
      ),
    );
  }
}

class _MiniTrace extends StatelessWidget {
  const _MiniTrace({required this.points});

  final List<double> points;

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) {
      return Center(
        child: Text('No trace', style: vMono(10, c: VColors.textFaint)),
      );
    }

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: (points.length - 1).toDouble(),
        minY: 0,
        maxY: 100,
        lineTouchData: const LineTouchData(enabled: false),
        titlesData: const FlTitlesData(show: false),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) => FlLine(
            color: VColors.graticule.withValues(alpha: 0.36),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: points
                .asMap()
                .entries
                .map((entry) => FlSpot(entry.key.toDouble(), entry.value))
                .toList(growable: false),
            isCurved: true,
            preventCurveOverShooting: true,
            color: VColors.rise,
            barWidth: 2,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: VColors.rise.withValues(alpha: 0.08),
            ),
          ),
        ],
      ),
    );
  }
}
