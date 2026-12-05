import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mood/data/settings/launcher_icon_service.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('launcher icon switching enables exactly the selected alias', (
    tester,
  ) async {
    final service = LauncherIconService();

    for (final slot in ['dark', 'powder-alt', 'light', 'default']) {
      await service.apply(slot);
      expect(
        await service.enabledSlot(),
        slot,
        reason: 'after applying $slot',
      );
    }
  });
}
