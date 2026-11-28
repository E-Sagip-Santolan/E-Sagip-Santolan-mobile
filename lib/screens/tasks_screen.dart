
import 'package:material_ui/material_ui.dart';

class TasksScreen extends StatelessWidget {
  const TasksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Tasks'),
      ),
      body: const Center(
        child: Text(
          'My Tasks Screen',
          style: TextStyle(fontSize: 20),
        ),
      ),
    );
  }
}
