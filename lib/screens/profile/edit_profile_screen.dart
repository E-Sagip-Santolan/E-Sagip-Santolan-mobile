
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/auth_controller.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _contactController;
  late final TextEditingController _addressController;
  late final TextEditingController _trainingController;

  String? _availability;

  @override
  void initState() {
    super.initState();

    final user = context.read<AuthController>().user ?? {};

    _nameController = TextEditingController(
      text: user['name']?.toString() ?? '',
    );
    _contactController = TextEditingController(
      text: user['contact_number']?.toString() ?? '',
    );
    _addressController = TextEditingController(
      text: user['address']?.toString() ?? '',
    );
    _trainingController = TextEditingController(
      text: user['training']?.toString() ?? '',
    );

    _availability = user['availability']?.toString();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    final controller = context.read<AuthController>();

    await controller.updateProfile({
      'name': _nameController.text.trim(),
      'contact_number': _contactController.text.trim(),
      'address': _addressController.text.trim(),
      'training': _trainingController.text.trim(),
      'availability': _availability,
    });

    if (!mounted) return;

    if (controller.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(controller.error!)),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile updated successfully.')),
    );

    Navigator.pop(context);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _contactController.dispose();
    _addressController.dispose();
    _trainingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authController = context.watch<AuthController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Name is required.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _contactController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Contact Number',
                  hintText: '09xxxxxxxxx or +639xxxxxxxxx',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Contact number is required.';
                  }

                  if (!RegExp(r'^(09\d{9}|\+639\d{9})$')
                      .hasMatch(value.trim())) {
                    return 'Enter a valid Philippine mobile number.';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _addressController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Address / Area',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Address is required.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _trainingController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Relevant Training',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _availability,
                decoration: const InputDecoration(
                  labelText: 'Availability',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'Weekdays',
                    child: Text('Weekdays'),
                  ),
                  DropdownMenuItem(
                    value: 'Weekends',
                    child: Text('Weekends'),
                  ),
                  DropdownMenuItem(
                    value: 'Anytime',
                    child: Text('Anytime'),
                  ),
                  DropdownMenuItem(
                    value: 'On-call',
                    child: Text('On-call'),
                  ),
                ],
                onChanged: (value) {
                  setState(() {
                    _availability = value;
                  });
                },
                validator: (value) {
                  if (value == null) {
                    return 'Please select your availability.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 28),
              SizedBox(
                height: 50,
                child: FilledButton(
                  onPressed:
                      authController.loading ? null : _saveProfile,
                  child: authController.loading
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('Save Changes'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
