import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import 'agent_client.dart';
import 'seed_repository.dart';

final agentClientProvider = Provider<AgentGateway>((ref) {
  return AgentClient();
});

final seedRepositoryProvider = FutureProvider<SeedRepository>(
  (ref) => SeedRepository.load(),
);

final seedBundleProvider = FutureProvider<MarketBundle>((ref) async {
  final repository = await ref.watch(seedRepositoryProvider.future);
  return repository.bundle;
});

final marketsProvider = FutureProvider<List<Market>>((ref) async {
  final repository = await ref.watch(seedRepositoryProvider.future);
  return repository.markets;
});

final marketProvider = FutureProvider.family<Market, String>((
  ref,
  marketId,
) async {
  final repository = await ref.watch(seedRepositoryProvider.future);
  return repository.market(marketId);
});

final marketSeriesProvider = FutureProvider.family<DataSeries, String>((
  ref,
  seriesId,
) async {
  final repository = await ref.watch(seedRepositoryProvider.future);
  return repository.series(seriesId);
});

final marketEventsProvider = FutureProvider.family<List<EventTick>, String>((
  ref,
  marketId,
) async {
  final repository = await ref.watch(seedRepositoryProvider.future);
  return repository.eventsForMarket(marketId);
});

final marketAnalogsProvider = FutureProvider.family<List<MarketAnalog>, String>(
  (ref, marketId) async {
    final repository = await ref.watch(seedRepositoryProvider.future);
    return repository.analogsForMarket(marketId);
  },
);

final dashboardSpecProvider = FutureProvider.family<DashboardSpec, String>((
  ref,
  marketId,
) async {
  final repository = await ref.watch(seedRepositoryProvider.future);
  return repository.defaultDashboardFor(marketId);
});
