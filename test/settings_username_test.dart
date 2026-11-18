import 'package:flutter_test/flutter_test.dart';

import 'package:uniflow_mobile/screens/settings.dart';
import 'layout_test_support.dart';

void main() {
  testWidgets('les réglages campus ne proposent pas de pseudo de messagerie indépendant', (tester) async {
    await tester.pumpWidget(host(const SettingsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Pseudo de messagerie'), findsNothing);
    expect(find.textContaining('@uniflow.cm'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
