import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/auth_controller.dart';
import '../../theme/app_colors.dart';
import '../../utils/name_capitalization_formatter.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  static const _backdropColor = Color(0xFF151C28);
  static const _primaryBlue = Color(0xFF2563EB);
  static const _buttonBlue = Color(0xFF3B82F6);
  static const _badgeBlue = Color(0xFFDBEAFE);
  static const _darkHeading = Color(0xFF0F172A);
  static const _mutedIcon = Color(0xFF94A3B8);

  static const _validAvailabilities = [
    'available',
    'unavailable',
    'on_operation',
  ];

  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _contactController;
  late final TextEditingController _addressController;
  late final TextEditingController _trainingController;

  String _availability = 'available';

  @override
  void initState() {
    super.initState();

    final user = context.read<AuthController>().user ?? {};

    _nameController = TextEditingController(
      text: user['name']?.toString() ?? '',
    );
    _emailController = TextEditingController(
      text: user['email']?.toString() ?? '',
    );
    final rawContact =
        (user['contact_number'] ?? user['phone'])?.toString().trim() ?? '';
    final normalizedContact = rawContact.startsWith('+639')
        ? '0${rawContact.substring(3)}'
        : rawContact.replaceAll(RegExp(r'\D'), '');

    _contactController = TextEditingController(
      text: normalizedContact.length > 11
          ? normalizedContact.substring(0, 11)
          : normalizedContact,
    );
    _addressController = TextEditingController(
      text: (user['address_area'] ?? user['address'])?.toString() ?? '',
    );
    _trainingController = TextEditingController(
      text: user['training']?.toString() ?? '',
    );

    final rawAvailability = user['availability']?.toString();
    if (rawAvailability != null &&
        _validAvailabilities.contains(rawAvailability)) {
      _availability = rawAvailability;
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    final controller = context.read<AuthController>();

    await controller.updateProfile({
      'name': _nameController.text.trim(),
      'contact_number': _contactController.text.trim(),
      'address_area': _addressController.text.trim(),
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
    _emailController.dispose();
    _contactController.dispose();
    _addressController.dispose();
    _trainingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authController = context.watch<AuthController>();

    return Scaffold(
      backgroundColor: _backdropColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.22),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Person icon badge
                            Center(
                              child: Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  color: _badgeBlue,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Icon(
                                  Icons.account_circle_outlined,
                                  size: 26,
                                  color: _primaryBlue,
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),

                            const Text(
                              'Personal information',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _darkHeading,
                                fontSize: 21,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Keep your volunteer details accurate and up to date.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 11.5,
                              ),
                            ),
                            const SizedBox(height: 20),

                            _fieldLabel('Full name'),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _nameController,
                              keyboardType: TextInputType.name,
                              textCapitalization: TextCapitalization.words,
                              inputFormatters: const [
                                NameCapitalizationFormatter(),
                              ],
                              decoration: _inputDecoration('Enter your full name'),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Name is required.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),

                            _fieldLabel('Email address'),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _emailController,
                              readOnly: true,
                              style: const TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 13,
                              ),
                              decoration: _inputDecoration('Email address'),
                            ),
                            const SizedBox(height: 14),

                            _fieldLabel('Mobile number'),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _contactController,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(11),
                              ],
                              decoration: _inputDecoration(
                                '09XXXXXXXXX (11 digits)',
                              ),
                              validator: (value) {
                                final digits = value?.trim() ?? '';
                                if (digits.isEmpty) {
                                  return 'Contact number is required.';
                                }
                                if (!RegExp(r'^09\d{9}$').hasMatch(digits)) {
                                  return 'Enter a valid 11-digit mobile number starting with 09.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),

                            _fieldLabel('Home address'),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _addressController,
                              decoration: _inputDecoration(
                                'e.g. F. Mariano Ave., Barangay Santolan',
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Address is required.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),

                            _fieldLabel('Relevant training (optional)'),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _trainingController,
                              decoration: _inputDecoration(
                                'e.g. Red Cross Basic First Aid',
                              ),
                            ),
                            const SizedBox(height: 14),

                            _fieldLabel('Availability'),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              initialValue: _availability,
                              decoration: _inputDecoration('Select availability'),
                              items: const [
                                DropdownMenuItem(
                                  value: 'available',
                                  child: Text('Available'),
                                ),
                                DropdownMenuItem(
                                  value: 'on_operation',
                                  child: Text('On Operation'),
                                ),
                                DropdownMenuItem(
                                  value: 'unavailable',
                                  child: Text('Unavailable'),
                                ),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _availability = value);
                                }
                              },
                            ),
                            const SizedBox(height: 22),

                            // Save changes button
                            Container(
                              height: 46,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: [
                                  BoxShadow(
                                    color: _buttonBlue.withValues(alpha: 0.35),
                                    blurRadius: 12,
                                    offset: const Offset(0, 5),
                                  ),
                                ],
                              ),
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: _buttonBlue,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                onPressed: authController.loading
                                    ? null
                                    : _saveProfile,
                                child: authController.loading
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text(
                                        'Save changes',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Top-right close button
                    Positioned(
                      top: 14,
                      right: 14,
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          tooltip: 'Close',
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: AppColors.secondaryText,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.primaryText,
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: color),
        );

    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: _mutedIcon, fontSize: 13),
      filled: true,
      fillColor: AppColors.background,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: border(AppColors.border),
      enabledBorder: border(AppColors.border),
      focusedBorder: border(_primaryBlue),
      errorBorder: border(AppColors.error),
      focusedErrorBorder: border(AppColors.error),
    );
  }
}
