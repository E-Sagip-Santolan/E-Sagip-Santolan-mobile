import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/auth_controller.dart';
import '../../data/skills_repository.dart';
import '../../theme/app_colors.dart';
import '../../utils/name_capitalization_formatter.dart';
import '../../widgets/skeleton_loader.dart';
import '../../widgets/unsaved_changes_dialog.dart';

class EditProfileScreen extends StatefulWidget {
  final SkillsRepository? skillsRepository;
  final bool asDialog;

  const EditProfileScreen({
    super.key,
    this.skillsRepository,
    this.asDialog = false,
  });

  /// Presents Personal Information as a frosted-blur modal dialog over the
  /// underlying Profile screen (matching the Figma modal design).
  static Future<void> showModal(
    BuildContext context, {
    SkillsRepository? skillsRepository,
  }) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close personal information',
      barrierColor: const Color(0xFF0F172A).withValues(alpha: 0.36),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return EditProfileScreen(
          skillsRepository: skillsRepository,
          asDialog: true,
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 6 * animation.value,
            sigmaY: 6 * animation.value,
          ),
          child: FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
              child: child,
            ),
          ),
        );
      },
    );
  }

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  static const _primaryBlue = Color(0xFF2563EB);
  static const _buttonBlue = Color(0xFF3B82F6);
  static Color get _badgeBlue => AppColors.softBlueBg;
  static Color get _darkHeading => AppColors.darkHeading;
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
  late final SkillsRepository _skillsRepository;

  String _availability = 'available';
  late final String _initialName;
  late final String _initialContact;
  late final String _initialAddress;
  late final String _initialTraining;
  late final String _initialAvailability;
  final Set<int> _initialSkills = {};
  Map<String, List<Skill>> _skillCategories = {};
  final Set<int> _selectedSkills = {};
  bool _loadingSkills = true;
  bool _skillsLoaded = false;
  String? _skillsError;

  bool get _hasUnsavedChanges {
    if (_nameController.text.trim() != _initialName) return true;
    if (_contactController.text.trim() != _initialContact) return true;
    if (_addressController.text.trim() != _initialAddress) return true;
    if (_trainingController.text.trim() != _initialTraining) return true;
    if (_availability != _initialAvailability) return true;
    if (_selectedSkills.length != _initialSkills.length ||
        !_selectedSkills.containsAll(_initialSkills)) {
      return true;
    }
    return false;
  }

  Future<void> _handleAttemptClose() async {
    if (!_hasUnsavedChanges) {
      Navigator.pop(context);
      return;
    }
    final discard = await showUnsavedChangesDialog(context);
    if (discard && mounted) {
      Navigator.pop(context);
    }
  }

  @override
  void initState() {
    super.initState();

    _skillsRepository = widget.skillsRepository ?? SkillsRepository();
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

    final rawSkills = user['skills'];
    if (rawSkills is List) {
      for (final item in rawSkills) {
        final rawId = item is Map ? item['id'] : item;
        final id =
            rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
        if (id != null) {
          _selectedSkills.add(id);
        }
      }
    }

    _initialName = _nameController.text.trim();
    _initialContact = _contactController.text.trim();
    _initialAddress = _addressController.text.trim();
    _initialTraining = _trainingController.text.trim();
    _initialAvailability = _availability;
    _initialSkills.addAll(_selectedSkills);

    _loadSkills();
  }

  Future<void> _loadSkills() async {
    setState(() {
      _loadingSkills = true;
      _skillsError = null;
    });
    try {
      final skills = await _skillsRepository.getSkillsByCategory();
      if (!mounted) return;
      setState(() {
        _skillCategories = skills;
        _loadingSkills = false;
        _skillsLoaded = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingSkills = false;
        _skillsError = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
      });
    }
  }

  Future<void> _saveProfile() async {
    HapticFeedback.lightImpact();
    if (!_formKey.currentState!.validate()) return;

    final controller = context.read<AuthController>();

    await controller.updateProfile({
      'name': _nameController.text.trim(),
      'contact_number': _contactController.text.trim(),
      'address_area': _addressController.text.trim(),
      'training': _trainingController.text.trim(),
      'availability': _availability,
      if (_skillsLoaded) 'skills': _selectedSkills.toList(),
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
    final maxModalHeight = MediaQuery.of(context).size.height * 0.82;

    final modalCard = ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: 440,
        maxHeight: maxModalHeight,
      ),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.9),
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.16),
                blurRadius: 30,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
                child: Form(
                        key: _formKey,
                        autovalidateMode: AutovalidateMode.onUnfocus,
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

                            Text(
                              'Personal information',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _darkHeading,
                                fontSize: 21,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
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
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[A-Za-zÀ-ÖØ-öø-ÿÑñ ]'),
                                ),
                                const NameCapitalizationFormatter(),
                              ],
                              decoration: _inputDecoration('Enter your full name'),
                              validator: (value) {
                                final trimmed = value?.trim() ?? '';
                                if (trimmed.isEmpty) {
                                  return 'Name is required.';
                                }
                                if (!RegExp(r'^[A-Za-zÀ-ÖØ-öø-ÿÑñ ]+$')
                                    .hasMatch(trimmed)) {
                                  return 'Full name must contain letters only.';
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
                              style: TextStyle(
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
                              maxLength: 200,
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
                            const SizedBox(height: 10),

                            _fieldLabel('Relevant training (optional)'),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _trainingController,
                              maxLength: 150,
                              decoration: _inputDecoration(
                                'e.g. Red Cross Basic First Aid',
                              ),
                            ),
                            const SizedBox(height: 10),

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
                            const SizedBox(height: 16),

                            // Skills selector
                            Row(
                              children: [
                                Expanded(child: _fieldLabel('Skills (optional)')),
                                if (_selectedSkills.isNotEmpty)
                                  Text(
                                    '${_selectedSkills.length} selected',
                                    style: const TextStyle(
                                      color: _primaryBlue,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            if (_loadingSkills)
                              const SkillChipsSkeleton()
                            else if (_skillsError != null &&
                                _skillCategories.isEmpty)
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.background,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Unable to load skills list right now.',
                                        style: TextStyle(
                                          color: AppColors.secondaryText,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: _loadSkills,
                                      child: const Text('Retry'),
                                    ),
                                  ],
                                ),
                              )
                            else
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.background,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: _skillCategories.entries.map((entry) {
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 10),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            entry.key.toUpperCase(),
                                            style: TextStyle(
                                              color: AppColors.secondaryText,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 0.7,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 8,
                                            children: entry.value.map((skill) {
                                              final selected = _selectedSkills
                                                  .contains(skill.id);
                                              return InkWell(
                                                borderRadius:
                                                    BorderRadius.circular(99),
                                                onTap: () {
                                                  HapticFeedback.selectionClick();
                                                  setState(() {
                                                    if (selected) {
                                                      _selectedSkills
                                                          .remove(skill.id);
                                                    } else {
                                                      _selectedSkills
                                                          .add(skill.id);
                                                    }
                                                  });
                                                },
                                                child: Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                    horizontal: 11,
                                                    vertical: 7,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: selected
                                                        ? AppColors.softBlueBg
                                                        : AppColors.surface,
                                                    borderRadius:
                                                        BorderRadius.circular(99),
                                                    border: Border.all(
                                                      color: selected
                                                          ? _primaryBlue
                                                          : AppColors.border,
                                                      width: selected ? 1.4 : 1,
                                                    ),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      if (selected) ...[
                                                        const Icon(
                                                          Icons.check_rounded,
                                                          size: 14,
                                                          color: _primaryBlue,
                                                        ),
                                                        const SizedBox(width: 4),
                                                      ],
                                                      Text(
                                                        skill.name,
                                                        style: TextStyle(
                                                          color: selected
                                                              ? _primaryBlue
                                                              : _darkHeading,
                                                          fontSize: 12,
                                                          fontWeight: selected
                                                              ? FontWeight.w700
                                                              : FontWeight.w500,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              );
                                            }).toList(),
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                ),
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

                    // Top-right close button (44x44 minimum touch target)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Center(
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.elevatedSurface,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 44,
                                minHeight: 44,
                              ),
                              tooltip: 'Close',
                              onPressed: _handleAttemptClose,
                              icon: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: AppColors.secondaryText,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );

    final content = widget.asDialog
        ? AnimatedPadding(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            padding: MediaQuery.viewInsetsOf(context),
            child: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 24,
                  ),
                  child: modalCard,
                ),
              ),
            ),
          )
        : Scaffold(
            backgroundColor: AppColors.background,
            body: Stack(
              children: [
                Positioned.fill(
                  child: Container(
                    color: const Color(0xFF0F172A).withValues(alpha: 0.18),
                  ),
                ),
                SafeArea(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 24,
                      ),
                      child: modalCard,
                    ),
                  ),
                ),
              ],
            ),
          );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _handleAttemptClose();
      },
      child: content,
    );
  }

  Widget _fieldLabel(String text) {
    return Text(
      text,
      style: TextStyle(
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
