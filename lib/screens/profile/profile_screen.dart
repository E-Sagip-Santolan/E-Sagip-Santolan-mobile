import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/attendance_controller.dart';
import '../../data/auth_controller.dart';
import '../../data/community_controller.dart';
import '../../data/guide_controller.dart';
import '../../data/operations_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/google_sign_in_button.dart';
import '../../widgets/skeleton_loader.dart';
import '../attendance/attendance_screen.dart';
import '../attendance/participation_history_screen.dart';
import '../auth/change_password_screen.dart';
import '../auth/logout_all_devices_screen.dart';
import '../auth/privacy_consent_screen.dart';
import '../auth/verify_email_screen.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const _primaryBlue = Color(0xFF2563EB);
  static const _darkHeading = Color(0xFF0F172A);
  static const _mutedIcon = Color(0xFF94A3B8);

  bool _isInitialProfileLoading = false;
  bool _linkingGoogle = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _ensureFullProfileLoaded();
    });
  }

  bool _hasProfileDetails(Map<String, dynamic>? user) {
    if (user == null) return false;
    final contact = (user['contact_number'] ?? user['phone'])?.toString() ?? '';
    final address =
        (user['address_area'] ?? user['address'])?.toString() ?? '';
    final birthDate =
        (user['birthdate'] ?? user['birth_date'])?.toString() ?? '';
    return contact.isNotEmpty || address.isNotEmpty || birthDate.isNotEmpty;
  }

  Future<void> _ensureFullProfileLoaded() async {
    final controller = context.read<AuthController>();
    final attendance = context.read<AttendanceController>();
    if (attendance.records.isEmpty && !attendance.isLoading) {
      attendance.loadHistory();
    }
    if (!_hasProfileDetails(controller.user) && !controller.loading) {
      setState(() => _isInitialProfileLoading = true);
      await controller.loadUser();
      if (mounted) {
        setState(() => _isInitialProfileLoading = false);
      }
    }
  }

  Future<void> _refreshProfile() async {
    await Future.wait([
      context.read<AuthController>().loadUser(),
      context.read<AttendanceController>().loadHistory(),
    ]);
  }

  String _initials(String fullName) {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'V';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String _skillName(dynamic skill) {
    if (skill is Map) {
      return skill['name']?.toString() ?? '';
    }
    return skill.toString();
  }

  Future<void> _toggleAvailability(
    BuildContext context,
    AuthController controller,
    bool makeAvailable,
  ) async {
    await controller.updateProfile({
      'availability': makeAvailable ? 'available' : 'unavailable',
    });

    if (!context.mounted) return;

    if (controller.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(controller.error!)),
      );
    }
  }

  void _openEditProfile(BuildContext context) {
    HapticFeedback.lightImpact();
    EditProfileScreen.showModal(context);
  }

  Future<void> _openVerifyEmail(BuildContext context) async {
    HapticFeedback.lightImpact();
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const VerifyEmailScreen(),
      ),
    );
  }

  Future<void> _linkGoogleAccount(BuildContext context) async {
    setState(() => _linkingGoogle = true);
    final auth = context.read<AuthController>();
    final message = await auth.linkGoogleAccount();
    if (!mounted) return;
    setState(() => _linkingGoogle = false);

    if (message != null) {
      ScaffoldMessenger.of(this.context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } else if (auth.error != null) {
      ScaffoldMessenger.of(this.context).showSnackBar(
        SnackBar(content: Text(auth.error!)),
      );
    }
  }

  Future<void> _showDeactivateAccountDialog(BuildContext context) async {
    final passwordController = TextEditingController();
    var obscurePassword = true;
    var submitting = false;
    String? inlineError;

    final resultMessage = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          return Dialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: const Icon(
                          Icons.person_off_outlined,
                          size: 24,
                          color: Color(0xFFDC2626),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Deactivate account?',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _darkHeading,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Deactivating your account cancels any future operation sign-ups and signs you out immediately. You have 60 days to request recovery from Barangay Santolan BDRRMC before personal data is permanently anonymized under RA 10173.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 12,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: passwordController,
                      obscureText: obscurePassword,
                      enabled: !submitting,
                      onChanged: (_) {
                        if (inlineError != null) {
                          setDialogState(() => inlineError = null);
                        }
                      },
                      decoration: InputDecoration(
                        labelText: 'Confirm current password',
                        hintText: 'Enter your password',
                        errorText: inlineError,
                        filled: true,
                        fillColor: AppColors.background,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        suffixIcon: IconButton(
                          icon: Icon(
                            obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 19,
                            color: _mutedIcon,
                          ),
                          onPressed: () => setDialogState(
                            () => obscurePassword = !obscurePassword,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: submitting
                                ? null
                                : () => Navigator.pop(dialogContext),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.secondaryText,
                              side: const BorderSide(color: AppColors.border),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              'Cancel',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: submitting
                                ? null
                                : () async {
                                    final pwd = passwordController.text;
                                    if (pwd.isEmpty) {
                                      setDialogState(() {
                                        inlineError =
                                            'Please enter your password to confirm.';
                                      });
                                      return;
                                    }

                                    setDialogState(() {
                                      submitting = true;
                                      inlineError = null;
                                    });

                                    final auth = context.read<AuthController>();
                                    final response =
                                        await auth.deactivateAccount(pwd);

                                    if (!dialogContext.mounted) return;

                                    if (response == null) {
                                      setDialogState(() {
                                        submitting = false;
                                        inlineError = auth.error ??
                                            'Unable to deactivate account. Please try again.';
                                      });
                                      return;
                                    }

                                    final msg = response['message']
                                            ?.toString()
                                            .trim() ??
                                        'Account deactivated. You have 60 days to request recovery from BDRRMC.';
                                    Navigator.pop(dialogContext, msg);
                                  },
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFFDC2626),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: submitting
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(
                                    'Deactivate',
                                    style:
                                        TextStyle(fontWeight: FontWeight.w700),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    passwordController.dispose();

    if (resultMessage != null && context.mounted) {
      context.read<OperationsController>().reset();
      context.read<AttendanceController>().reset();
      context.read<CommunityController>().reset();
      context.read<GuideController>().reset();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(resultMessage)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authController = context.watch<AuthController>();
    final attendanceController = context.watch<AttendanceController>();
    final user = authController.user ?? {};
    final confirmedOpsCount = attendanceController.records
        .where((r) => r['status'] == 'confirmed')
        .length;

    final name = user['name']?.toString() ?? 'Volunteer';
    final email = user['email']?.toString() ?? '';
    final userId = user['id']?.toString();
    final status = user['status']?.toString() ?? 'approved';
    final availability = user['availability']?.toString() ?? 'available';
    final isAvailable = availability == 'available';
    final contact = (user['contact_number'] ?? user['phone'])?.toString() ?? '';
    final address =
        (user['address_area'] ?? user['address'])?.toString() ?? '';
    final birthDate =
        (user['birthdate'] ?? user['birth_date'])?.toString() ?? '';
    final training = user['training']?.toString() ?? '';
    final rawSkills = user['skills'] is List ? user['skills'] as List : [];
    final skills = rawSkills
        .map(_skillName)
        .where((s) => s.trim().isNotEmpty)
        .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refreshProfile,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            children: [
            // Header
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
              child: const Row(
                children: [
                  Expanded(
                    child: Text(
                      'My Profile',
                      style: TextStyle(
                        color: _darkHeading,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            if ((_isInitialProfileLoading || authController.loading) &&
                !_hasProfileDetails(authController.user))
              const ProfileSkeleton()
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 92),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Volunteer identity row
                    Row(
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: 60,
                              height: 60,
                              decoration: const BoxDecoration(
                                color: Color(0xFFFEF3C7),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  _initials(name),
                                  style: const TextStyle(
                                    color: Color(0xFF78350F),
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              right: -2,
                              bottom: 0,
                              child: Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: _primaryBlue,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.background,
                                    width: 2,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.check_rounded,
                                  size: 13,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                style: const TextStyle(
                                  color: _darkHeading,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                userId != null
                                    ? 'Community Volunteer · ID $userId'
                                    : 'Community Volunteer',
                                style: const TextStyle(
                                  color: AppColors.secondaryText,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.verified_user_outlined,
                                        size: 14,
                                        color: _primaryBlue,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        status == 'approved'
                                            ? 'Verified volunteer'
                                            : 'Status: $status',
                                        style: const TextStyle(
                                          color: _primaryBlue,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (authController.isEmailVerified)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFECFDF5),
                                        borderRadius: BorderRadius.circular(99),
                                        border: Border.all(
                                          color: const Color(0xFF86EFAC),
                                        ),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.verified_rounded,
                                            size: 12,
                                            color: Color(0xFF15803D),
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            'Verified',
                                            style: TextStyle(
                                              color: Color(0xFF166534),
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 18),

                  // Optional Verify Email banner (shown only when not yet verified)
                  if (!authController.isEmailVerified) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.mark_email_unread_outlined,
                              size: 19,
                              color: Color(0xFFB45309),
                            ),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Verify your email (Optional)',
                                  style: TextStyle(
                                    color: Color(0xFF92400E),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                const Text(
                                  'Confirm your email with a 6-digit code to add a Verified badge and make password recovery easier.',
                                  style: TextStyle(
                                    color: Color(0xFF92400E),
                                    fontSize: 11.5,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  height: 36,
                                  child: FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: const Color(0xFFD97706),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    onPressed: () => _openVerifyEmail(context),
                                    child: const Text(
                                      'Verify Email',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Availability toggle card
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isAvailable
                          ? const Color(0xFFECFDF5)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isAvailable
                            ? const Color(0xFFA7F3D0)
                            : AppColors.border,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: isAvailable
                                ? AppColors.success
                                : AppColors.secondaryText,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            isAvailable
                                ? 'Available to volunteer'
                                : availability == 'on_operation'
                                    ? 'Currently on operation'
                                    : 'Unavailable to volunteer',
                            style: const TextStyle(
                              color: _darkHeading,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Switch(
                          value: isAvailable,
                          activeThumbColor: Colors.white,
                          activeTrackColor: AppColors.success,
                          onChanged: authController.loading
                              ? null
                              : (val) => _toggleAvailability(
                                    context,
                                    authController,
                                    val,
                                  ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Summary stats card
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                attendanceController.totalHours
                                    .toStringAsFixed(2),
                                style: const TextStyle(
                                  color: _darkHeading,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 3),
                              const Text(
                                'Total hours',
                                style: TextStyle(
                                  color: AppColors.secondaryText,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 34,
                          color: AppColors.border,
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                '$confirmedOpsCount',
                                style: const TextStyle(
                                  color: _darkHeading,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 3),
                              const Text(
                                'Operations',
                                style: TextStyle(
                                  color: AppColors.secondaryText,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Skills & certifications
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Skills & certifications',
                          style: TextStyle(
                            color: _darkHeading,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _openEditProfile(context),
                        style: TextButton.styleFrom(
                          foregroundColor: _primaryBlue,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        icon: Icon(
                          skills.isEmpty
                              ? Icons.add_rounded
                              : Icons.edit_outlined,
                          size: 15,
                        ),
                        label: Text(
                          skills.isEmpty ? 'Add skills' : 'Edit',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: skills.isEmpty
                        ? const Text(
                            'No skills added yet.',
                            style: TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 12.5,
                            ),
                          )
                        : Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: skills.map((skill) {
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEFF6FF),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.verified_outlined,
                                      size: 14,
                                      color: _primaryBlue,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      skill,
                                      style: const TextStyle(
                                        color: _primaryBlue,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                  ),
                  const SizedBox(height: 20),

                  // Account details card
                  const Text(
                    'Volunteer details',
                    style: TextStyle(
                      color: _darkHeading,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        _detailTile(
                          Icons.mail_outline_rounded,
                          'Email',
                          email,
                          trailing: authController.isEmailVerified
                              ? Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFECFDF5),
                                    borderRadius: BorderRadius.circular(99),
                                    border: Border.all(
                                      color: const Color(0xFF86EFAC),
                                    ),
                                  ),
                                  child: const Text(
                                    'Verified',
                                    style: TextStyle(
                                      color: Color(0xFF166534),
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                )
                              : TextButton(
                                  onPressed: () => _openVerifyEmail(context),
                                  style: TextButton.styleFrom(
                                    foregroundColor: _primaryBlue,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: const Text(
                                    'Verify',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                        ),
                        const Divider(height: 1, indent: 16, endIndent: 16, color: AppColors.border),
                        _detailTile(
                          Icons.phone_outlined,
                          'Contact Number',
                          contact,
                        ),
                        const Divider(height: 1, indent: 16, endIndent: 16, color: AppColors.border),
                        _detailTile(
                          Icons.location_on_outlined,
                          'Address / Area',
                          address,
                        ),
                        const Divider(height: 1, indent: 16, endIndent: 16, color: AppColors.border),
                        _detailTile(
                          Icons.calendar_today_outlined,
                          'Birth Date',
                          birthDate,
                        ),
                        if (training.isNotEmpty) ...[
                          const Divider(height: 1, indent: 16, endIndent: 16, color: AppColors.border),
                          _detailTile(
                            Icons.school_outlined,
                            'Training',
                            training,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Connected Google Account card (optional)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: authController.isGoogleLinked
                            ? const Color(0xFF86EFAC)
                            : AppColors.border,
                      ),
                    ),
                    child: authController.isGoogleLinked
                        ? const Row(
                            children: [
                              Icon(
                                Icons.check_circle_rounded,
                                size: 22,
                                color: Color(0xFF15803D),
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Google account linked',
                                      style: TextStyle(
                                        color: Color(0xFF166534),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'You can sign in quickly using Continue with Google.',
                                      style: TextStyle(
                                        color: AppColors.secondaryText,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Google Sign-In (Optional)',
                                style: TextStyle(
                                  color: _darkHeading,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Link your matching Gmail address for faster sign-in and instant email verification.',
                                style: TextStyle(
                                  color: AppColors.secondaryText,
                                  fontSize: 11.5,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 12),
                              GoogleSignInButton(
                                label: 'Continue with Google',
                                loading: _linkingGoogle,
                                onPressed: authController.loading
                                    ? null
                                    : () => _linkGoogleAccount(context),
                              ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 18),

                  // Settings & Privacy menu card
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        _menuTile(
                          icon: Icons.history_rounded,
                          label: 'Participation history',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    const ParticipationHistoryScreen(),
                              ),
                            );
                          },
                        ),
                        const Divider(height: 1, indent: 16, endIndent: 16, color: AppColors.border),
                        _menuTile(
                          icon: Icons.how_to_reg_outlined,
                          label: 'Attendance',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const AttendanceScreen(),
                              ),
                            );
                          },
                        ),
                        const Divider(height: 1, indent: 16, endIndent: 16, color: AppColors.border),
                        _menuTile(
                          icon: Icons.account_circle_outlined,
                          label: 'Personal Information',
                          onTap: () => _openEditProfile(context),
                        ),
                        const Divider(height: 1, indent: 16, endIndent: 16, color: AppColors.border),
                        _menuTile(
                          icon: Icons.vpn_key_outlined,
                          label: 'Change Password',
                          onTap: () {
                            HapticFeedback.lightImpact();
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ChangePasswordScreen(),
                              ),
                            );
                          },
                        ),
                        const Divider(height: 1, indent: 16, endIndent: 16, color: AppColors.border),
                        _menuTile(
                          icon: Icons.devices_other_rounded,
                          label: 'Log out all devices',
                          onTap: () {
                            HapticFeedback.lightImpact();
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const LogoutAllDevicesScreen(),
                              ),
                            );
                          },
                        ),
                        const Divider(height: 1, indent: 16, endIndent: 16, color: AppColors.border),
                        _menuTile(
                          icon: Icons.lock_outline_rounded,
                          label: 'Privacy & security',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    const PrivacyConsentScreen(viewOnly: true),
                              ),
                            );
                          },
                        ),
                        const Divider(height: 1, indent: 16, endIndent: 16, color: AppColors.border),
                        _menuTile(
                          icon: Icons.person_off_outlined,
                          label: 'Deactivate account',
                          color: const Color(0xFFDC2626),
                          onTap: () => _showDeactivateAccountDialog(context),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Log out button
                  SizedBox(
                    height: 48,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: const Color(0xFFFEF2F2),
                        foregroundColor: const Color(0xFFDC2626),
                        side: const BorderSide(color: Color(0xFFFECACA)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: authController.loading
                          ? null
                          : () async {
                              context.read<OperationsController>().reset();
                              context.read<AttendanceController>().reset();
                              context.read<CommunityController>().reset();
                              context.read<GuideController>().reset();
                              await context.read<AuthController>().logout();
                            },
                      icon: const Icon(Icons.logout_rounded, size: 19),
                      label: const Text(
                        'Log out',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          ),
        ),
      ),
    );
  }

  Widget _detailTile(
    IconData icon,
    String label,
    String value, {
    Widget? trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 19, color: _primaryBlue),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value.isEmpty ? 'Not provided' : value,
                  style: const TextStyle(
                    color: _darkHeading,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing,
          ],
        ],
      ),
    );
  }

  Widget _menuTile({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? color,
  }) {
    final tint = color ?? _darkHeading;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Row(
          children: [
            Icon(icon, size: 20, color: tint),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: tint,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: color ?? _mutedIcon),
          ],
        ),
      ),
    );
  }
}
