
import 'package:material_ui/material_ui.dart';

class CommunityScreen extends StatelessWidget {
  const CommunityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Community'),
      ),
      body: const Center(
        child: Text(
          'Community Screen',
          style: TextStyle(fontSize: 20),
        ),
      ),
    );
  }
}
