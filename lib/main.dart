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

class _PermissionScreenState extends State<PermissionScreen> {
  PermissionStatus? _status;

  @override
  void initState() {
    super.initState();
    _checkStatus();
  }

  Future<void> _checkStatus() async {
    final status = await Permission.location.status;
    if (!mounted) return;
    setState(() {
      _status = status;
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

  String get _buttonText {
    if (_status == PermissionStatus.granted) return 'Location allowed';
    if (_status == PermissionStatus.permanentlyDenied) return 'Open settings';
    return 'Allow location';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cuedo')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Location: ${_status ?? 'checking...'}'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _status == PermissionStatus.granted
                  ? null
                  : _askLocation,
              child: Text(_buttonText),
            ),
          ],
        ),
      ),
    );
  }
}
