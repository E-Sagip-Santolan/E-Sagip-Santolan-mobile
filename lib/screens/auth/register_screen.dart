
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/auth_controller.dart';
import '../../data/skills_repository.dart';
import 'privacy_consent_screen.dart';


class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _contactController = TextEditingController();
  final _addressController = TextEditingController();
  final _trainingController = TextEditingController();

  final SkillsRepository _skillsRepository = SkillsRepository();

  Map<String, List<Skill>> _skillCategories = {};
  final Set<int> _selectedSkills = {};

  DateTime? _birthDate;
  String? _availability;

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _livesInBarangay = false;
  bool _privacyConsent = false;
  bool _isFormValid = false;
  bool _loadingSkills = true;

  String? _skillsError;

  @override
  void initState() {
    super.initState();
    _loadSkills();
  }

  Future<void> _loadSkills() async {
  try {
    final skills = await _skillsRepository.getSkillsByCategory();

    if (!mounted) return;

    setState(() {
      _skillCategories = skills;
      _loadingSkills = false;
      _skillsError = null;
    });
  } catch (e) {
    if (!mounted) return;

    setState(() {
      _loadingSkills = false;
      _skillsError = e.toString();
    });
  }
}
  void _updateFormValidity() {
    final formValid = _formKey.currentState?.validate() ?? false;

    setState(() {
      _isFormValid = formValid &&
          _birthDate != null &&
          _availability != null &&
          _livesInBarangay &&
          _privacyConsent;
    });
  }

  Future<void> _selectBirthDate() async {
    final now = DateTime.now();

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 18, now.month, now.day),
      firstDate: DateTime(1940),
      lastDate: DateTime(now.year - 18, now.month, now.day),
    );

    if (selectedDate != null) {
      setState(() {
        _birthDate = selectedDate;
      });

      _updateFormValidity();
    }
  }

  Future<void> _openPrivacyNotice() async {
    final accepted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const PrivacyConsentScreen(),
      ),
    );

    if (accepted == true) {
      setState(() {
        _privacyConsent = true;
      });

      _updateFormValidity();
    }
  }

  
Future<void> _register() async {
  if (!_isFormValid) return;

  final controller = context.read<AuthController>();

  await controller.register({
    'name': _nameController.text.trim(),
    'email': _emailController.text.trim(),
    'password': _passwordController.text,
    'password_confirmation': _confirmPasswordController.text,
    'contact_number': _contactController.text.trim(),
    'address_area': _addressController.text.trim(),
    'birthdate': _birthDate!.toIso8601String().split('T').first,
    'is_resident': _livesInBarangay,
    'availability': _availability,
    if (_trainingController.text.trim().isNotEmpty)
  'training': _trainingController.text.trim(),
    'skills': _selectedSkills.toList(),
    'consent': _privacyConsent,
    'policy_version': '1.0',
  });

  if (!mounted) return;

  if (controller.error != null) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(controller.error!)),
    );
    return;
  }

  Navigator.popUntil(context, (route) => route.isFirst);
}

  Widget _sectionTitle(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required String subtitle,
    required List<Widget> children,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 20),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle(title, subtitle),
            ...children,
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      border: const OutlineInputBorder(),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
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
        title: const Text('Volunteer Registration'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          onChanged: _updateFormValidity,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Join E-Sagip',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              const Text(
                'Register as a volunteer and become part of your community’s disaster response efforts.',
              ),
              const SizedBox(height: 24),

              // SECTION 1: ACCOUNT INFORMATION
              _buildSection(
                title: '1. Account Information',
                subtitle: 'Create your volunteer account.',
                children: [
                  TextFormField(
                    controller: _nameController,
                    decoration: _inputDecoration('Full Name'),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Full name is required.';
                      }
                      if (value.trim().length < 2) {
                        return 'Please enter a valid name.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: _inputDecoration('Email Address'),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Email is required.';
                      }

                      final emailRegex =
                          RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

                      if (!emailRegex.hasMatch(value.trim())) {
                        return 'Enter a valid email address.';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: _inputDecoration('Password').copyWith(
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility
                              : Icons.visibility_off,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Password is required.';
                      }

                      if (value.length < 8) {
                        return 'Password must be at least 8 characters.';
                      }

                      if (!RegExp(r'[A-Za-z]').hasMatch(value) ||
                          !RegExp(r'[0-9]').hasMatch(value)) {
                        return 'Password must contain letters and numbers.';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _confirmPasswordController,
                    obscureText: _obscureConfirmPassword,
                    decoration:
                        _inputDecoration('Confirm Password').copyWith(
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureConfirmPassword
                              ? Icons.visibility
                              : Icons.visibility_off,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscureConfirmPassword =
                                !_obscureConfirmPassword;
                          });
                        },
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please confirm your password.';
                      }

                      if (value != _passwordController.text) {
                        return 'Passwords do not match.';
                      }

                      return null;
                    },
                  ),
                ],
              ),

              // SECTION 2: PERSONAL INFORMATION
              _buildSection(
                title: '2. Personal Information',
                subtitle: 'Provide your contact and location details.',
                children: [
                  TextFormField(
                    controller: _contactController,
                    keyboardType: TextInputType.phone,
                    decoration: _inputDecoration(
                      'Contact Number',
                      hint: '09xxxxxxxxx or +639xxxxxxxxx',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Contact number is required.';
                      }

                      final phoneRegex = RegExp(
                        r'^(09\d{9}|\+639\d{9})$',
                      );

                      if (!phoneRegex.hasMatch(value.trim())) {
                        return 'Enter a valid Philippine mobile number.';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _addressController,
                    maxLines: 2,
                    decoration: _inputDecoration(
                      'Address / Area',
                      hint: 'Enter your complete address or area.',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Address is required.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: _selectBirthDate,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'Birth Date',
                        border: const OutlineInputBorder(),
                        errorText: _birthDate == null
                            ? 'Select your birth date. You must be 18 or older.'
                            : null,
                        suffixIcon: const Icon(Icons.calendar_today),
                      ),
                      child: Text(
                        _birthDate == null
                            ? 'Select your birth date'
                            : '${_birthDate!.month}/${_birthDate!.day}/${_birthDate!.year}',
                      ),
                    ),
                  ),
                ],
              ),

              // SECTION 3: SKILLS AND AVAILABILITY
              _buildSection(
                title: '3. Skills and Availability',
                subtitle: 'Select your skills and preferred availability.',
                children: [
                  const Text(
                    'Volunteer Skills',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                 if (_loadingSkills)
  const Center(child: CircularProgressIndicator())
else if (_skillsError != null)
  Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(_skillsError!),
      TextButton(
        onPressed: () {
          setState(() {
            _loadingSkills = true;
            _skillsError = null;
          });
          _loadSkills();
        },
        child: const Text('Retry'),
      ),
    ],
  )
else
  ..._skillCategories.entries.map((category) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              category.key,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              children: category.value.map((skill) {
                                return FilterChip(
  label: Text(skill.name),
  selected: _selectedSkills.contains(skill.id),
  onSelected: (selected) {
    setState(() {
      if (selected) {
        _selectedSkills.add(skill.id);
      } else {
        _selectedSkills.remove(skill.id);
      }
    });
    _updateFormValidity();
  },
);
                              }).toList(),
                            ),
                          ],
                        ),
                      );
                    }),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _trainingController,
                    maxLines: 2,
                    decoration: _inputDecoration(
                      'Relevant Training (Optional)',
                      hint: 'e.g. First Aid Training',
                    ),
                  ),
                  const SizedBox(height: 16),
                 DropdownButtonFormField<String>(
  initialValue: _availability,
  decoration: _inputDecoration('Availability'),
  items: const [
    DropdownMenuItem(
      value: 'available',
      child: Text('Available'),
    ),
    DropdownMenuItem(
      value: 'unavailable',
      child: Text('Unavailable'),
    ),
    DropdownMenuItem(
      value: 'on_operation',
      child: Text('On Operation'),
    ),
  ],
  onChanged: (value) {
    setState(() {
      _availability = value;
    });
    _updateFormValidity();
  },
  validator: (value) {
    if (value == null) {
      return 'Please select your availability.';
    }
    return null;
  },
),
                ],
              ),

              // SECTION 4: CONSENT
              _buildSection(
                title: '4. Consent and Agreement',
                subtitle: 'Confirm the following before submitting.',
                children: [
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _livesInBarangay,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text(
                      'I live in Barangay Santolan.',
                    ),
                    onChanged: (value) {
                      setState(() {
                        _livesInBarangay = value ?? false;
                      });
                      _updateFormValidity();
                    },
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _privacyConsent,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text(
                      'I agree to the privacy notice.',
                    ),
                    onChanged: (value) {
                      if (value == true) {
                        _openPrivacyNotice();
                      } else {
                        setState(() {
                          _privacyConsent = false;
                        });
                        _updateFormValidity();
                      }
                    },
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: _openPrivacyNotice,
                      child: const Text('Read Privacy Notice'),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _isFormValid &&
                          !authController.loading &&
                          !_loadingSkills
                      ? _register
                      : null,
                  child: authController.loading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('Create Account'),
                ),
              ),
              if (authController.isWakingServer)
  const Padding(
    padding: EdgeInsets.only(top: 12),
    child: Text(
      'Waking the server, this can take up to a minute.',
      textAlign: TextAlign.center,
    ),
  ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
