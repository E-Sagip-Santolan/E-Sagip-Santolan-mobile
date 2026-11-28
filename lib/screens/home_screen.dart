
import 'package:material_ui/material_ui.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('E-Sagip'),
      ),
      body: const Center(
        child: Text(
          'Welcome to E-Sagip!',
          style: TextStyle(fontSize: 20),
        ),
      ),
    );
  }
}
