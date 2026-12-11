import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/operations_controller.dart';
import '../theme/app_colors.dart';
import '../widgets/notification_bell_button.dart';
import '../widgets/operation_card.dart';
import '../widgets/skeleton_loader.dart';

class OperationsScreen extends StatefulWidget {
  const OperationsScreen({super.key});

  @override
  State<OperationsScreen> createState() => _OperationsScreenState();
}

class _OperationsScreenState extends State<OperationsScreen> {
  static const _primaryBlue = Color(0xFF2563EB);
  static const _buttonBlue = Color(0xFF3B82F6);
  static Color get _darkHeading => AppColors.darkHeading;
  static const _mutedIcon = Color(0xFF94A3B8);

  final _searchController = TextEditingController();
  String _selectedCategory = 'All';
  String _selectedStatus = 'All';
  bool _recommendedOnly = false;

  static const _statusOptions = <({
    String value,
    String label,
    String subtitle,
    Color dotColor,
  })>[
    (
      value: 'All',
      label: 'All Operations',
      subtitle: 'Ordered: Open, Joined, Ongoing, Full',
      dotColor: Color(0xFF2563EB),
    ),
    (
      value: 'Open',
      label: 'Open Operations',
      subtitle: 'Available slots ready for signup',
      dotColor: Color(0xFF15803D),
    ),
    (
      value: 'Joined',
      label: 'Joined Operations',
      subtitle: 'Operations you are signed up for',
      dotColor: Color(0xFF1D4ED8),
    ),
    (
      value: 'Ongoing',
      label: 'Ongoing Operations',
      subtitle: 'Currently in progress',
      dotColor: Color(0xFFC2410C),
    ),
    (
      value: 'Full',
      label: 'Full Slot Operations',
      subtitle: 'All volunteer slots filled',
      dotColor: Color(0xFFDC2626),
    ),
  ];

  int _statusRank(Map<String, dynamic> op) {
    final isSignedUp = op['is_signed_up'] == true;
    final status = op['display_status']?.toString().toLowerCase() ?? 'scheduled';
    final isOngoing = status == 'ongoing';
    final isFull = op['is_full'] == true;

    if (isSignedUp) return 1; // Joined
    if (isOngoing) return 2; // Ongoing
    if (isFull) return 3; // Full
    return 0; // Open
  }

  String _statusCategory(Map<String, dynamic> op) {
    return switch (_statusRank(op)) {
      0 => 'Open',
      1 => 'Joined',
      2 => 'Ongoing',
      _ => 'Full',
    };
  }

  Future<void> _showStatusFilterSheet() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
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
                  'Filter Operations',
                  style: TextStyle(
                    color: _darkHeading,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Choose which operation status to display',
                  style: TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 14),
                ..._statusOptions.map((option) {
                  final selected = _selectedStatus == option.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: selected
                          ? AppColors.softBlueBg
                          : AppColors.background,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => Navigator.pop(sheetContext, option.value),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: selected
                                  ? _primaryBlue
                                  : AppColors.border,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: option.dotColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      option.label,
                                      style: TextStyle(
                                        color: selected
                                            ? _primaryBlue
                                            : _darkHeading,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      option.subtitle,
                                      style: TextStyle(
                                        color: AppColors.secondaryText,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (selected)
                                const Icon(
                                  Icons.check_circle_rounded,
                                  size: 20,
                                  color: _primaryBlue,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );

    if (picked != null && mounted) {
      setState(() => _selectedStatus = picked);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ops = context.read<OperationsController>();
      ops.loadOperations();
      ops.loadRecommended();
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
    List<Map<String, dynamic>> operations, {
    bool preserveOrder = false,
  }) {
    final query = _searchController.text.trim().toLowerCase();

    final list = operations.where((op) {
      if (_selectedStatus != 'All' && _statusCategory(op) != _selectedStatus) {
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

    // Always display in order: Open -> Joined -> Ongoing -> Full (unless TOPSIS ranked)
    if (!preserveOrder) {
      list.sort((a, b) => _statusRank(a).compareTo(_statusRank(b)));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Consumer<OperationsController>(
          builder: (context, controller, child) {
            final baseList = _recommendedOnly &&
                    controller.recommendedOperations.isNotEmpty
                ? controller.recommendedOperations
                : controller.operations.map((op) {
                    final id = op['id'] is int ? op['id'] as int : null;
                    final rec = controller.matchMetaFor(id);
                    if (rec == null) return op;
                    return {
                      ...op,
                      if (rec['match_percent'] != null)
                        'match_percent': rec['match_percent'],
                      if (rec['skill_gap_warning'] != null)
                        'skill_gap_warning': rec['skill_gap_warning'],
                      if (rec['distance_km'] != null)
                        'distance_km': rec['distance_km'],
                    };
                  }).toList();
            final categories = _extractCategories(baseList);
            if (!categories.contains(_selectedCategory)) {
              _selectedCategory = 'All';
            }
            final filtered = _recommendedOnly
                ? _filterOperations(baseList, preserveOrder: true)
                : _filterOperations(baseList);

            return RefreshIndicator(
              onRefresh: () async {
                await Future.wait([
                  controller.loadOperations(),
                  controller.loadRecommended(),
                ]);
              },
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
                          Expanded(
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
                          const SizedBox(width: 12),
                          const NotificationBellButton(),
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
                                      borderSide: BorderSide(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: BorderSide(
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
                                message: _selectedStatus == 'All'
                                    ? 'Filter by operation status'
                                    : 'Filtered: $_selectedStatus',
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: _showStatusFilterSheet,
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      Container(
                                        width: 46,
                                        height: 46,
                                        decoration: BoxDecoration(
                                          color: _selectedStatus != 'All'
                                              ? _primaryBlue
                                              : _buttonBlue,
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        child: Icon(
                                          _selectedStatus != 'All'
                                              ? Icons.filter_alt_rounded
                                              : Icons.tune_rounded,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                      ),
                                      if (_selectedStatus != 'All')
                                        Positioned(
                                          top: -2,
                                          right: -2,
                                          child: Container(
                                            width: 11,
                                            height: 11,
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF22C55E),
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: AppColors.background,
                                                width: 2,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Category chips + TOPSIS "For You (% Match)" toggle
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                if (controller.recommendedOperations.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: GestureDetector(
                                      onTap: () => setState(
                                        () => _recommendedOnly = !_recommendedOnly,
                                      ),
                                      child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 160),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: _recommendedOnly
                                              ? _primaryBlue
                                              : AppColors.softBlueBg,
                                          borderRadius:
                                              BorderRadius.circular(99),
                                          border: Border.all(
                                            color: _recommendedOnly
                                                ? _primaryBlue
                                                : AppColors.softBlueBorder,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.auto_awesome_rounded,
                                              size: 13,
                                              color: _recommendedOnly
                                                  ? Colors.white
                                                  : AppColors.softBlueFg,
                                            ),
                                            const SizedBox(width: 5),
                                            Text(
                                              'For You (% Match)',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color: _recommendedOnly
                                                    ? Colors.white
                                                    : AppColors.softBlueFg,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ...categories.map((category) {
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
                                              : AppColors.secondaryText,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                              ],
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
                                style: TextStyle(
                                  color: _darkHeading,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (_selectedStatus != 'All') ...[
                                const Spacer(),
                                InkWell(
                                  borderRadius: BorderRadius.circular(99),
                                  onTap: () =>
                                      setState(() => _selectedStatus = 'All'),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.softBlueBg,
                                      borderRadius: BorderRadius.circular(99),
                                      border: Border.all(
                                        color: AppColors.softBlueBorder,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '$_selectedStatus only',
                                          style: const TextStyle(
                                            color: _primaryBlue,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        const Icon(
                                          Icons.close_rounded,
                                          size: 13,
                                          color: _primaryBlue,
                                        ),
                                      ],
                                    ),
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
                        delegate: SliverChildListDelegate(const [
                          OperationCardSkeleton(),
                          SizedBox(height: 14),
                          OperationCardSkeleton(),
                          SizedBox(height: 14),
                          OperationCardSkeleton(),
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
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 22,
                              vertical: 28,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 54,
                                  height: 54,
                                  decoration: BoxDecoration(
                                    color: AppColors.softBlueBg,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    controller.operations.isEmpty
                                        ? Icons.event_available_outlined
                                        : Icons.search_off_rounded,
                                    size: 26,
                                    color: _primaryBlue,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  controller.operations.isEmpty
                                      ? 'No available operations yet'
                                      : 'No operations match your filter',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: _darkHeading,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  controller.operations.isEmpty
                                      ? 'New Barangay Santolan BDRRMC volunteer drives will appear here once scheduled.'
                                      : 'Try clearing your search or switching category filters to see all available drives.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AppColors.secondaryText,
                                    fontSize: 12.5,
                                    height: 1.45,
                                  ),
                                ),
                                if (controller.operations.isNotEmpty) ...[
                                  const SizedBox(height: 14),
                                  OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: _primaryBlue,
                                      side: BorderSide(
                                        color: AppColors.softBlueBorder,
                                      ),
                                      minimumSize: const Size(44, 44),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _searchController.clear();
                                        _selectedCategory = 'All';
                                        _selectedStatus = 'All';
                                      });
                                    },
                                    child: const Text(
                                      'Reset filters',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 92),
                      sliver: SliverList.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 14),
                        itemBuilder: (context, index) =>
                            OperationCard(operation: filtered[index]),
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
}
