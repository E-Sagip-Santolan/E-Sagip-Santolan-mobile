
import 'package:material_ui/material_ui.dart';

class OperationsScreen extends StatelessWidget {
  const OperationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Operations'),
      ),
      body: const Center(
        child: Text(
          'Operations Screen',
          style: TextStyle(fontSize: 20),
        ),
      ),
    );
  }
}
