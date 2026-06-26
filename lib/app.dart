import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'design/vantage_theme.dart';
import 'screens/market_detail_screen.dart';
import 'screens/market_list_screen.dart';

final _router = GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const MarketListScreen(),
      routes: [
        GoRoute(
          path: 'markets/:marketId',
          builder: (context, state) {
            final marketId = state.pathParameters['marketId']!;
            return MarketDetailScreen(marketId: marketId);
          },
        ),
      ],
    ),
  ],
);

class VantageApp extends StatelessWidget {
  const VantageApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Vantage P0',
      debugShowCheckedModeBanner: false,
      theme: buildVantageTheme(),
      routerConfig: _router,
    );
  }
}
