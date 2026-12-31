import 'package:flutter_test/flutter_test.dart';
import 'package:revox_music/main.dart';

void main() {
  testWidgets('shows the REVOX Music foundation screen', (tester) async {
    await tester.pumpWidget(const RevoxMusicApp());
    expect(find.text('REVOX'), findsOneWidget);
    expect(find.text('Music, without limits.'), findsOneWidget);
    expect(find.text('Flutter UI + Rust core'), findsOneWidget);
  });
}
