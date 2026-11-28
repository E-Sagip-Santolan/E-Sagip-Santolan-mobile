
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../data/auth_controller.dart';

class RejectedScreen extends StatelessWidget {
  final String? reason;

  const RejectedScreen({
    super.key,
    this.reason,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.cancel_outlined,
                  size: 88,
                  color: Color(0xFFEF4444),
                ),
                const SizedBox(height: 24),
                Text(
                  'Application Rejected',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Unfortunately, your volunteer application was not approved.',
                  textAlign: TextAlign.center,
                ),
                if (reason != null && reason!.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Reason for rejection',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(reason!),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () async {
  await context.read<AuthController>().logout();
},
                    child: const Text('Back to Login'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
