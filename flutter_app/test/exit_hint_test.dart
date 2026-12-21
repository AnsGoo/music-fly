import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musicfly/ui/exit_hint.dart';
import 'package:musicfly/ui/theme.dart';

void main() {
  Widget harness({required bool visible}) => MaterialApp(
        home: Scaffold(
          body: MfExitHint(visible: visible, label: '再滑一次退出应用'),
        ),
      );

  testWidgets('shows a themed pill with the label when visible', (tester) async {
    await tester.pumpWidget(harness(visible: true));
    await tester.pumpAndSettle();

    expect(find.text('再滑一次退出应用'), findsOneWidget);
    final container = tester.widget<Container>(
      find.ancestor(
        of: find.text('再滑一次退出应用'),
        matching: find.byType(Container),
      ),
    );
    final decoration = container.decoration! as BoxDecoration;
    expect(decoration.color, Mf.raised);
    expect(decoration.border, Border.all(color: Mf.border));
    expect(decoration.borderRadius, BorderRadius.circular(MfRadius.pill));
  });

  testWidgets('renders nothing when hidden', (tester) async {
    await tester.pumpWidget(harness(visible: false));
    await tester.pumpAndSettle();

    expect(find.text('再滑一次退出应用'), findsNothing);
    expect(find.byKey(const ValueKey('mf-exit-hint-pill')), findsNothing);
  });
}
