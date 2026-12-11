import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/auth_controller.dart';
import '../../data/skills_repository.dart';
import '../../data/zones_repository.dart';
import '../../theme/app_colors.dart';
import '../../utils/name_capitalization_formatter.dart';
import '../../utils/structured_name.dart';
import '../../widgets/google_sign_in_button.dart';
import '../../widgets/password_strength_meter.dart';
import '../../widgets/skeleton_loader.dart';
import 'privacy_consent_screen.dart';

class RegisterScreen extends StatefulWidget {
  final bool isResubmit;
  final SkillsRepository? skillsRepository;
  final String? initialGoogleIdToken;
  final String? initialGoogleName;
  final String? initialGoogleEmail;

  const RegisterScreen({
    super.key,
    this.isResubmit = false,
    this.skillsRepository,
    this.initialGoogleIdToken,
    this.initialGoogleName,
    this.initialGoogleEmail,
  });

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const _logoAsset = 'assets/images/e-sagip_logo.png';
  static const _primaryBlue = Color(0xFF2563EB);
  static const _buttonBlue = Color(0xFF3B82F6);
  static const _brandBlue = Color(0xFF1D4ED8);
  static Color get _softBlue => AppColors.softBlueBg;
  static Color get _badgeBlue => AppColors.softBlueBg;
  static Color get _darkHeading => AppColors.darkHeading;
  static const _mutedIcon = Color(0xFF94A3B8);
  static const _maxIdBytes = 5 * 1024 * 1024; // 5 MB
  static const _idMaxDimension = 1600.0;
  static const _idImageQuality = 80;
  static const _totalSteps = 4;

  final _formKey = GlobalKey<FormState>();
  final _emailFieldKey = GlobalKey<FormFieldState<String>>();
  final _emailFocusNode = FocusNode();
  final _imagePicker = ImagePicker();
  int _currentStep = 0;

  final _lastNameController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _middleNameController = TextEditingController();
  String _nameExtension = '';
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _contactController = TextEditingController();
  final _addressDetailController = TextEditingController();
  final _trainingController = TextEditingController();

  late final SkillsRepository _skillsRepository;
  final ZonesRepository _zonesRepository = ZonesRepository();

  List<SantolanZone> _zones = ZonesRepository.fallbackZones;
  String? _selectedZoneName;
  bool _loadingZones = true;

  Map<String, List<Skill>> _skillCategories = {};
  final Set<int> _selectedSkills = {};

  DateTime? _birthDate;
  String? _availability = 'anytime';

  Uint8List? _idImageBytes;
  String? _idFileName;
  String? _idMimeType;
  String? _idError;
  bool _pickingId = false;

  Uint8List? _selfieImageBytes;
  String? _selfieFileName;
  String? _selfieMimeType;
  String? _selfieError;
  bool _pickingSelfie = false;

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _livesInBarangay = false;
  bool _privacyConsent = false;
  bool _loadingSkills = true;
  bool _showStepErrors = false;

  String? _skillsError;
  String? _serverEmailError;
  String? _serverBirthdateError;
  String? _lastVerifiedAvailableEmail;
  bool _checkingEmail = false;
  String? _googleIdToken;
  bool _googleLoading = false;

  @override
  void initState() {
    super.initState();
    _skillsRepository = widget.skillsRepository ?? SkillsRepository();
    _emailFocusNode.addListener(_onEmailFocusChanged);
    _loadSkills();
    _loadZones();
    if (!widget.isResubmit &&
        widget.initialGoogleIdToken != null &&
        widget.initialGoogleIdToken!.trim().isNotEmpty) {
      _googleIdToken = widget.initialGoogleIdToken!.trim();
      final gName = widget.initialGoogleName?.trim() ?? '';
      final gEmail = widget.initialGoogleEmail?.trim() ?? '';
      if (gName.isNotEmpty) {
        final parsed = StructuredName.fromFullName(gName);
        _firstNameController.text = parsed.firstName;
        _middleNameController.text = parsed.middleName;
        _lastNameController.text = parsed.lastName;
        _nameExtension = parsed.nameExtension;
      }
      if (gEmail.isNotEmpty) {
        _emailController.text = gEmail;
        _lastVerifiedAvailableEmail = gEmail.toLowerCase();
      }
    }
    if (widget.isResubmit) {
      _privacyConsent = true;
      _livesInBarangay = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _initResubmitProfile();
      });
    }
  }

  Future<void> _initResubmitProfile() async {
    final authController = context.read<AuthController>();
    _prefillFromUser(authController.user);

    final user = authController.user;
    final hasDetails = user != null &&
        ((user['contact_number'] ?? user['phone'])?.toString().isNotEmpty ==
                true ||
            (user['address_area'] ?? user['address'])?.toString().isNotEmpty ==
                true);
    if (!hasDetails && !authController.loading) {
      await authController.loadUser();
      if (!mounted) return;
      _prefillFromUser(authController.user);
    }
  }

  void _prefillFromUser(Map<String, dynamic>? user) {
    if (user == null) return;

    final structured = StructuredName.fromUser(user);
    final email = user['email']?.toString().trim() ?? '';
    final rawContact =
        (user['contact_number'] ?? user['phone'])?.toString().trim() ?? '';
    final digitsContact = rawContact.replaceAll(RegExp(r'[^0-9]'), '');
    final address =
        (user['address_area'] ?? user['address'])?.toString().trim() ?? '';
    final splitAddr = ZonesRepository.splitAddress(address, _zones);
    final training = user['training']?.toString().trim() ?? '';
    final rawBirthdate =
        (user['birthdate'] ?? user['birth_date'])?.toString().trim() ?? '';
    final parsedBirthdate = DateTime.tryParse(rawBirthdate);
    final rawSkills = user['skills'] is List ? user['skills'] as List : [];

    setState(() {
      if (_firstNameController.text.isEmpty &&
          structured.firstName.isNotEmpty) {
        _firstNameController.text = structured.firstName;
      }
      if (_middleNameController.text.isEmpty &&
          structured.middleName.isNotEmpty) {
        _middleNameController.text = structured.middleName;
      }
      if (_lastNameController.text.isEmpty && structured.lastName.isNotEmpty) {
        _lastNameController.text = structured.lastName;
      }
      if (_nameExtension.isEmpty && structured.nameExtension.isNotEmpty) {
        _nameExtension = structured.nameExtension;
      }
      if (email.isNotEmpty) {
        _emailController.text = email;
      }
      if (_contactController.text.isEmpty && digitsContact.isNotEmpty) {
        _contactController.text = digitsContact.length > 11
            ? digitsContact.substring(0, 11)
            : digitsContact;
      }
      if (_selectedZoneName == null && splitAddr.zoneName != null) {
        _selectedZoneName = splitAddr.zoneName;
      }
      if (_addressDetailController.text.isEmpty &&
          splitAddr.streetDetail.isNotEmpty) {
        _addressDetailController.text = splitAddr.streetDetail;
      }
      if (_trainingController.text.isEmpty && training.isNotEmpty) {
        _trainingController.text = training;
      }
      if (_birthDate == null && parsedBirthdate != null) {
        _birthDate = parsedBirthdate;
      }
      if (user['is_resident'] is bool) {
        _livesInBarangay = user['is_resident'] as bool;
      }
      if (_selectedSkills.isEmpty && rawSkills.isNotEmpty) {
        for (final skill in rawSkills) {
          final rawId = skill is Map ? skill['id'] : skill;
          final id = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
          if (id != null) {
            _selectedSkills.add(id);
          }
        }
      }
    });
  }

  Future<void> _continueWithGoogle() async {
    setState(() => _googleLoading = true);
    final auth = context.read<AuthController>();
    final result = await auth.continueWithGoogle();
    if (!mounted) return;
    setState(() => _googleLoading = false);

    if (result == null) {
      if (auth.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(auth.error!)),
        );
      }
      return;
    }

    if (!result.needsRegistration) {
      // Existing volunteer account matched this Gmail -> signed in directly.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
      Navigator.popUntil(context, (route) => route.isFirst);
      return;
    }

    final profile = result.googleProfile ?? const {};
    final gName = profile['name']?.toString().trim() ?? '';
    final gEmail = profile['email']?.toString().trim() ?? '';

    setState(() {
      _googleIdToken = result.idToken;
      if (gName.isNotEmpty) {
        final parsed = StructuredName.fromFullName(gName);
        _firstNameController.text = parsed.firstName;
        _middleNameController.text = parsed.middleName;
        _lastNameController.text = parsed.lastName;
        _nameExtension = parsed.nameExtension;
      }
      if (gEmail.isNotEmpty) {
        _emailController.text = gEmail;
        _lastVerifiedAvailableEmail = gEmail.toLowerCase();
      }
      _serverEmailError = null;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Verified Gmail pre-filled. Complete the remaining registration steps to continue.',
        ),
      ),
    );
  }

  Future<void> _onEmailFocusChanged() async {
    if (widget.isResubmit) return;
    if (!_emailFocusNode.hasFocus && _emailController.text.trim().isNotEmpty) {
      final isValidFormat = _emailFieldKey.currentState?.validate() ?? false;
      final email = _emailController.text.trim().toLowerCase();
      if (!isValidFormat ||
          _checkingEmail ||
          email == _lastVerifiedAvailableEmail) {
        return;
      }

      setState(() => _checkingEmail = true);
      final emailError =
          await context.read<AuthController>().checkEmailAvailability(email);
      if (!mounted) return;

      // Ignore stale result if the user edited the email while checking
      if (_emailController.text.trim().toLowerCase() != email) {
        setState(() => _checkingEmail = false);
        return;
      }

      setState(() {
        _checkingEmail = false;
        _serverEmailError = emailError;
        if (emailError == null) {
          _lastVerifiedAvailableEmail = email;
        }
      });
    }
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
        _skillsError = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
      });
    }
  }

  Future<void> _loadZones() async {
    final loaded = await _zonesRepository.fetchZones();
    if (!mounted) return;
    setState(() {
      _zones = loaded;
      _loadingZones = false;
      if (_selectedZoneName != null &&
          !_zones.any((z) => z.name == _selectedZoneName)) {
        _selectedZoneName = null;
      }
    });
  }

  Future<void> _pickSelfie() async {
    if (_pickingSelfie) return;
    setState(() {
      _pickingSelfie = true;
      _selfieError = null;
    });

    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        maxWidth: _idMaxDimension,
        maxHeight: _idMaxDimension,
        imageQuality: _idImageQuality,
      );

      if (picked == null) {
        if (mounted) setState(() => _pickingSelfie = false);
        return;
      }

      final bytes = await picked.readAsBytes();
      if (!mounted) return;

      if (bytes.lengthInBytes > 5 * 1024 * 1024) {
        setState(() {
          _pickingSelfie = false;
          _selfieError = 'Selfie photo exceeds the 5 MB limit. Please retake.';
        });
        return;
      }

      final lowerName = picked.name.toLowerCase();
      final mime = lowerName.endsWith('.png') ? 'image/png' : 'image/jpeg';

      setState(() {
        _selfieImageBytes = bytes;
        _selfieFileName = picked.name.isNotEmpty ? picked.name : 'selfie.jpg';
        _selfieMimeType = mime;
        _selfieError = null;
        _pickingSelfie = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _pickingSelfie = false;
        _selfieError =
            'Unable to open front camera. Please check camera permission and try again.';
      });
    }
  }

  bool _validateCurrentStep() {
    final fieldsValid = _formKey.currentState?.validate() ?? true;

    return switch (_currentStep) {
      0 => widget.isResubmit ? fieldsValid : (fieldsValid && _privacyConsent),
      1 => widget.isResubmit
          ? true
          : (_idImageBytes != null && _selfieImageBytes != null),
      2 => fieldsValid &&
          _selectedZoneName != null &&
          _birthDate != null &&
          _livesInBarangay,
      3 => _availability != null,
      _ => false,
    };
  }

  Future<void> _continueStep() async {
    HapticFeedback.lightImpact();
    setState(() => _showStepErrors = true);

    if (!_validateCurrentStep()) return;

    if (_currentStep == 0 && !widget.isResubmit) {
      final email = _emailController.text.trim().toLowerCase();
      if (email != _lastVerifiedAvailableEmail) {
        setState(() {
          _checkingEmail = true;
          _serverEmailError = null;
        });

        final emailError =
            await context.read<AuthController>().checkEmailAvailability(email);

        if (!mounted) return;

        if (emailError != null) {
          setState(() {
            _checkingEmail = false;
            _serverEmailError = emailError;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(emailError)),
          );
          return;
        }

        setState(() {
          _checkingEmail = false;
          _lastVerifiedAvailableEmail = email;
          _currentStep++;
          _showStepErrors = false;
        });
        return;
      }
    }

    setState(() {
      _currentStep++;
      _showStepErrors = false;
    });
  }

  void _previousStep() {
    if (_currentStep == 0) {
      Navigator.pop(context);
      return;
    }

    setState(() {
      _currentStep--;
      _showStepErrors = false;
    });
  }

  String? _detectAllowedMime(
    Uint8List bytes,
    String fileName, {
    String? reportedMime,
  }) {
    // Verify actual PNG magic bytes: 89 50 4E 47 0D 0A 1A 0A
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0D &&
        bytes[5] == 0x0A &&
        bytes[6] == 0x1A &&
        bytes[7] == 0x0A) {
      return 'image/png';
    }

    // Verify actual JPEG magic bytes: FF D8 FF
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'image/jpeg';
    }

    return null;
  }

  String _normalizedIdFilename(String rawName, String mime) {
    final trimmed = rawName.trim();
    final targetExt = mime == 'image/png' ? '.png' : '.jpg';
    if (trimmed.isEmpty) {
      return 'valid_id$targetExt';
    }
    final dotIndex = trimmed.lastIndexOf('.');
    final baseName = dotIndex > 0 ? trimmed.substring(0, dotIndex) : trimmed;
    final lower = trimmed.toLowerCase();
    if (mime == 'image/png' && lower.endsWith('.png')) {
      return trimmed;
    }
    if (mime == 'image/jpeg' &&
        (lower.endsWith('.jpg') || lower.endsWith('.jpeg'))) {
      return trimmed;
    }
    return '$baseName$targetExt';
  }

  String _formatFileSize(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }
    return '${(bytes / 1024).round()} KB';
  }

  void _rejectValidId(String message) {
    setState(() {
      _pickingId = false;
      _idError = message;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _pickValidId(ImageSource source) async {
    setState(() {
      _pickingId = true;
      _idError = null;
    });

    try {
      // Automatically resize and compress camera/gallery photos to a readable
      // size (~300 KB – 1 MB) before enforcing the 5 MB upload limit.
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: _idMaxDimension,
        maxHeight: _idMaxDimension,
        imageQuality: _idImageQuality,
      );

      if (!mounted) return;

      if (picked == null) {
        setState(() => _pickingId = false);
        return;
      }

      // Check file size before reading bytes into memory
      final fileSize = await picked.length();
      if (!mounted) return;

      if (fileSize <= 0) {
        _rejectValidId('Selected file is empty. Please choose a valid JPG or PNG image.');
        return;
      }

      if (fileSize > _maxIdBytes) {
        _rejectValidId(
          'File is too large (${_formatFileSize(fileSize)}). Maximum allowed size is 5 MB.',
        );
        return;
      }

      final bytes = await picked.readAsBytes();
      if (!mounted) return;

      if (bytes.length > _maxIdBytes) {
        _rejectValidId(
          'File is too large (${_formatFileSize(bytes.length)}). Maximum allowed size is 5 MB.',
        );
        return;
      }

      final mime = _detectAllowedMime(
        bytes,
        picked.name,
        reportedMime: picked.mimeType,
      );
      if (mime == null) {
        _rejectValidId(
          'Invalid file format. Only JPG and PNG images are allowed.',
        );
        return;
      }

      setState(() {
        _idImageBytes = bytes;
        _idFileName = _normalizedIdFilename(picked.name, mime);
        _idMimeType = mime;
        _idError = null;
        _pickingId = false;
      });
    } catch (_) {
      if (!mounted) return;
      _rejectValidId(
        source == ImageSource.camera
            ? 'Camera is unavailable on this device. Please choose a photo from your gallery.'
            : 'Unable to load the selected photo. Please try again.',
      );
    }
  }

  Future<void> _showIdSourceSheet() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Upload a valid ID',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _darkHeading,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'JPG or PNG · Maximum 5 MB',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 18),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: AppColors.border),
                ),
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _softBlue,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.camera_alt_outlined,
                    color: _primaryBlue,
                  ),
                ),
                title: Text(
                  'Take a photo',
                  style: TextStyle(
                    color: _darkHeading,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: const Text(
                  'Use your camera to capture your ID',
                  style: TextStyle(fontSize: 12),
                ),
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
              const SizedBox(height: 10),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: AppColors.border),
                ),
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _softBlue,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.photo_library_outlined,
                    color: _primaryBlue,
                  ),
                ),
                title: Text(
                  'Choose from gallery',
                  style: TextStyle(
                    color: _darkHeading,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: const Text(
                  'Select an existing JPG or PNG photo',
                  style: TextStyle(fontSize: 12),
                ),
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );

    if (source != null && mounted) {
      await _pickValidId(source);
    }
  }

  DateTime _maxEligibleBirthDate() {
    final now = DateTime.now();
    final targetYear = now.year - 18;
    // Safely handle Feb 29 on non-leap years (DateTime clamps overflow to Mar 1 otherwise)
    if (now.month == 2 && now.day == 29) {
      final isLeap =
          (targetYear % 4 == 0 && targetYear % 100 != 0) ||
          targetYear % 400 == 0;
      if (!isLeap) return DateTime(targetYear, 2, 28);
    }
    return DateTime(targetYear, now.month, now.day);
  }

  String _formatApiDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<void> _selectBirthDate() async {
    final maxDate = _maxEligibleBirthDate();

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? maxDate,
      firstDate: DateTime(1940),
      lastDate: maxDate,
    );

    if (selectedDate != null) {
      setState(() {
        _birthDate = selectedDate;
        _serverBirthdateError = null;
      });
    }
  }

  Future<void> _openPrivacyNotice() async {
    final accepted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const PrivacyConsentScreen(),
      ),
    );

    if (accepted == true && mounted) {
      setState(() {
        _privacyConsent = true;
      });
    }
  }

  Future<void> _register() async {
    HapticFeedback.lightImpact();
    setState(() => _showStepErrors = true);

    if (!_validateCurrentStep()) return;

    final controller = context.read<AuthController>();
    final composedName = StructuredName.compose(
      firstName: _firstNameController.text,
      middleName: _middleNameController.text,
      lastName: _lastNameController.text,
      nameExtension: _nameExtension,
    );
    final composedAddress = ZonesRepository.composeAddress(
      zoneName: _selectedZoneName ?? '',
      streetDetail: _addressDetailController.text,
    );

    if (widget.isResubmit) {
      final ok = await controller.resubmitRegistration({
        'name': composedName,
        'first_name': _firstNameController.text.trim(),
        'last_name': _lastNameController.text.trim(),
        if (_middleNameController.text.trim().isNotEmpty)
          'middle_name': _middleNameController.text.trim(),
        if (_nameExtension.trim().isNotEmpty)
          'name_extension': _nameExtension.trim(),
        'contact_number': _contactController.text.trim(),
        'address_area': composedAddress,
        'birthdate': _formatApiDate(_birthDate!),
        'is_resident': _livesInBarangay,
        'availability': 'available',
        if (_trainingController.text.trim().isNotEmpty)
          'training': _trainingController.text.trim(),
        'skills': _selectedSkills.toList(),
        if (_idImageBytes != null) ...{
          'valid_id_bytes': _idImageBytes!,
          'valid_id_filename': _idFileName ??
              (_idMimeType == 'image/png' ? 'valid_id.png' : 'valid_id.jpg'),
        },
        if (_selfieImageBytes != null) ...{
          'selfie_bytes': _selfieImageBytes!,
          'selfie_filename': _selfieFileName ??
              (_selfieMimeType == 'image/png' ? 'selfie.png' : 'selfie.jpg'),
        },
      });

      if (!mounted) return;

      if (!ok || controller.error != null) {
        final validIdErrors = controller.fieldErrors['valid_id'];
        final birthdateErrors = controller.fieldErrors['birthdate'];

        if (validIdErrors != null && validIdErrors.isNotEmpty) {
          setState(() {
            _idError = validIdErrors.first;
            _currentStep = 1;
            _showStepErrors = true;
          });
        } else if (birthdateErrors != null && birthdateErrors.isNotEmpty) {
          setState(() {
            _serverBirthdateError = birthdateErrors.first;
            _currentStep = 2;
            _showStepErrors = true;
          });
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              controller.error ?? 'Unable to resubmit registration.',
            ),
          ),
        );
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Registration resubmitted. Waiting for admin approval.'),
        ),
      );
      Navigator.popUntil(context, (route) => route.isFirst);
      return;
    }

    await controller.register({
      'name': composedName,
      'first_name': _firstNameController.text.trim(),
      'last_name': _lastNameController.text.trim(),
      if (_middleNameController.text.trim().isNotEmpty)
        'middle_name': _middleNameController.text.trim(),
      if (_nameExtension.trim().isNotEmpty)
        'name_extension': _nameExtension.trim(),
      'email': _emailController.text.trim(),
      'password': _passwordController.text,
      'password_confirmation': _confirmPasswordController.text,
      'contact_number': _contactController.text.trim(),
      'address_area': composedAddress,
      'birthdate': _formatApiDate(_birthDate!),
      'is_resident': _livesInBarangay,
      'availability': 'available',
      if (_trainingController.text.trim().isNotEmpty)
        'training': _trainingController.text.trim(),
      'skills': _selectedSkills.toList(),
      'consent': _privacyConsent,
      'policy_version': '1.1',
      if (_googleIdToken != null && _googleIdToken!.isNotEmpty)
        'google_id_token': _googleIdToken!,
      if (_idImageBytes != null) ...{
        'valid_id_bytes': _idImageBytes!,
        'valid_id_filename': _idFileName ??
            (_idMimeType == 'image/png' ? 'valid_id.png' : 'valid_id.jpg'),
      },
      if (_selfieImageBytes != null) ...{
        'selfie_bytes': _selfieImageBytes!,
        'selfie_filename': _selfieFileName ??
            (_selfieMimeType == 'image/png' ? 'selfie.png' : 'selfie.jpg'),
      },
    });

    if (!mounted) return;

    if (controller.error != null) {
      final emailErrors = controller.fieldErrors['email'];
      final birthdateErrors = controller.fieldErrors['birthdate'];

      if (emailErrors != null && emailErrors.isNotEmpty) {
        setState(() {
          _serverEmailError = emailErrors.first;
          _currentStep = 0;
          _showStepErrors = true;
        });
      } else if (birthdateErrors != null && birthdateErrors.isNotEmpty) {
        setState(() {
          _serverBirthdateError = birthdateErrors.first;
          _currentStep = 2;
          _showStepErrors = true;
        });
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(controller.error!)),
      );
      return;
    }

    Navigator.popUntil(context, (route) => route.isFirst);
  }

  String _formatBirthDate(DateTime date) {
    final now = DateTime.now();
    var age = now.year - date.year;
    if (now.month < date.month ||
        (now.month == date.month && now.day < date.day)) {
      age--;
    }
    final formatted = MaterialLocalizations.of(context).formatMediumDate(date);
    return '$formatted  ·  $age yrs old';
  }

  @override
  void dispose() {
    _emailFocusNode.removeListener(_onEmailFocusChanged);
    _emailFocusNode.dispose();
    _lastNameController.dispose();
    _firstNameController.dispose();
    _middleNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _contactController.dispose();
    _addressDetailController.dispose();
    _trainingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authController = context.watch<AuthController>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Form(
          key: _formKey,
          autovalidateMode: _showStepErrors
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.onUnfocus,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildTopBar(),
                    const SizedBox(height: 16),
                    _buildProgressIndicator(),
                    const SizedBox(height: 12),
                    _buildStepNavRow(),
                    const SizedBox(height: 18),

                    if (_currentStep == 0) _buildStepOne(authController),
                    if (_currentStep == 1) _buildStepTwoValidId(authController),
                    if (_currentStep == 2)
                      _buildStepThreeProfile(authController),
                    if (_currentStep == 3)
                      _buildStepFourAvailability(authController),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------- SHARED HEADER ----------

  Widget _buildTopBar() {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.asset(
            _logoAsset,
            width: 36,
            height: 36,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: const Color(0xFF003B36),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.volunteer_activism,
                size: 20,
                color: AppColors.accentOrange,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          'E-Sagip',
          style: TextStyle(
            color: AppColors.isDark ? Colors.white : _brandBlue,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildProgressIndicator() {
    return Row(
      children: List.generate(_totalSteps, (index) {
        return Expanded(
          child: Container(
            height: 4,
            margin: EdgeInsets.only(right: index == _totalSteps - 1 ? 0 : 8),
            decoration: BoxDecoration(
              color: index <= _currentStep
                  ? _buttonBlue
                  : AppColors.softBlueBorder,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildStepNavRow() {
    return Row(
      children: [
        InkWell(
          onTap: _previousStep,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.arrow_back,
                  size: 16,
                  color: AppColors.secondaryText,
                ),
                const SizedBox(width: 6),
                Text(
                  _currentStep == 0 && !widget.isResubmit
                      ? 'Back to login'
                      : 'Back',
                  style: TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        const Spacer(),
        Text(
          'Step ${_currentStep + 1} of $_totalSteps',
          style: TextStyle(
            color: AppColors.secondaryText,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // ---------- STEP 1: ACCOUNT ----------

  Widget _buildStepOne(AuthController authController) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: _buildIconBadge(
            icon: Icons.person_outline_rounded,
            badgeIcon: Icons.check_rounded,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          widget.isResubmit ? 'EDIT & RESUBMIT' : 'JOIN THE COMMUNITY',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _buttonBlue,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          widget.isResubmit ? 'Update your registration' : 'Create your account',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.primaryText,
            fontSize: 25,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          widget.isResubmit
              ? 'Review and update your registration details below, then resubmit for admin approval.'
              : 'Tell us a little about yourself to begin your volunteer journey in Santolan.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.secondaryText,
            fontSize: 12,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 22),

        _buildFormCard(
          children: [
            if (!widget.isResubmit) ...[
              if (_googleIdToken != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.softGreenBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.softGreenBorder),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.verified_rounded,
                        size: 18,
                        color: Color(0xFF15803D),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Verified Gmail pre-filled (${_emailController.text.trim()})',
                          style: TextStyle(
                            color: AppColors.softGreenText,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _googleIdToken = null;
                            _lastVerifiedAvailableEmail = null;
                          });
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.softGreenText,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'Clear',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ] else ...[
                GoogleSignInButton(
                  loading: _googleLoading,
                  onPressed:
                      authController.loading ? null : _continueWithGoogle,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: Divider(color: AppColors.border)),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        'or register with email',
                        style: TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 10.5,
                        ),
                      ),
                    ),
                    Expanded(child: Divider(color: AppColors.border)),
                  ],
                ),
                const SizedBox(height: 14),
              ],
            ],
            _fieldLabel('Last name'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _lastNameController,
              keyboardType: TextInputType.name,
              textCapitalization: TextCapitalization.words,
              maxLength: 80,
              inputFormatters: [
                FilteringTextInputFormatter.allow(
                  RegExp(r'[A-Za-zÀ-ÖØ-öø-ÿÑñ ]'),
                ),
                const NameCapitalizationFormatter(),
              ],
              decoration: _inputDecoration(
                hint: 'e.g. Dela Cruz',
                icon: Icons.person_outline_rounded,
              ).copyWith(counterText: ''),
              validator: (value) {
                final trimmed = value?.trim() ?? '';
                if (trimmed.isEmpty) {
                  return 'Last name is required.';
                }
                if (trimmed.length < 2) {
                  return 'Please enter a valid last name.';
                }
                if (!RegExp(r'^[A-Za-zÀ-ÖØ-öø-ÿÑñ ]+$').hasMatch(trimmed)) {
                  return 'Last name must contain letters only.';
                }
                if (!RegExp(r'^[A-Za-zÀ-ÖØ-öø-ÿÑñ ]+$').hasMatch(trimmed)) {
                  return 'Full name must contain letters only.';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),

            _fieldLabel('First name'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _firstNameController,
              keyboardType: TextInputType.name,
              textCapitalization: TextCapitalization.words,
              maxLength: 80,
              inputFormatters: [
                FilteringTextInputFormatter.allow(
                  RegExp(r'[A-Za-zÀ-ÖØ-öø-ÿÑñ ]'),
                ),
                const NameCapitalizationFormatter(),
              ],
              decoration: _inputDecoration(
                hint: 'e.g. Juan',
                icon: Icons.badge_outlined,
              ).copyWith(counterText: ''),
              validator: (value) {
                final trimmed = value?.trim() ?? '';
                if (trimmed.isEmpty) {
                  return 'First name is required.';
                }
                if (trimmed.length < 2) {
                  return 'Please enter a valid first name.';
                }
                if (!RegExp(r'^[A-Za-zÀ-ÖØ-öø-ÿÑñ ]+$').hasMatch(trimmed)) {
                  return 'First name must contain letters only.';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _fieldLabel('Middle name (optional)'),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _middleNameController,
                        keyboardType: TextInputType.name,
                        textCapitalization: TextCapitalization.words,
                        maxLength: 80,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[A-Za-zÀ-ÖØ-öø-ÿÑñ ]'),
                          ),
                          const NameCapitalizationFormatter(),
                        ],
                        decoration: _inputDecoration(
                          hint: 'Optional',
                        ).copyWith(counterText: ''),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _fieldLabel('Ext. (optional)'),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue:
                            StructuredName.extensions.contains(_nameExtension)
                                ? _nameExtension
                                : '',
                        decoration: _inputDecoration(hint: 'None'),
                        items: StructuredName.extensions
                            .map(
                              (ext) => DropdownMenuItem(
                                value: ext,
                                child: Text(ext.isEmpty ? 'None' : ext),
                              ),
                            )
                            .toList(),
                        onChanged: (value) =>
                            setState(() => _nameExtension = value ?? ''),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            _fieldLabel('Email address'),
            const SizedBox(height: 6),
            TextFormField(
              key: _emailFieldKey,
              controller: _emailController,
              focusNode: _emailFocusNode,
              readOnly: widget.isResubmit || _googleIdToken != null,
              enabled: !widget.isResubmit && _googleIdToken == null,
              keyboardType: TextInputType.emailAddress,
              onChanged: (_) {
                if (_serverEmailError != null ||
                    _lastVerifiedAvailableEmail != null) {
                  setState(() {
                    _serverEmailError = null;
                    _lastVerifiedAvailableEmail = null;
                  });
                }
              },
              decoration: _inputDecoration(
                hint: 'Enter your email',
                icon: Icons.mail_outline_rounded,
              ).copyWith(
                errorText: widget.isResubmit ? null : _serverEmailError,
                helperText: widget.isResubmit
                    ? 'Your account email cannot be changed during resubmission.'
                    : _googleIdToken != null
                        ? 'Pre-filled from your verified Google account.'
                        : null,
                helperStyle: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 10.5,
                ),
              ),
              validator: (value) {
                if (widget.isResubmit) return null;
                if (_serverEmailError != null) {
                  return _serverEmailError;
                }
                if (value == null || value.trim().isEmpty) {
                  return 'Email is required.';
                }
                final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
                if (!emailRegex.hasMatch(value.trim())) {
                  return 'Enter a valid email address.';
                }
                return null;
              },
            ),
            if (!widget.isResubmit) ...[
              const SizedBox(height: 14),

              _fieldLabel('Password'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: _inputDecoration(
                  hint: 'Create a password',
                  icon: Icons.vpn_key_outlined,
                ).copyWith(
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 19,
                      color: _mutedIcon,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
                validator: (value) => PasswordPolicy.validate(value),
              ),
              PasswordStrengthMeter(controller: _passwordController),
              const SizedBox(height: 14),

              _fieldLabel('Confirm password'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _confirmPasswordController,
                obscureText: _obscureConfirmPassword,
                decoration: _inputDecoration(
                  hint: 'Re-enter your password',
                  icon: Icons.lock_outline_rounded,
                ).copyWith(
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureConfirmPassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 19,
                      color: _mutedIcon,
                    ),
                    onPressed: () => setState(
                      () => _obscureConfirmPassword = !_obscureConfirmPassword,
                    ),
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
              const SizedBox(height: 14),

              // Privacy consent row
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: _openPrivacyNotice,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 22,
                        height: 22,
                        child: Checkbox(
                          value: _privacyConsent,
                          activeColor: _primaryBlue,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                          onChanged: (value) {
                            if (value == true) {
                              _openPrivacyNotice();
                            } else {
                              setState(() => _privacyConsent = false);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            style: TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 11.5,
                              height: 1.35,
                            ),
                            children: [
                              TextSpan(text: 'I agree to the '),
                              TextSpan(
                                text: 'Terms of Service and Privacy Policy',
                                style: TextStyle(
                                  color: _primaryBlue,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              TextSpan(text: '.'),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (_showStepErrors && !_privacyConsent)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text(
                    'Please review and accept the privacy notice to continue.',
                    style: TextStyle(color: AppColors.error, fontSize: 11),
                  ),
                ),
            ],

            const SizedBox(height: 18),

            _buildPrimaryButton(
              label: 'Continue',
              loading: _checkingEmail,
              onPressed: (authController.loading || _checkingEmail)
                  ? null
                  : _continueStep,
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Security footer banner
        _buildProtectionCard(
          title: 'Your information is secure',
          body: 'Personal details are protected by Barangay Santolan DRRMO.',
        ),
      ],
    );
  }

  // ---------- STEP 2: IDENTITY VERIFICATION (VALID ID) ----------

  Widget _buildStepTwoValidId(AuthController authController) {
    final hasId = _idImageBytes != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: _buildIconBadge(
            icon: Icons.description_outlined,
            badgeIcon: Icons.verified_user_outlined,
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'IDENTITY VERIFICATION',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _buttonBlue,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Upload a valid ID',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.primaryText,
            fontSize: 25,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'We use your ID to confirm your identity and verify that you meet the volunteer age requirement.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.secondaryText,
            fontSize: 12,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 22),

        if (widget.isResubmit && !hasId) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
            decoration: BoxDecoration(
              color: _softBlue,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.softBlueBorder),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: _primaryBlue,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Your previously uploaded ID is still on file. Upload a new JPG/PNG photo only if you need to replace it, or tap Continue to keep it.',
                    style: TextStyle(
                      color: _brandBlue,
                      fontSize: 11.5,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        // Empty dropzone OR Filled preview card
        if (!hasId) _buildIdUploadDropzone() else _buildIdPreviewCard(),

        if (_idError != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.softRedBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.softRedBorder),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 18,
                  color: Color(0xFFDC2626),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _idError!,
                    style: TextStyle(
                      color: AppColors.softRedText,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 14),

        // Live front-camera Selfie section
        _buildSelfieSection(),
        const SizedBox(height: 14),

        // Accepted IDs card
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Accepted IDs',
                style: TextStyle(
                  color: AppColors.primaryText,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 4),
              Text(
                "National ID, passport, driver's license, school ID, or any government-issued ID.",
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 11.5,
                  height: 1.4,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'JPG or PNG · Maximum 5 MB',
                style: TextStyle(
                  color: _primaryBlue,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Your ID is protected banner
        _buildProtectionCard(
          title: 'Your ID is protected',
          body:
              'It will only be reviewed by authorized Barangay Santolan personnel for verification.',
        ),
        const SizedBox(height: 20),

        _buildPrimaryButton(
          label: 'Continue',
          onPressed: (((!hasId || _selfieImageBytes == null) &&
                      !widget.isResubmit) ||
                  authController.loading)
              ? null
              : _continueStep,
        ),
      ],
    );
  }

  Widget _buildSelfieSection() {
    final hasSelfie = _selfieImageBytes != null;
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: (_showStepErrors && !hasSelfie && !widget.isResubmit) ||
                  _selfieError != null
              ? AppColors.error
              : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.softBlueBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.face_retouching_natural_rounded,
                  size: 20,
                  color: AppColors.softBlueFg,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.isResubmit
                          ? 'Live selfie (optional if already on file)'
                          : 'Live front-camera selfie',
                      style: TextStyle(
                        color: AppColors.darkHeading,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Admins compare your selfie side-by-side with your Valid ID.',
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (hasSelfie) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.memory(
                _selfieImageBytes!,
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.softBlueFg,
                      side: BorderSide(color: AppColors.softBlueBorder),
                      minimumSize: const Size(44, 44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _pickingSelfie ? null : _pickSelfie,
                    icon: const Icon(Icons.camera_front_rounded, size: 18),
                    label: const Text(
                      'Retake selfie',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Remove selfie',
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  onPressed: () => setState(() {
                    _selfieImageBytes = null;
                    _selfieFileName = null;
                    _selfieMimeType = null;
                  }),
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.softRedText,
                  ),
                ),
              ],
            ),
          ] else ...[
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                backgroundColor: AppColors.softBlueBg,
                foregroundColor: AppColors.softBlueFg,
                side: BorderSide(color: AppColors.softBlueBorder),
                minimumSize: const Size(double.infinity, 46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _pickingSelfie ? null : _pickSelfie,
              icon: _pickingSelfie
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.camera_front_rounded, size: 19),
              label: Text(
                _pickingSelfie ? 'Opening camera...' : 'Take live selfie',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
          if (_selfieError != null) ...[
            const SizedBox(height: 8),
            Text(
              _selfieError!,
              style: TextStyle(
                color: AppColors.softRedText,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ] else if (_showStepErrors && !hasSelfie && !widget.isResubmit) ...[
            const SizedBox(height: 8),
            Text(
              'A live selfie is required for identity verification.',
              style: TextStyle(
                color: AppColors.softRedText,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildIdUploadDropzone() {
    return CustomPaint(
      painter: _DashedRoundedBorderPainter(
        color: const Color(0xFF93C5FD),
        radius: 20,
      ),
      child: Material(
        color: const Color(0xFFF8FBFF),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: _pickingId ? null : _showIdSourceSheet,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
            child: Column(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: _badgeBlue,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(
                    Icons.camera_alt_outlined,
                    size: 26,
                    color: _primaryBlue,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Take a photo or upload an ID',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _darkHeading,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Make sure your name, photo, and birth date are clear.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.surface,
                    foregroundColor: _primaryBlue,
                    side: BorderSide(color: AppColors.border),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 11,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _pickingId ? null : _showIdSourceSheet,
                  icon: _pickingId
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.file_upload_outlined, size: 18),
                  label: Text(
                    _pickingId ? 'Loading...' : 'Choose photo',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIdPreviewCard() {
    final fileName = _idFileName ?? 'valid_id.jpg';
    final formatLabel = _idMimeType == 'image/png' ? 'PNG' : 'JPG';
    final sizeLabel = _formatFileSize(_idImageBytes!.length);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Image preview with "Photo ready" pill
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(19),
            ),
            child: Stack(
              children: [
                Image.memory(
                  _idImageBytes!,
                  height: 196,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.softGreenBg.withValues(alpha: 0.95),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: AppColors.softGreenBorder),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_circle_outline_rounded,
                          size: 15,
                          color: Color(0xFF15803D),
                        ),
                        SizedBox(width: 5),
                        Text(
                          'Photo ready',
                          style: TextStyle(
                            color: Color(0xFF15803D),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // File info + remove button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _darkHeading,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$formatLabel · $sizeLabel · Ready for verification',
                        style: TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Tooltip(
                  message: 'Remove photo',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      setState(() {
                        _idImageBytes = null;
                        _idFileName = null;
                        _idMimeType = null;
                        _idError = null;
                      });
                    },
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.softRedBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.softRedBorder),
                      ),
                      child: const Icon(
                        Icons.delete_outline_rounded,
                        size: 20,
                        color: Color(0xFFDC2626),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------- STEP 3: PROFILE & SKILLS ----------

  Widget _buildStepThreeProfile(AuthController authController) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'VOLUNTEER PROFILE & ELIGIBILITY',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _primaryBlue,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Tell us about yourself',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _darkHeading,
            fontSize: 25,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Confirm Santolan residency (18+) and select the skills you can offer during operations.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.secondaryText,
            fontSize: 12,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 20),

        _buildFormCard(
          children: [
            _fieldLabel('Contact number'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _contactController,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(11),
              ],
              decoration: _inputDecoration(
                hint: '09XXXXXXXXX (11 digits)',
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

            _fieldLabel('Barangay Santolan zone / sitio'),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: _zones.any((z) => z.name == _selectedZoneName)
                  ? _selectedZoneName
                  : null,
              isExpanded: true,
              decoration: _inputDecoration(
                hint: _loadingZones
                    ? 'Loading Barangay Santolan zones...'
                    : 'Select your zone / sitio',
              ),
              items: _zones
                  .map(
                    (zone) => DropdownMenuItem<String>(
                      value: zone.name,
                      child: Text(
                        zone.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _selectedZoneName = value),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please select your Barangay Santolan zone.';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),

            _fieldLabel('Street / house number (optional)'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _addressDetailController,
              maxLength: 120,
              decoration: _inputDecoration(
                hint: 'e.g. Blk 4 Lot 12, Sgt. de Leon St.',
              ).copyWith(counterText: ''),
            ),
            const SizedBox(height: 14),

            _fieldLabel('Birthdate (18+ required)'),
            const SizedBox(height: 6),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _selectBirthDate,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 15,
                ),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: (_showStepErrors && _birthDate == null) ||
                            _serverBirthdateError != null
                        ? AppColors.error
                        : AppColors.border,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _birthDate == null
                            ? 'Select your birth date'
                            : _formatBirthDate(_birthDate!),
                        style: TextStyle(
                          color: _birthDate == null
                              ? _mutedIcon
                              : AppColors.primaryText,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 18,
                      color: _mutedIcon,
                    ),
                  ],
                ),
              ),
            ),
            if (_serverBirthdateError != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  _serverBirthdateError!,
                  style: const TextStyle(color: AppColors.error, fontSize: 11),
                ),
              )
            else if (_showStepErrors && _birthDate == null)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'Select your birth date. You must be 18 or older.',
                  style: TextStyle(color: AppColors.error, fontSize: 11),
                ),
              ),
            const SizedBox(height: 14),

            _fieldLabel('Relevant training (optional)'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _trainingController,
              decoration: _inputDecoration(
                hint: 'e.g. Red Cross Basic First Aid (2025)',
              ),
            ),
            const SizedBox(height: 16),

            // Residency confirmation card
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () =>
                  setState(() => _livesInBarangay = !_livesInBarangay),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: _livesInBarangay ? _softBlue : AppColors.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _showStepErrors && !_livesInBarangay
                        ? AppColors.error
                        : _livesInBarangay
                            ? AppColors.softBlueBorder
                            : AppColors.border,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 22,
                      height: 22,
                      child: Checkbox(
                        value: _livesInBarangay,
                        activeColor: _primaryBlue,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                        onChanged: (v) =>
                            setState(() => _livesInBarangay = v ?? false),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'I confirm I am a resident of Barangay Santolan, Pasig City.',
                        style: TextStyle(
                          color: _livesInBarangay
                              ? _brandBlue
                              : AppColors.primaryText,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_showStepErrors && !_livesInBarangay)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'You must confirm Barangay Santolan residency.',
                  style: TextStyle(color: AppColors.error, fontSize: 11),
                ),
              ),
            const SizedBox(height: 16),

            _fieldLabel('Select your skills (optional)'),
            const SizedBox(height: 10),

            if (_loadingSkills)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: SkillChipsSkeleton(),
              )
            else if (_skillsError != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.cloud_off_outlined,
                          size: 16,
                          color: AppColors.secondaryText,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Skills list could not be loaded right now. Skills are optional — you can continue registering and add them later in your profile.',
                            style: TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 11.5,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () {
                        setState(() {
                          _loadingSkills = true;
                          _skillsError = null;
                        });
                        _loadSkills();
                      },
                      icon: const Icon(Icons.refresh_rounded, size: 15),
                      label: const Text(
                        'Retry loading skills',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              ..._skillCategories.entries.map((entry) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_skillCategories.length > 1) ...[
                        Text(
                          entry.key,
                          style: TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                      ],
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: entry.value.map((skill) {
                          final selected = _selectedSkills.contains(skill.id);
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                if (selected) {
                                  _selectedSkills.remove(skill.id);
                                } else {
                                  _selectedSkills.add(skill.id);
                                }
                              });
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? _primaryBlue
                                    : AppColors.background,
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(
                                  color: selected
                                      ? _primaryBlue
                                      : AppColors.border,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (selected) ...[
                                    const Icon(
                                      Icons.check_rounded,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 5),
                                  ],
                                  Text(
                                    skill.name,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: selected
                                          ? Colors.white
                                          : const Color(0xFF475569),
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
              }),

            const SizedBox(height: 12),

            _buildPrimaryButton(
              label: 'Continue',
              loading: _checkingEmail,
              onPressed: (authController.loading || _checkingEmail)
                  ? null
                  : _continueStep,
            ),
          ],
        ),
      ],
    );
  }

  // ---------- STEP 4: AVAILABILITY ----------

  Widget _buildStepFourAvailability(AuthController authController) {
    final options = [
      (
        value: 'anytime',
        title: 'Anytime',
        subtitle: 'I can respond on short notice',
      ),
      (
        value: 'weekdays',
        title: 'Weekdays',
        subtitle: 'Monday to Friday',
      ),
      (
        value: 'weekends',
        title: 'Weekends',
        subtitle: 'Saturday and Sunday',
      ),
      (
        value: 'emergency_only',
        title: 'Emergency only',
        subtitle: 'Notify me for urgent operations',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: _buildIconBadge(
            icon: Icons.calendar_today_rounded,
            badgeIcon: Icons.check_rounded,
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'ONE LAST STEP',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _primaryBlue,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'When can you volunteer?',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _darkHeading,
            fontSize: 24,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Choose your usual availability. You can change this anytime from your profile.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.secondaryText,
            fontSize: 12,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 22),

        ...options.map((opt) {
          final selected = _availability == opt.value;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => setState(() => _availability = opt.value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: selected ? _softBlue : AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: selected ? _primaryBlue : AppColors.border,
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            opt.title,
                            style: TextStyle(
                              color: _darkHeading,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            opt.subtitle,
                            style: TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected ? _primaryBlue : Colors.transparent,
                        border: Border.all(
                          color: selected
                              ? _primaryBlue
                              : const Color(0xFFCBD5E1),
                          width: 1.5,
                        ),
                      ),
                      child: selected
                          ? const Icon(
                              Icons.check_rounded,
                              size: 15,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          );
        }),

        const SizedBox(height: 14),

        _buildPrimaryButton(
          label: widget.isResubmit ? 'Resubmit registration' : 'Finish setup',
          loading: authController.loading,
          onPressed: authController.loading ? null : _register,
        ),
      ],
    );
  }

  // ---------- UI HELPERS ----------

  Widget _buildIconBadge({
    required IconData icon,
    IconData? badgeIcon,
  }) {
    return SizedBox(
      width: 68,
      height: 68,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: _badgeBlue,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(icon, size: 30, color: _primaryBlue),
          ),
          if (badgeIcon != null)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: AppColors.success,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: Icon(
                  badgeIcon,
                  size: 13,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildProtectionCard({
    required String title,
    required String body,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: AppColors.elevatedSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.lock_outline_rounded,
              size: 18,
              color: _buttonBlue,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: AppColors.primaryText,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 10.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormCard({required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  Widget _buildPrimaryButton({
    required String label,
    required VoidCallback? onPressed,
    bool loading = false,
  }) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: onPressed != null
            ? [
                BoxShadow(
                  color: _buttonBlue.withValues(alpha: 0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ]
            : null,
      ),
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: _buttonBlue,
          disabledBackgroundColor: const Color(0xFFCBD5E1),
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        onPressed: onPressed,
        child: loading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.arrow_forward, size: 17),
                ],
              ),
      ),
    );
  }

  Widget _fieldLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        color: AppColors.primaryText,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    IconData? icon,
  }) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: color),
        );

    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: _mutedIcon, fontSize: 13),
      prefixIcon:
          icon != null ? Icon(icon, size: 19, color: _mutedIcon) : null,
      filled: true,
      fillColor: AppColors.background,
      contentPadding: EdgeInsets.symmetric(
        horizontal: icon != null ? 12 : 14,
        vertical: 14,
      ),
      border: border(AppColors.border),
      enabledBorder: border(AppColors.border),
      focusedBorder: border(_primaryBlue),
      errorBorder: border(AppColors.error),
      focusedErrorBorder: border(AppColors.error),
    );
  }
}

class _DashedRoundedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;

  const _DashedRoundedBorderPainter({
    required this.color,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0.7, 0.7, size.width - 1.4, size.height - 1.4),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    const dashWidth = 6.0;
    const dashSpace = 4.0;
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final end = (distance + dashWidth).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedBorderPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}
