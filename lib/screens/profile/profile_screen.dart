
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/auth_controller.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Widget _profileItem(String label, String value, IconData icon) {
    return ListTile(
      leading: Icon(icon, color: const Color(0xFF3B82F6)),
      title: Text(
        label,
        style: const TextStyle(fontSize: 12, color: Colors.grey),
      ),
      subtitle: Text(
        value.isEmpty ? 'Not provided' : value,
        style: const TextStyle(fontSize: 15),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authController = context.watch<AuthController>();
    final user = authController.user ?? {};

    final name = user['name']?.toString() ?? 'Volunteer';
    final email = user['email']?.toString() ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          IconButton(
            tooltip: 'Edit Profile',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const EditProfileScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 16),
          CircleAvatar(
            radius: 45,
            backgroundColor: const Color(0xFFDBEAFE),
            child: const Icon(
              Icons.person,
              size: 48,
              color: Color(0xFF3B82F6),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            name,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            email,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          Card(
            child: Column(
              children: [
                _profileItem(
                  'Contact Number',
                  user['contact_number']?.toString() ?? '',
                  Icons.phone_outlined,
                ),
                const Divider(height: 1),
                _profileItem(
                  'Address',
                  user['address']?.toString() ?? '',
                  Icons.location_on_outlined,
                ),
                const Divider(height: 1),
                _profileItem(
                  'Birth Date',
                  user['birth_date']?.toString() ?? '',
                  Icons.calendar_today_outlined,
                ),
                const Divider(height: 1),
                _profileItem(
                  'Availability',
                  user['availability']?.toString() ?? '',
                  Icons.access_time,
                ),
                const Divider(height: 1),
                _profileItem(
                  'Account Status',
                  user['status']?.toString() ?? '',
                  Icons.verified_user_outlined,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Volunteer Skills',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  if (user['skills'] is List &&
                      (user['skills'] as List).isNotEmpty)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: (user['skills'] as List)
                          .map(
                            (skill) => Chip(
                              label: Text(skill.toString()),
                            ),
                          )
                          .toList(),
                    )
                  else
                    const Text('No skills added yet.'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 28),
          OutlinedButton.icon(
            onPressed: authController.loading
                ? null
                : () async {
                    await context.read<AuthController>().logout();
                  },
            icon: const Icon(Icons.logout, color: Colors.red),
            label: const Text(
              'Logout',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}
