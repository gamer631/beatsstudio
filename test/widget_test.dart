import 'package:beatstudio/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders the BeatStudio studio home', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: BeatStudioApp()));
    expect(find.text('BEATSTUDIO'), findsOneWidget);
    expect(find.text('Step Sequencer'), findsOneWidget);
    expect(find.text('Piano Roll'), findsOneWidget);
    expect(find.text('M002–M003 · PROJECT + SEQUENCER'), findsOneWidget);
  });
}
