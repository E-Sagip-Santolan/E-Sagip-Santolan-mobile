import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/api_exception.dart';
import '../../data/field_reports_repository.dart';
import '../../data/zones_repository.dart';
import '../../theme/app_colors.dart';
import '../../widgets/skeleton_loader.dart';

class FieldReportsScreen extends StatefulWidget {
  final FieldReportsRepository? repository;
  final ZonesRepository? zonesRepository;

  const FieldReportsScreen({
    super.key,
    this.repository,
    this.zonesRepository,
  });

  @override
  State<FieldReportsScreen> createState() => _FieldReportsScreenState();
}

class _FieldReportsScreenState extends State<FieldReportsScreen> {
  static const _primaryBlue = Color(0xFF2563EB);
  static Color get _darkHeading => AppColors.darkHeading;

  late final FieldReportsRepository _repository;
  late final ZonesRepository _zonesRepository;

  List<Map<String, dynamic>> _reports = [];
  List<SantolanZone> _zones = ZonesRepository.fallbackZones;
  bool _isLoading = true;
  String? _error;
  String _selectedHazard = 'all';
  final Set<int> _upvotingIds = {};

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? FieldReportsRepository();
    _zonesRepository = widget.zonesRepository ?? ZonesRepository();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        _repository.fetchFieldReports(
          hazardType: _selectedHazard == 'all' ? null : _selectedHazard,
        ),
        _zonesRepository.fetchZones(),
      ]);
      if (!mounted) return;
      setState(() {
        _reports = results[0] as List<Map<String, dynamic>>;
        _zones = results[1] as List<SantolanZone>;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load lingering hazard reports right now.';
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleUpvote(Map<String, dynamic> report) async {
    final id = report['id'] is num ? (report['id'] as num).toInt() : null;
    if (id == null || _upvotingIds.contains(id)) return;

    setState(() => _upvotingIds.add(id));
    try {
      final updated = await _repository.toggleUpvote(id);
      if (!mounted) return;
      setState(() {
        final idx = _reports.indexWhere((r) => r['id'] == id);
        if (idx != -1) {
          final prev = _reports[idx];
          final wasUpvoted = prev['has_upvoted'] == true ||
              prev['upvoted_by_me'] == true ||
              prev['is_upvoted'] == true;
          final prevCount = (prev['upvotes_count'] as num?)?.toInt() ?? 0;

          final nextUpvoted = updated['upvoted'] is bool
              ? updated['upvoted'] as bool
              : (updated['has_upvoted'] is bool
                  ? updated['has_upvoted'] as bool
                  : !wasUpvoted);
          final nextCount = updated['upvotes_count'] is num
              ? (updated['upvotes_count'] as num).toInt()
              : (nextUpvoted ? prevCount + 1 : (prevCount > 0 ? prevCount - 1 : 0));

          _reports[idx] = {
            ...prev,
            'has_upvoted': nextUpvoted,
            'upvoted_by_me': nextUpvoted,
            'upvotes_count': nextCount,
          };
        }
        _upvotingIds.remove(id);
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _upvotingIds.remove(id));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _upvotingIds.remove(id));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update upvote. Try again.')),
      );
    }
  }

  String _zoneLabel(String? code) {
    if (code == null || code.isEmpty) return 'Barangay Santolan';
    for (final z in _zones) {
      if (z.code == code) return z.name;
    }
    return code.replaceAll('_', ' ');
  }

  ({String label, Color bg, Color fg}) _statusBadge(String status) {
    return switch (status) {
      'converted' || 'converted_to_operation' => (
          label: 'Converted to Operation',
          bg: AppColors.softGreenBg,
          fg: AppColors.softGreenText,
        ),
      'referred_lgu' => (
          label: 'Referred to LGU',
          bg: AppColors.softBlueBg,
          fg: AppColors.softBlueFg,
        ),
      'out_of_scope' => (
          label: 'Out of Scope',
          bg: AppColors.elevatedSurface,
          fg: AppColors.secondaryText,
        ),
      _ => (
          label: 'Pending Review',
          bg: AppColors.softAmberBg,
          fg: AppColors.softAmberText,
        ),
    };
  }

  Future<void> _openReportForm() async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _SubmitFieldReportSheet(
        repository: _repository,
        zones: _zones,
      ),
    );
    if (created == true && mounted) {
      _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openReportForm,
        backgroundColor: _primaryBlue,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text(
          'Report Hazard',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(12, 8, 16, 14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Back',
                        icon: Icon(Icons.arrow_back_rounded, color: _darkHeading),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Community › Rehab Reporter',
                              style: TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              'Lingering Hazard Reports',
                              style: TextStyle(
                                color: _darkHeading,
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Row(
                      children: [
                        _buildHazardChip('all', 'All'),
                        const SizedBox(width: 8),
                        _buildHazardChip('flood', 'Flood'),
                        const SizedBox(width: 8),
                        _buildHazardChip('fire', 'Fire'),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Non-emergency scope note
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.softAmberBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.softAmberText.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: AppColors.softAmberText,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'For lingering post-disaster rehab issues (e.g. clogged drains, debris, fire ash). For active life-threatening emergencies, call 911.',
                      style: TextStyle(
                        color: AppColors.softAmberText,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadData,
                child: _buildList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHazardChip(String value, String label) {
    final selected = _selectedHazard == value;
    return GestureDetector(
      onTap: () {
        if (_selectedHazard == value) return;
        setState(() => _selectedHazard = value);
        _loadData();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? _primaryBlue : AppColors.elevatedSurface,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: selected ? _primaryBlue : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.primaryText,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildList() {
    if (_isLoading && _reports.isEmpty) {
      return ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 92),
        itemCount: 3,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, _) => Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: 120, height: 18, borderRadius: 99),
              SizedBox(height: 10),
              SkeletonBox(width: 220, height: 16, borderRadius: 6),
              SizedBox(height: 8),
              SkeletonBox(width: double.infinity, height: 12, borderRadius: 6),
            ],
          ),
        ),
      );
    }

    if (_error != null && _reports.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 48),
          Icon(
            Icons.report_problem_outlined,
            size: 46,
            color: AppColors.secondaryText,
          ),
          const SizedBox(height: 12),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _darkHeading,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: ElevatedButton.icon(
              onPressed: _loadData,
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryBlue,
                foregroundColor: Colors.white,
                minimumSize: const Size(120, 44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Retry'),
            ),
          ),
        ],
      );
    }

    if (_reports.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 56),
          Center(
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.softBlueBg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.fact_check_outlined,
                size: 32,
                color: AppColors.softBlueFg,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'No lingering hazard reports yet',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _darkHeading,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Spotted clogged drainage, post-flood debris, or fire cleanup needs in Santolan? Tap "Report Hazard" below.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.secondaryText,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
      itemCount: _reports.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final report = _reports[index];
        final id = report['id'] is num ? (report['id'] as num).toInt() : null;
        final title = report['title']?.toString().trim() ?? 'Hazard Report';
        final description = report['description']?.toString().trim() ?? '';
        final hazard = (report['hazard_type']?.toString() ?? 'flood').toLowerCase();
        final zoneCode = report['zone_code']?.toString();
        final zoneName = report['zone_name']?.toString().trim() ??
            _zoneLabel(zoneCode);
        final locationDetail = report['location_detail']?.toString().trim() ?? '';
        final status = report['status']?.toString() ?? 'pending_review';
        final upvotesCount = (report['upvotes_count'] as num?)?.toInt() ?? 0;
        final hasUpvoted = report['has_upvoted'] == true ||
            report['upvoted_by_me'] == true ||
            report['is_upvoted'] == true;
        final isUpvoting = id != null && _upvotingIds.contains(id);

        final statusStyle = _statusBadge(status);
        final isFire = hazard == 'fire';

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isFire
                          ? AppColors.softRedBg
                          : AppColors.softBlueBg,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isFire
                              ? Icons.local_fire_department_rounded
                              : Icons.water_drop_rounded,
                          size: 12,
                          color: isFire
                              ? AppColors.softRedText
                              : AppColors.softBlueFg,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isFire ? 'Fire Rehab' : 'Flood Rehab',
                          style: TextStyle(
                            color: isFire
                                ? AppColors.softRedText
                                : AppColors.softBlueFg,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusStyle.bg,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      statusStyle.label,
                      style: TextStyle(
                        color: statusStyle.fg,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: TextStyle(
                  color: _darkHeading,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 14,
                    color: AppColors.secondaryText,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      locationDetail.isNotEmpty
                          ? '$zoneName · $locationDetail'
                          : zoneName,
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  description,
                  style: TextStyle(
                    color: AppColors.primaryText,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Material(
                    color: hasUpvoted
                        ? AppColors.softOrangeBg
                        : AppColors.elevatedSurface,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: isUpvoting ? null : () => _toggleUpvote(report),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 40),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: hasUpvoted
                                ? AppColors.softOrangeText.withValues(alpha: 0.4)
                                : AppColors.border,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isUpvoting)
                              const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            else
                              Icon(
                                hasUpvoted
                                    ? Icons.thumb_up_alt_rounded
                                    : Icons.thumb_up_off_alt_rounded,
                                size: 15,
                                color: hasUpvoted
                                    ? AppColors.softOrangeText
                                    : AppColors.primaryText,
                              ),
                            const SizedBox(width: 6),
                            Text(
                              '+1 Urgent ($upvotesCount)',
                              style: TextStyle(
                                color: hasUpvoted
                                    ? AppColors.softOrangeText
                                    : AppColors.primaryText,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SubmitFieldReportSheet extends StatefulWidget {
  final FieldReportsRepository repository;
  final List<SantolanZone> zones;

  const _SubmitFieldReportSheet({
    required this.repository,
    required this.zones,
  });

  @override
  State<_SubmitFieldReportSheet> createState() =>
      _SubmitFieldReportSheetState();
}

class _SubmitFieldReportSheetState extends State<_SubmitFieldReportSheet> {
  static const _primaryBlue = Color(0xFF2563EB);

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _locationDetailController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  String _hazardType = 'flood';
  String? _zoneCode;
  XFile? _photo;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    if (widget.zones.isNotEmpty) {
      _zoneCode = widget.zones.first.code;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _locationDetailController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 80,
      );
      if (picked != null && mounted) {
        setState(() => _photo = picked);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not access camera or gallery.')),
      );
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _zoneCode == null) return;
    setState(() => _submitting = true);

    try {
      await widget.repository.submitFieldReport(
        title: _titleController.text,
        description: _descController.text,
        hazardType: _hazardType,
        zoneCode: _zoneCode!,
        locationDetail: _locationDetailController.text,
        photoPath: _photo?.path,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lingering hazard report submitted for BDRRMC triage.'),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to submit report right now. Please try again.'),
        ),
      );
    }
  }

  InputDecoration _fieldDecoration({
    required String hintText,
    IconData? prefixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: TextStyle(
        color: AppColors.secondaryText.withValues(alpha: 0.75),
        fontSize: 13.5,
      ),
      prefixIcon: prefixIcon != null
          ? Icon(prefixIcon, size: 18, color: AppColors.secondaryText)
          : null,
      filled: true,
      fillColor: AppColors.elevatedSurface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      counterStyle: TextStyle(
        color: AppColors.secondaryText,
        fontSize: 11,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _primaryBlue, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.error, width: 1.5),
      ),
    );
  }

  Widget _fieldLabel(String text, {bool optional = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text(
            text,
            style: TextStyle(
              color: AppColors.darkHeading,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (optional) ...[
            const SizedBox(width: 5),
            Text(
              '(Optional)',
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final safeBottom = MediaQuery.of(context).padding.bottom;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        20 + (bottomInset > 0 ? bottomInset : safeBottom),
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUnfocus,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Report Lingering Hazard',
                          style: TextStyle(
                            color: AppColors.darkHeading,
                            fontSize: 18.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Post-disaster rehab issues only (not for active emergencies).',
                          style: TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      Icons.close_rounded,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Hazard type toggle
              _fieldLabel('Hazard Category'),
              Row(
                children: [
                  Expanded(
                    child: _buildTypeChoice(
                      value: 'flood',
                      label: 'Flood Rehab',
                      icon: Icons.water_drop_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildTypeChoice(
                      value: 'fire',
                      label: 'Fire Rehab',
                      icon: Icons.local_fire_department_rounded,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Zone dropdown
              _fieldLabel('Barangay Santolan Zone / Sitio'),
              DropdownButtonFormField<String>(
                initialValue: _zoneCode,
                isExpanded: true,
                dropdownColor: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                menuMaxHeight: 320,
                elevation: 4,
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColors.secondaryText,
                ),
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
                decoration: _fieldDecoration(
                  hintText: 'Select zone or sitio',
                  prefixIcon: Icons.location_on_outlined,
                ),
                items: widget.zones
                    .map(
                      (z) => DropdownMenuItem(
                        value: z.code,
                        child: Text(
                          z.name,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _zoneCode = v),
                validator: (v) => v == null ? 'Please select a zone.' : null,
              ),
              const SizedBox(height: 14),

              _fieldLabel('Issue Title'),
              TextFormField(
                controller: _titleController,
                maxLength: 150,
                style: TextStyle(
                  color: AppColors.primaryText,
                  fontSize: 13.5,
                ),
                decoration: _fieldDecoration(
                  hintText: 'e.g., Clogged drainage canal near Sitio Tawiran',
                  prefixIcon: Icons.title_rounded,
                ),
                validator: (v) {
                  if (v == null || v.trim().length < 5) {
                    return 'Enter a short title (at least 5 characters).';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),

              _fieldLabel('Street / Landmark', optional: true),
              TextFormField(
                controller: _locationDetailController,
                maxLength: 200,
                style: TextStyle(
                  color: AppColors.primaryText,
                  fontSize: 13.5,
                ),
                decoration: _fieldDecoration(
                  hintText: 'e.g., Corner Evangelista St. beside covered court',
                  prefixIcon: Icons.signpost_outlined,
                ),
              ),
              const SizedBox(height: 8),

              _fieldLabel('Description'),
              TextFormField(
                controller: _descController,
                maxLines: 3,
                maxLength: 800,
                style: TextStyle(
                  color: AppColors.primaryText,
                  fontSize: 13.5,
                  height: 1.4,
                ),
                decoration: _fieldDecoration(
                  hintText:
                      'Describe the lingering debris, mud, or cleanup support needed.',
                ),
                validator: (v) {
                  if (v == null || v.trim().length < 10) {
                    return 'Please provide at least 10 characters of detail.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),

              // Optional photo
              _fieldLabel('Photo Evidence', optional: true),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed:
                          _submitting ? null : () => _pickPhoto(ImageSource.camera),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.softBlueFg,
                        backgroundColor: AppColors.elevatedSurface,
                        side: BorderSide(color: AppColors.border),
                        minimumSize: const Size(44, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.camera_alt_outlined, size: 17),
                      label: const Text(
                        'Take Photo',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed:
                          _submitting ? null : () => _pickPhoto(ImageSource.gallery),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.softBlueFg,
                        backgroundColor: AppColors.elevatedSurface,
                        side: BorderSide(color: AppColors.border),
                        minimumSize: const Size(44, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.photo_library_outlined, size: 17),
                      label: const Text(
                        'Gallery',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (_photo != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      size: 16,
                      color: AppColors.softGreenText,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Photo attached: ${_photo!.name}',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.softGreenText,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () => setState(() => _photo = null),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _submitting ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Submit Report',
                          style: TextStyle(
                            fontSize: 15,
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

  Widget _buildTypeChoice({
    required String value,
    required String label,
    required IconData icon,
  }) {
    final selected = _hazardType == value;
    return GestureDetector(
      onTap: () => setState(() => _hazardType = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.softBlueBg : AppColors.elevatedSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? _primaryBlue : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? _primaryBlue : AppColors.secondaryText,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: selected ? _primaryBlue : AppColors.primaryText,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
