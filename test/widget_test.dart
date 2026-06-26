import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantage_p0/app.dart';

void main() {
  testWidgets('Vantage app renders the market list shell', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: VantageApp()));

    await tester.pump();
    expect(find.text('Vantage'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.textContaining('Fed'), findsWidgets);
  });
}
