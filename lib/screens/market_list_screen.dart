import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/data.dart';
import '../design/vantage_tokens.dart';
import '../models/models.dart';
import '../widgets/vantage_surface.dart';

class MarketListScreen extends ConsumerWidget {
  const MarketListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final markets = ref.watch(marketsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Vantage', style: vUi(22, w: FontWeight.w700)),
        backgroundColor: VColors.ink,
        surfaceTintColor: Colors.transparent,
      ),
      body: markets.when(
        data: (items) => ListView.separated(
          padding: const EdgeInsets.fromLTRB(
            VSpace.l,
            VSpace.m,
            VSpace.l,
            VSpace.xxl,
          ),
          itemBuilder: (context, index) {
            return _MarketListTile(market: items[index]);
          },
          separatorBuilder: (context, index) =>
              const SizedBox(height: VSpace.m),
          itemCount: items.length,
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => _LoadError(message: error.toString()),
      ),
    );
  }
}

class _MarketListTile extends StatelessWidget {
  const _MarketListTile({required this.market});

  final Market market;

  @override
  Widget build(BuildContext context) {
    return VantageSurface(
      padding: const EdgeInsets.all(VSpace.m),
      child: InkWell(
        borderRadius: BorderRadius.circular(VRadius.card),
        onTap: () => context.go('/markets/${market.id}'),
        child: Padding(
          padding: const EdgeInsets.all(VSpace.xs),
          child: Row(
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
                          label: market.isResolved ? 'resolved' : 'live',
                          color: market.isResolved
                              ? VColors.resolved
                              : VColors.rise,
                        ),
                      ],
                    ),
                    const SizedBox(height: VSpace.m),
                    Text(
                      market.title,
                      style: vUi(18, w: FontWeight.w600).copyWith(height: 1.16),
                    ),
                    const SizedBox(height: VSpace.s),
                    Text(
                      '${market.platform} · ${market.ticker}',
                      style: vMono(11, c: VColors.textFaint),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: VSpace.m),
              const Icon(Icons.chevron_right, color: VColors.textDim),
            ],
          ),
        ),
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
