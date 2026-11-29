import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/navigation/mood_bottom_navigation.dart';

class AppShell extends StatelessWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          navigationShell,
          Align(
            alignment: Alignment.bottomCenter,
            child: MoodBottomNavigation(
              currentIndex: navigationShell.currentIndex,
              labels: [
                l10n.navHome,
                l10n.navFavorites,
                l10n.navBookmarks,
                l10n.navSettings,
              ],
              semanticLabel: l10n.navigationLabel,
              onSelect: (index) {
                navigationShell.goBranch(
                  index,
                  initialLocation: index == navigationShell.currentIndex,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
