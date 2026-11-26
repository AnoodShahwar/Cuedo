import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme.dart';
import '../watch_control.dart';
import 'activity_screen.dart';
import 'places_screen.dart';
import 'settings_screen.dart';
import 'setup_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  static const _setupSeenKey = 'setup_seen';

  int _index = 0;

  /// Bumped whenever a tab is opened or the app is resumed, so the tabs
  /// that show live information reload it.
  int _tick = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowSetup());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Opens Setup once, the first time the app is launched.
  Future<void> _maybeShowSetup() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_setupSeenKey) ?? false) return;
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SetupScreen()),
    );
    await prefs.setBool(_setupSeenKey, true);
    WatchControl.ensureRunning();
    if (mounted) setState(() => _tick++);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      WatchControl.ensureRunning();
      setState(() => _tick++);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          PlacesScreen(tick: _tick),
          ActivityScreen(tick: _tick),
          const SettingsScreen(),
        ],
      ),
      bottomNavigationBar: _FloatingNav(
        index: _index,
        onTap: (i) => setState(() {
          _index = i;
          _tick++;
        }),
      ),
    );
  }
}

class _FloatingNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const _FloatingNav({required this.index, required this.onTap});

  static const _items = [
    (Icons.place_outlined, Icons.place, 'Places'),
    (Icons.history, Icons.history, 'Activity'),
    (Icons.tune, Icons.tune, 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      minimum: const EdgeInsets.only(bottom: 12),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: cuedoSurface,
          borderRadius: BorderRadius.circular(36),
          border: Border.all(color: cuedoBorder),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (var i = 0; i < _items.length; i++)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onTap(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: i == index ? cuedoAccent : Colors.transparent,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        i == index ? _items[i].$2 : _items[i].$1,
                        color: i == index ? cuedoOnAccent : cuedoMuted,
                      ),
                      if (i == index) ...[
                        const SizedBox(width: 8),
                        Text(
                          _items[i].$3,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: cuedoOnAccent,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
