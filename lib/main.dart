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
  String _status = 'Not asked yet';

  Future<void> _askLocation() async {
    final result = await Permission.location.request();
    setState(() {
      _status = result.toString();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cuedo')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Location: $_status'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _askLocation,
              child: const Text('Allow location'),
            ),
          ],
        ),
      ),
    );
  }
}
