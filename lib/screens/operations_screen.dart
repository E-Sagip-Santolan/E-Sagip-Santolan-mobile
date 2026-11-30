import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/operations_controller.dart';
import '../theme/app_colors.dart';
import '../widgets/skeleton_loader.dart';
import 'operations/operation_detail_screen.dart';

class OperationsScreen extends StatefulWidget {
  const OperationsScreen({super.key});

  @override
  State<OperationsScreen> createState() => _OperationsScreenState();
}

class _OperationsScreenState extends State<OperationsScreen> {
  static const _primaryBlue = Color(0xFF2563EB);
  static const _buttonBlue = Color(0xFF3B82F6);
  static const _darkHeading = Color(0xFF0F172A);
  static const _mutedIcon = Color(0xFF94A3B8);

  final _searchController = TextEditingController();
  String _selectedCategory = 'All';
  bool _onlyOpenSlots = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<OperationsController>().loadOperations();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<String> _extractCategories(List<Map<String, dynamic>> operations) {
    final categories = <String>{};
    for (final op in operations) {
      final skills = op['skills'] as List<dynamic>? ?? [];
      for (final skill in skills) {
        if (skill is Map) {
          final cat = skill['category']?.toString().trim();
          if (cat != null && cat.isNotEmpty) {
            categories.add(cat);
          }
        }
      }
    }
    final sorted = categories.toList()..sort();
    return ['All', ...sorted];
  }

  List<Map<String, dynamic>> _filterOperations(
    List<Map<String, dynamic>> operations,
  ) {
    final query = _searchController.text.trim().toLowerCase();

    return operations.where((op) {
      if (_onlyOpenSlots && op['is_full'] == true) {
        return false;
      }

      if (_selectedCategory != 'All') {
        final skills = op['skills'] as List<dynamic>? ?? [];
        final matchesCategory = skills.any(
          (skill) =>
              skill is Map &&
              skill['category']?.toString().trim() == _selectedCategory,
        );
        if (!matchesCategory) return false;
      }

      if (query.isNotEmpty) {
        final title = op['title']?.toString().toLowerCase() ?? '';
        final desc = op['description']?.toString().toLowerCase() ?? '';
        final loc = op['location']?.toString().toLowerCase() ?? '';
        final skills = op['skills'] as List<dynamic>? ?? [];
        final skillText = skills
            .map((s) => s is Map ? (s['name']?.toString() ?? '') : s.toString())
            .join(' ')
            .toLowerCase();

        if (!title.contains(query) &&
            !desc.contains(query) &&
            !loc.contains(query) &&
            !skillText.contains(query)) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  ({IconData icon, Color bg, Color fg, String label}) _categoryStyle(
    Map<String, dynamic> operation,
  ) {
    final skills = operation['skills'] as List<dynamic>? ?? [];
    String category = 'Volunteer Operations';
    if (skills.isNotEmpty && skills.first is Map) {
      final cat = (skills.first as Map)['category']?.toString().trim();
      if (cat != null && cat.isNotEmpty) category = cat;
    }

    final lower = category.toLowerCase();
    if (lower.contains('medical') || lower.contains('health')) {
      return (
        icon: Icons.medical_services_outlined,
        bg: const Color(0xFFECFDF5),
        fg: const Color(0xFF16A34A),
        label: category,
      );
    }
    if (lower.contains('safety') || lower.contains('recovery')) {
      return (
        icon: Icons.waves_rounded,
        bg: const Color(0xFFFFF7ED),
        fg: const Color(0xFFEA580C),
        label: category,
      );
    }
    return (
      icon: Icons.volunteer_activism_outlined,
      bg: const Color(0xFFEFF6FF),
      fg: _primaryBlue,
      label: category,
    );
  }

  String _formatDateRange(BuildContext context, Map<String, dynamic> op) {
    final startsAt = DateTime.tryParse(op['starts_at']?.toString() ?? '');
    final endsAt = DateTime.tryParse(op['ends_at']?.toString() ?? '');
    if (startsAt == null) return 'Schedule TBA';

    final loc = MaterialLocalizations.of(context);
    final localStart = startsAt.toLocal();
    final datePart = loc.formatMediumDate(localStart);
    final startTime = loc.formatTimeOfDay(TimeOfDay.fromDateTime(localStart));

    if (endsAt != null) {
      final endTime =
          loc.formatTimeOfDay(TimeOfDay.fromDateTime(endsAt.toLocal()));
      return '$datePart · $startTime – $endTime';
    }
    return '$datePart · $startTime';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Consumer<OperationsController>(
          builder: (context, controller, child) {
            final categories = _extractCategories(controller.operations);
            if (!categories.contains(_selectedCategory)) {
              _selectedCategory = 'All';
            }
            final filtered = _filterOperations(controller.operations);

            return RefreshIndicator(
              onRefresh: controller.loadOperations,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  // Top header
                  SliverToBoxAdapter(
                    child: Container(
                      color: AppColors.surface,
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Operations',
                                  style: TextStyle(
                                    color: _darkHeading,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Find where your help is needed',
                                  style: TextStyle(
                                    color: AppColors.secondaryText,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                const Icon(
                                  Icons.notifications_none_rounded,
                                  size: 22,
                                  color: _darkHeading,
                                ),
                                Positioned(
                                  right: 10,
                                  top: 10,
                                  child: Container(
                                    width: 7,
                                    height: 7,
                                    decoration: const BoxDecoration(
                                      color: AppColors.error,
                                      shape: BoxShape.circle,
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

                  // Search & Filters
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _searchController,
                                  onChanged: (_) => setState(() {}),
                                  decoration: InputDecoration(
                                    hintText: 'Search operations',
                                    hintStyle: const TextStyle(
                                      color: _mutedIcon,
                                      fontSize: 13,
                                    ),
                                    prefixIcon: const Icon(
                                      Icons.search_rounded,
                                      size: 20,
                                      color: _mutedIcon,
                                    ),
                                    suffixIcon: _searchController.text.isNotEmpty
                                        ? IconButton(
                                            icon: const Icon(
                                              Icons.close_rounded,
                                              size: 18,
                                              color: _mutedIcon,
                                            ),
                                            onPressed: () {
                                              _searchController.clear();
                                              setState(() {});
                                            },
                                          )
                                        : null,
                                    filled: true,
                                    fillColor: AppColors.surface,
                                    contentPadding:
                                        const EdgeInsets.symmetric(vertical: 12),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: const BorderSide(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: const BorderSide(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: const BorderSide(
                                        color: _primaryBlue,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Tooltip(
                                message: _onlyOpenSlots
                                    ? 'Showing open slots only'
                                    : 'Filter open slots only',
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: () => setState(
                                    () => _onlyOpenSlots = !_onlyOpenSlots,
                                  ),
                                  child: Container(
                                    width: 46,
                                    height: 46,
                                    decoration: BoxDecoration(
                                      color: _onlyOpenSlots
                                          ? _primaryBlue
                                          : _buttonBlue,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Icon(
                                      _onlyOpenSlots
                                          ? Icons.filter_alt_rounded
                                          : Icons.tune_rounded,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Category chips
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: categories.map((category) {
                                final selected = _selectedCategory == category;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: GestureDetector(
                                    onTap: () => setState(
                                      () => _selectedCategory = category,
                                    ),
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 160),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? _primaryBlue
                                            : AppColors.surface,
                                        borderRadius: BorderRadius.circular(99),
                                        border: Border.all(
                                          color: selected
                                              ? _primaryBlue
                                              : AppColors.border,
                                        ),
                                      ),
                                      child: Text(
                                        category,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: selected
                                              ? Colors.white
                                              : const Color(0xFF475569),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Available count row
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: AppColors.success,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 7),
                              Text(
                                '${filtered.length} ${filtered.length == 1 ? 'operation' : 'operations'} available',
                                style: const TextStyle(
                                  color: _darkHeading,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (_onlyOpenSlots) ...[
                                const Spacer(),
                                const Text(
                                  'Open slots only',
                                  style: TextStyle(
                                    color: _primaryBlue,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Body states
                  if (controller.isLoading && controller.operations.isEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          if (controller.isWakingServer)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 12),
                              child: Text(
                                'Waking the server, this can take up to a minute.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppColors.secondaryText,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          const OperationCardSkeleton(),
                          const SizedBox(height: 14),
                          const OperationCardSkeleton(),
                          const SizedBox(height: 14),
                          const OperationCardSkeleton(),
                        ]),
                      ),
                    )
                  else if (controller.error != null &&
                      controller.operations.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                controller.error!,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 12),
                              FilledButton(
                                onPressed: controller.loadOperations,
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else if (filtered.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.search_off_rounded,
                                size: 42,
                                color: _mutedIcon,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                controller.operations.isEmpty
                                    ? 'No available operations yet.'
                                    : 'No operations match your filter.',
                                style: const TextStyle(
                                  color: AppColors.secondaryText,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                      sliver: SliverList.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 14),
                        itemBuilder: (context, index) =>
                            _buildOperationCard(context, filtered[index]),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildOperationCard(
    BuildContext context,
    Map<String, dynamic> operation,
  ) {
    final skills = operation['skills'] as List<dynamic>? ?? [];
    final isFull = operation['is_full'] == true;
    final isSignedUp = operation['is_signed_up'] == true;
    final totalSlots = (operation['volunteer_slots'] as num?)?.toInt() ?? 0;
    final signedUpCount = (operation['signed_up_count'] as num?)?.toInt() ?? 0;
    final remainingSlots =
        (operation['remaining_slots'] as num?)?.toInt() ?? 0;
    final status = operation['display_status']?.toString() ?? 'scheduled';
    final progress = totalSlots > 0
        ? (signedUpCount / totalSlots).clamp(0.0, 1.0)
        : 0.0;

    final style = _categoryStyle(operation);

    final (badgeLabel, badgeBg, badgeFg) = isSignedUp
        ? ('Joined', const Color(0xFFDBEAFE), const Color(0xFF1D4ED8))
        : isFull
            ? ('Full', const Color(0xFFFEE2E2), const Color(0xFFDC2626))
            : status == 'ongoing'
                ? ('Ongoing', const Color(0xFFFFEDD5), const Color(0xFFC2410C))
                : ('Open', const Color(0xFFDCFCE7), const Color(0xFF15803D));

    void openDetail() {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OperationDetailScreen(
            operationId: operation['id'] as int,
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: openDetail,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: category icon + status pill
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: style.bg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(style.icon, size: 22, color: style.fg),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: badgeFg,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          badgeLabel,
                          style: TextStyle(
                            color: badgeFg,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              Text(
                style.label,
                style: const TextStyle(
                  color: _primaryBlue,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),

              Text(
                operation['title']?.toString() ?? '',
                style: const TextStyle(
                  color: _darkHeading,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 10),

              Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 15,
                    color: _mutedIcon,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _formatDateRange(context, operation),
                      style: const TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: _mutedIcon,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      operation['location']?.toString() ?? '',
                      style: const TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),

              if (skills.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: skills.map((skill) {
                    final name = skill is Map
                        ? skill['name']?.toString() ?? ''
                        : skill.toString();
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        name,
                        style: const TextStyle(
                          color: Color(0xFF475569),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 14),

              // Slot progress bar + remaining text
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 5,
                        backgroundColor: const Color(0xFFE2E8F0),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isFull ? AppColors.error : _buttonBlue,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    isFull
                        ? 'Full ($signedUpCount/$totalSlots)'
                        : '$remainingSlots of $totalSlots slots left',
                    style: TextStyle(
                      color: isFull
                          ? AppColors.error
                          : const Color(0xFFEA580C),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // CTA button
              SizedBox(
                width: double.infinity,
                height: 44,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: isSignedUp
                        ? const Color(0xFFEFF6FF)
                        : isFull
                            ? const Color(0xFFF1F5F9)
                            : _buttonBlue,
                    foregroundColor: isSignedUp
                        ? _primaryBlue
                        : isFull
                            ? AppColors.secondaryText
                            : Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: openDetail,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        isSignedUp
                            ? 'View signup details'
                            : isFull
                                ? 'Operation full — view details'
                                : 'Sign up for this operation',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.arrow_forward, size: 16),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
