import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/api_exception.dart';
import '../../data/attendance_controller.dart';
import '../../data/auth_controller.dart';
import '../../data/volunteer_services_repository.dart';
import '../../theme/app_colors.dart';
import '../../widgets/skeleton_loader.dart';

class DigitalIdScreen extends StatefulWidget {
  final VolunteerServicesRepository? repository;

  const DigitalIdScreen({super.key, this.repository});

  @override
  State<DigitalIdScreen> createState() => _DigitalIdScreenState();
}

class _DigitalIdScreenState extends State<DigitalIdScreen> {
  static const _primaryBlue = Color(0xFF2563EB);

  late final VolunteerServicesRepository _repo;
  Map<String, dynamic>? _digitalId;
  List<Map<String, dynamic>> _certificates = [];
  bool _loading = true;
  bool _issuing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? VolunteerServicesRepository();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadData();
    });
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        _repo.fetchDigitalId(),
        _repo.fetchCertificates(),
      ]);
      if (!mounted) return;
      setState(() {
        _digitalId = results[0] as Map<String, dynamic>;
        _certificates = results[1] as List<Map<String, dynamic>>;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Unable to load Digital Volunteer ID. Pull down to retry.';
      });
    }
  }

  Future<void> _issueCertificate() async {
    if (_issuing) return;
    HapticFeedback.lightImpact();
    setState(() => _issuing = true);

    try {
      final result = await _repo.issueCertificate();
      if (!mounted) return;
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
      if (result.certificate.isNotEmpty) {
        _showCertificateDialog(result.certificate);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to issue certificate right now. Try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _issuing = false);
    }
  }

  Future<void> _openVerifyUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (!mounted) return;
      await Clipboard.setData(ClipboardData(text: url));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Verification link copied to clipboard.')),
      );
    }
  }

  String _formatDate(String? raw) {
    final dt = DateTime.tryParse(raw ?? '')?.toLocal();
    if (dt == null) return raw ?? '—';
    return MaterialLocalizations.of(context).formatMediumDate(dt);
  }

  void _showCertificateDialog(Map<String, dynamic> cert) {
    final code = cert['code']?.toString() ?? '';
    final name = cert['volunteer_name']?.toString() ??
        _digitalId?['name']?.toString() ??
        'Volunteer';
    final idNumber = cert['id_number']?.toString() ??
        _digitalId?['id_number']?.toString() ??
        '';
    final hours = cert['total_hours']?.toString() ?? '0.00';
    final opsCount = (cert['operations_count'] as num?)?.toInt() ?? 0;
    final issuedAt = _formatDate(cert['issued_at']?.toString());
    final verifyPath = cert['verify_path']?.toString() ?? '';
    final verifyUrl = VolunteerServicesRepository.buildVerificationUrl(
      verifyPath.isNotEmpty ? verifyPath : '/api/verify/certificates/$code',
    );

    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.softBlueBg,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: AppColors.softBlueBorder),
                ),
                child: Text(
                  'BARANGAY SANTOLAN BDRRMC',
                  style: TextStyle(
                    color: AppColors.softBlueFg,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Service-Hour E-Certificate',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.darkHeading,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'This certifies that $name ($idNumber) has rendered $hours confirmed volunteer hours across $opsCount ${opsCount == 1 ? 'operation' : 'operations'}.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 12,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 16),
              if (verifyUrl.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: QrImageView(
                    data: verifyUrl,
                    version: QrVersions.auto,
                    size: 168,
                    backgroundColor: Colors.white,
                  ),
                ),
              const SizedBox(height: 12),
              Text(
                'Verification Code: $code',
                style: TextStyle(
                  color: AppColors.darkHeading,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Issued $issuedAt · Signed with HMAC-SHA256',
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 16),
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
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: verifyUrl));
                        if (!dialogContext.mounted) return;
                        ScaffoldMessenger.of(dialogContext).showSnackBar(
                          const SnackBar(
                            content: Text('Verification link copied!'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text(
                        'Copy Link',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: _primaryBlue,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(44, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => _openVerifyUrl(verifyUrl),
                      icon: const Icon(Icons.open_in_new_rounded, size: 16),
                      label: const Text(
                        'Verify',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(
                    'Close',
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final authUser = context.watch<AuthController>().user ?? const {};
    AttendanceController? attendance;
    try {
      attendance = context.watch<AttendanceController>();
    } on ProviderNotFoundException {
      attendance = null;
    }

    final idData = _digitalId ?? const {};
    final idNumber = idData['id_number']?.toString() ??
        (authUser['id'] != null
            ? 'ESG-${authUser['id'].toString().padLeft(6, '0')}'
            : 'ESG-000000');
    final name = idData['name']?.toString() ??
        authUser['name']?.toString() ??
        'Volunteer';
    final status =
        idData['status']?.toString() ?? authUser['status']?.toString() ?? 'approved';
    final area = idData['address_area']?.toString() ??
        authUser['address_area']?.toString() ??
        'Barangay Santolan, Pasig City';
    final memberSince = _formatDate(
      idData['member_since']?.toString() ?? authUser['created_at']?.toString(),
    );
    final totalHours = (idData['total_hours'] as num?)?.toDouble() ??
        attendance?.totalHours ??
        0.0;
    final opsCount = (idData['operations_count'] as num?)?.toInt() ?? 0;
    final latestCode = idData['latest_certificate_code']?.toString();
    final verifyPath = idData['verify_path']?.toString();
    final verifyUrl = verifyPath != null && verifyPath.isNotEmpty
        ? VolunteerServicesRepository.buildVerificationUrl(verifyPath)
        : '';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Profile › Digital Volunteer ID',
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              'Digital Volunteer ID',
              style: TextStyle(
                color: AppColors.darkHeading,
                fontSize: 16.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 40),
          children: [
            if (_loading && _digitalId == null) ...[
              const SkeletonBox(
                width: double.infinity,
                height: 250,
                borderRadius: 22,
              ),
              const SizedBox(height: 16),
              const SkeletonBox(
                width: double.infinity,
                height: 90,
                borderRadius: 18,
              ),
            ] else ...[
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.softAmberBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.softAmberBorder),
                    ),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: AppColors.softAmberText,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),

              // Official Digital Volunteer ID Card
              Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF1E3A8A),
                      Color(0xFF2563EB),
                      Color(0xFF3B82F6),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: _primaryBlue.withValues(alpha: 0.28),
                      blurRadius: 22,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: const Text(
                            'BARANGAY SANTOLAN BDRRMC',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF22C55E),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            status.toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 21,
                                  fontWeight: FontWeight.w800,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                idNumber,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.location_on_outlined,
                                    size: 14,
                                    color: Colors.white70,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      area,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Member since $memberSince',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: verifyUrl.isNotEmpty
                              ? QrImageView(
                                  data: verifyUrl,
                                  version: QrVersions.auto,
                                  size: 86,
                                  backgroundColor: Colors.white,
                                )
                              : const SizedBox(
                                  width: 86,
                                  height: 86,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.qr_code_2_rounded,
                                        size: 36,
                                        color: Color(0xFF94A3B8),
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        'Issue cert\nfor QR',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Color(0xFF64748B),
                                          fontSize: 9,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${totalHours.toStringAsFixed(2)} hrs',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const Text(
                                  'Confirmed Hours',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 10.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 28,
                            color: Colors.white24,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$opsCount',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const Text(
                                  'Confirmed Operations',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 10.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (latestCode != null && latestCode.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        'Latest Certificate: $latestCode',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Issue / Update E-Certificate CTA
              SizedBox(
                height: 48,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: _primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _issuing ? null : _issueCertificate,
                  icon: _issuing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.workspace_premium_outlined, size: 20),
                  label: Text(
                    _issuing
                        ? 'Issuing E-Certificate...'
                        : _certificates.isEmpty
                            ? 'Issue Verified E-Certificate'
                            : 'Generate Updated E-Certificate',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),

              Text(
                'ISSUED SERVICE CERTIFICATES',
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 10),

              if (_certificates.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.verified_outlined,
                        size: 32,
                        color: AppColors.secondaryText,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'No certificates issued yet',
                        style: TextStyle(
                          color: AppColors.darkHeading,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Once your volunteer hours are confirmed by BDRRMC, tap the button above to issue a QR-verifiable E-Certificate.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ..._certificates.map((cert) {
                  final code = cert['code']?.toString() ?? '';
                  final hrs = cert['total_hours']?.toString() ?? '0.00';
                  final ops = (cert['operations_count'] as num?)?.toInt() ?? 0;
                  final issued = _formatDate(cert['issued_at']?.toString());
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => _showCertificateDialog(cert),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: AppColors.softBlueBg,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.qr_code_2_rounded,
                                  color: AppColors.softBlueFg,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '$hrs hrs · $ops ${ops == 1 ? 'operation' : 'operations'}',
                                      style: TextStyle(
                                        color: AppColors.darkHeading,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Code: $code · Issued $issued',
                                      style: TextStyle(
                                        color: AppColors.secondaryText,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.secondaryText,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
            ],
          ],
        ),
      ),
    );
  }
}
