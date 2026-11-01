import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() {
          _index = i;
          _tick++;
        }),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.place_outlined),
            selectedIcon: Icon(Icons.place),
            label: 'Places',
          ),
          NavigationDestination(icon: Icon(Icons.history), label: 'Activity'),
          NavigationDestination(icon: Icon(Icons.tune), label: 'Settings'),
        ],
      ),
    );
  }
}
