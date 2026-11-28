
import 'package:material_ui/material_ui.dart';

class PrivacyConsentScreen extends StatelessWidget {
  const PrivacyConsentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy Notice'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.privacy_tip_outlined,
              size: 48,
              color: Color(0xFF3B82F6),
            ),
            const SizedBox(height: 20),
            Text(
              'Your Privacy Matters',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            Text(
              'E-Sagip collects personal information to support '
              'volunteer registration, account management, and '
              'post-disaster response operations.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            Text(
              'Information We Collect',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Your name, email address, contact number, address, '
              'birth date, volunteer skills, and availability.',
            ),
            const SizedBox(height: 20),
            Text(
              'How We Use Your Information',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Your information will be used for volunteer '
              'verification, coordination, and disaster response '
              'management by authorized personnel.',
            ),
            const SizedBox(height: 20),
            Text(
              'Data Protection',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'E-Sagip aims to protect your personal information '
              'and limit access to authorized users. The final '
              'privacy notice should be reviewed and approved '
              'by the barangay before deployment.',
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('I Understand'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
