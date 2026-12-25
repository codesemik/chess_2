import 'package:flutter/material.dart';
import '../l10n/localization_service.dart';
import '../theme/app_theme.dart';
import '../widgets/game_ui.dart';
import 'pve_screen.dart';
import 'store_screen.dart';
import 'game_screen.dart';
import 'cards_screen.dart';
import 'friends_screen.dart';

/// 5 sekmeli Clash Royale tarzı ana kabuk:
///   [0: Eğlence (PvE)] · [1: Mağaza] · [2: Savaş (Varsayılan)] · [3: Kartlar] · [4: Arkadaşlar]
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 2; // Ortadaki "Savaş" (Oyun) sekmesiyle açılır

  final ValueNotifier<String?> _matchNotifier = ValueNotifier<String?>(null);
  final ValueNotifier<String?> _roomCodeNotifier = ValueNotifier<String?>(null);

  void _switchTab(int index) => setState(() => _currentIndex = index);

  late final List<Widget> _screens = [
    const PveScreen(),
    const StoreScreen(),
    GameScreen(
      externalMatchNotifier: _matchNotifier,
      externalRoomCodeNotifier: _roomCodeNotifier,
      onSwitchTab: _switchTab,
    ),
    const CardsScreen(),
    FriendsScreen(
      onJoinMatch: (matchId) {
        setState(() => _currentIndex = 2);
        _matchNotifier.value = matchId;
      },
      onHostRoomCreated: (roomCode) {
        setState(() => _currentIndex = 2);
        _roomCodeNotifier.value = roomCode;
      },
    ),
  ];

  @override
  void dispose() {
    _matchNotifier.dispose();
    _roomCodeNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LocalizationService.instance,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: AppColors.topBar,
          body: GameBackdrop(
            child: SafeArea(
              bottom: false,
              child: IndexedStack(
                index: _currentIndex,
                children: _screens,
              ),
            ),
          ),
          bottomNavigationBar: GameBottomDock(
            currentIndex: _currentIndex,
            onTap: _switchTab,
            items: [
              GameBottomDockItem(
                icon: Icons.extension_outlined,
                activeIcon: Icons.extension,
                label: loc('nav_pve'),
                accent: AppColors.emerald,
              ),
              GameBottomDockItem(
                icon: Icons.storefront_outlined,
                activeIcon: Icons.storefront,
                label: loc('nav_store'),
                accent: AppColors.gold,
              ),
              GameBottomDockItem(
                icon: Icons.sports_kabaddi_outlined,
                activeIcon: Icons.sports_kabaddi,
                label: loc('nav_play'),
                accent: AppColors.gold,
              ),
              GameBottomDockItem(
                icon: Icons.style_outlined,
                activeIcon: Icons.style,
                label: loc('nav_cards'),
                accent: AppColors.skyBlue,
              ),
              GameBottomDockItem(
                icon: Icons.people_outline,
                activeIcon: Icons.people,
                label: loc('nav_friends'),
                accent: AppColors.arcane,
              ),
            ],
          ),
        );
      },
    );
  }
}
