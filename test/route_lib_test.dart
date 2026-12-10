import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mylanguageapp/lib/route.lib.dart';

class _RouteResult {
  const _RouteResult(this.value);

  final String value;
}

void main() {
  testWidgets('change returns the requested route result type', (tester) async {
    _RouteResult? routeResult;

    await tester.pumpWidget(
      MaterialApp(
        routes: {
          '/': (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                routeResult = await RouteLib.change<_RouteResult>(
                  context: context,
                  target: '/result',
                  safeHistory: true,
                );
              },
              child: const Text('Open'),
            ),
          ),
          '/result': (context) => Scaffold(
            body: TextButton(
              onPressed: () {
                Navigator.pop(context, const _RouteResult('saved'));
              },
              child: const Text('Return'),
            ),
          ),
        },
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Return'));
    await tester.pumpAndSettle();

    expect(routeResult?.value, 'saved');
  });
}
