import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

void main() => runApp(const CuedoApp());

class CuedoApp extends StatelessWidget {
  const CuedoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(home: PermissionScreen());
  }
}

class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key});

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen>
    with WidgetsBindingObserver {
  PermissionStatus? _status;
  PermissionStatus? _bgStatus;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkStatus();
    }
  }

  Future<void> _checkStatus() async {
    final status = await Permission.location.status;
    final bgStatus = await Permission.locationAlways.status;
    if (!mounted) return;
    setState(() {
      _status = status;
      _bgStatus = bgStatus;
    });
  }

  Future<void> _askLocation() async {
    if (_status == PermissionStatus.permanentlyDenied) {
      await openAppSettings();
      return;
    }
    final result = await Permission.location.request();
    if (!mounted) return;
    setState(() {
      _status = result;
    });
  }

  Future<void> _askBackground() async {
    final result = await Permission.locationAlways.request();
    if (!mounted) return;
    setState(() {
      _bgStatus = result;
    });
  }

  String get _buttonText {
    if (_status == PermissionStatus.granted) return 'Location allowed';
    if (_status == PermissionStatus.permanentlyDenied) return 'Open settings';
    return 'Allow location';
  }

  @override
  Widget build(BuildContext context) {
    final foregroundGranted = _status == PermissionStatus.granted;
    final backgroundGranted = _bgStatus == PermissionStatus.granted;

    return Scaffold(
      appBar: AppBar(title: const Text('Cuedo')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('While using the app: ${_status ?? 'checking...'}'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: foregroundGranted ? null : _askLocation,
              child: Text(_buttonText),
            ),
            const SizedBox(height: 32),
            Text('All the time: ${_bgStatus ?? 'checking...'}'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: (foregroundGranted && !backgroundGranted)
                  ? _askBackground
                  : null,
              child: Text(
                backgroundGranted
                    ? 'All the time allowed'
                    : 'Allow all the time',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
