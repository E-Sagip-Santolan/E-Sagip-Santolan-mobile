
import 'package:material_ui/material_ui.dart';

import '../data/repositories.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _status = 'Not checked yet';
  bool _isLoading = false;

  Future<void> _checkHealth() async {
    setState(() {
      _isLoading = true;
      _status = 'Checking...';
    });

    try {
      final result = await healthRepository.checkHealth();

      setState(() {
        _status = result;
      });
    } catch (error) {
      setState(() {
        _status = 'Error: $error';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _status,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _isLoading ? null : _checkHealth,
              child: Text(_isLoading ? 'Checking...' : 'Check Backend'),
            ),
          ],
        ),
      ),
    );
  }
}
