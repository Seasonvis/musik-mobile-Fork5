import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../widgets/mini_player.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final _history = <int>[];

  @override
  void initState() {
    super.initState();
    _remember(widget.navigationShell.currentIndex);
  }

  @override
  void didUpdateWidget(covariant MainShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    _remember(widget.navigationShell.currentIndex);
  }

  void _remember(int index) {
    if (_history.isNotEmpty && _history.last == index) return;
    _history.remove(index);
    _history.add(index);
  }

  void _goBranch(int index) {
    _remember(index);
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  int get _bottomIndex => switch (widget.navigationShell.currentIndex) {
    3 => 1,
    4 => 2,
    5 => 3,
    _ => 0,
  };

  Future<void> _showMenu() async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: MusikColors.surfaceStrong,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Все разделы',
              style: Theme.of(sheetContext).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              childAspectRatio: 2.25,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              children: [
                _MenuTile(
                  icon: Icons.home_rounded,
                  label: 'Главная',
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _goBranch(0);
                  },
                ),
                _MenuTile(
                  icon: Icons.play_circle_rounded,
                  label: 'Сейчас играет',
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _goBranch(1);
                  },
                ),
                _MenuTile(
                  icon: Icons.queue_music_rounded,
                  label: 'Коллекция',
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _goBranch(2);
                  },
                ),
                _MenuTile(
                  icon: Icons.settings_rounded,
                  label: 'Настройки',
                  onTap: () {
                    Navigator.pop(sheetContext);
                    context.push('/settings');
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _onBottomTap(int index) {
    switch (index) {
      case 0:
        _showMenu();
      case 1:
        _goBranch(3);
      case 2:
        _goBranch(4);
      case 3:
        _goBranch(5);
    }
  }

  void _onPopInvoked(bool didPop, Object? result) {
    if (didPop) return;
    if (_history.length > 1) {
      _history.removeLast();
      widget.navigationShell.goBranch(_history.last);
      return;
    }
    if (widget.navigationShell.currentIndex != 0) {
      _remember(0);
      widget.navigationShell.goBranch(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final navigationShell = widget.navigationShell;
    final showMini = navigationShell.currentIndex != 1;

    return PopScope(
      canPop: navigationShell.currentIndex == 0 && _history.length <= 1,
      onPopInvokedWithResult: _onPopInvoked,
      child: Scaffold(
        body: navigationShell,
        bottomNavigationBar: SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(10, 0, 10, 8),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xF21B1D21),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: MusikColors.line),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.38),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(23),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showMini) const MiniPlayer(),
                  NavigationBar(
                    selectedIndex: _bottomIndex,
                    onDestinationSelected: _onBottomTap,
                    destinations: const [
                      NavigationDestination(
                        icon: Icon(Icons.grid_view_outlined),
                        selectedIcon: Icon(Icons.grid_view_rounded),
                        label: 'Меню',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.equalizer_outlined),
                        selectedIcon: Icon(Icons.equalizer_rounded),
                        label: 'Эквалайзер',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.search_rounded),
                        selectedIcon: Icon(Icons.manage_search_rounded),
                        label: 'Поиск',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.person_outline_rounded),
                        selectedIcon: Icon(Icons.person_rounded),
                        label: 'Профиль',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        backgroundColor: Colors.transparent,
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: MusikColors.control,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: MusikColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              Icon(icon, color: MusikColors.accent2),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
