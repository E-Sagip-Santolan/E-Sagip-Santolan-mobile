import 'package:material_ui/material_ui.dart';

import '../../data/api_exception.dart';
import '../../data/readiness_repository.dart';
import '../../theme/app_colors.dart';
import '../../widgets/skeleton_loader.dart';

class ReadinessHubScreen extends StatefulWidget {
  final ReadinessRepository? repository;

  const ReadinessHubScreen({super.key, this.repository});

  @override
  State<ReadinessHubScreen> createState() => _ReadinessHubScreenState();
}

class _ReadinessHubScreenState extends State<ReadinessHubScreen> {
  static const _primaryBlue = Color(0xFF2563EB);
  static Color get _darkHeading => AppColors.darkHeading;

  late final ReadinessRepository _repository;

  Map<String, dynamic>? _readiness;
  List<Map<String, dynamic>> _modules = [];
  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? ReadinessRepository();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        _repository.fetchReadiness(),
        _repository.fetchTrainingModules(),
      ]);
      if (!mounted) return;
      setState(() {
        _readiness = results[0] as Map<String, dynamic>;
        _modules = results[1] as List<Map<String, dynamic>>;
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
        _error = 'Unable to load readiness tools right now.';
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleStandby(bool value) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      final updated = await _repository.updateReadiness(standbyEnabled: value);
      if (!mounted) return;
      setState(() {
        if (updated.isNotEmpty) _readiness = updated;
        _isSaving = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update standby mode.')),
      );
    }
  }

  Future<void> _toggleGoBagItem(String key, bool checked) async {
    if (_isSaving || _readiness == null) return;
    final goBag = _readiness!['go_bag'] is Map
        ? Map<String, dynamic>.from(_readiness!['go_bag'] as Map)
        : const <String, dynamic>{};
    final currentKeys = goBag['checked_keys'] is List
        ? (goBag['checked_keys'] as List).map((e) => e.toString()).toSet()
        : <String>{};

    if (checked) {
      currentKeys.add(key);
    } else {
      currentKeys.remove(key);
    }

    setState(() => _isSaving = true);
    try {
      final updated = await _repository.updateReadiness(
        goBagItems: currentKeys.toList(),
      );
      if (!mounted) return;
      setState(() {
        if (updated.isNotEmpty) _readiness = updated;
        _isSaving = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update Go-Bag checklist.')),
      );
    }
  }

  Future<void> _openModule(Map<String, dynamic> module) async {
    final completed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _TrainingQuizScreen(
          repository: _repository,
          module: module,
        ),
      ),
    );
    if (completed == true && mounted) {
      _loadAll();
    }
  }

  ({List<Color> gradient, IconData icon}) _tierStyle(String tier) {
    return switch (tier) {
      'rapid_responder' => (
          gradient: const [Color(0xFF1D4ED8), Color(0xFF2563EB)],
          icon: Icons.bolt_rounded,
        ),
      'field_ready' => (
          gradient: const [Color(0xFF2563EB), Color(0xFF3B82F6)],
          icon: Icons.verified_user_rounded,
        ),
      _ => (
          gradient: const [Color(0xFF2563EB), Color(0xFF3B82F6)],
          icon: Icons.shield_outlined,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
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
              child: Row(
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
                          'Profile › Get-Ready Tools',
                          style: TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'Readiness & Micro-Training',
                          style: TextStyle(
                            color: _darkHeading,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_isSaving)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                ],
              ),
            ),

            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadAll,
                child: _buildBody(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _readiness == null) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          SkeletonBox(width: double.infinity, height: 130, borderRadius: 20),
          SizedBox(height: 14),
          SkeletonBox(width: double.infinity, height: 80, borderRadius: 18),
          SizedBox(height: 14),
          SkeletonBox(width: double.infinity, height: 220, borderRadius: 18),
        ],
      );
    }

    if (_error != null && _readiness == null) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 48),
          Icon(
            Icons.shield_outlined,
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
              onPressed: _loadAll,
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

    final data = _readiness ?? const <String, dynamic>{};
    final tier = data['readiness_tier']?.toString() ?? 'basic';
    final tierLabel = data['readiness_tier_label']?.toString() ?? 'Basic';
    final nextTierLabel = data['next_tier_label']?.toString();
    final nextReqs = data['next_tier_requirements'] is List
        ? (data['next_tier_requirements'] as List)
            .map((e) => e.toString())
            .toList()
        : const <String>[];
    final standbyEnabled = data['standby_enabled'] == true;

    final goBag = data['go_bag'] is Map
        ? Map<String, dynamic>.from(data['go_bag'] as Map)
        : const <String, dynamic>{};
    final catalog = goBag['catalog'] is List
        ? (goBag['catalog'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : const <Map<String, dynamic>>[];
    final checkedCount = (goBag['checked_count'] as num?)?.toInt() ?? 0;
    final totalCount = (goBag['total_count'] as num?)?.toInt() ?? catalog.length;
    final goBagPercent = (goBag['completion_percent'] as num?)?.toInt() ?? 0;

    final trainingProg = data['training_progress'] is Map
        ? Map<String, dynamic>.from(data['training_progress'] as Map)
        : const <String, dynamic>{};
    final passedCount = (trainingProg['passed_count'] as num?)?.toInt() ?? 0;
    final totalModules =
        (trainingProg['total_modules'] as num?)?.toInt() ?? _modules.length;

    final style = _tierStyle(tier);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      children: [
        // Readiness Tier Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: style.gradient,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: _primaryBlue.withValues(alpha: 0.22),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(style.icon, color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CURRENT READINESS TIER',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                        Text(
                          tierLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (nextTierLabel != null && nextReqs.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'To reach $nextTierLabel:',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ...nextReqs.map(
                        (req) => Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Text(
                            '• $req',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.92),
                              fontSize: 11.5,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Standby Toggle Card
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: standbyEnabled
                      ? AppColors.softGreenBg
                      : AppColors.elevatedSurface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.podcasts_rounded,
                  size: 20,
                  color: standbyEnabled
                      ? AppColors.softGreenText
                      : AppColors.secondaryText,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Standby Mode',
                      style: TextStyle(
                        color: _darkHeading,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      standbyEnabled
                          ? 'On standby for Barangay Santolan pre-alerts.'
                          : 'Turn on to signal readiness for urgent pre-alerts.',
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: standbyEnabled,
                onChanged: _isSaving ? null : _toggleStandby,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Go-Bag Checklist Card
        Container(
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
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Santolan Go-Bag Checklist',
                          style: TextStyle(
                            color: _darkHeading,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$checkedCount of $totalCount essential items ready ($goBagPercent%)',
                          style: TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: totalCount > 0 ? checkedCount / totalCount : 0,
                  minHeight: 7,
                  backgroundColor: AppColors.elevatedSurface,
                  valueColor: const AlwaysStoppedAnimation<Color>(_primaryBlue),
                ),
              ),
              const SizedBox(height: 10),
              if (catalog.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Checklist items will appear once synced with the server.',
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 12,
                    ),
                  ),
                )
              else
                ...catalog.map((item) {
                  final key = item['key']?.toString() ?? '';
                  final label = item['label']?.toString() ?? key;
                  final isChecked = item['checked'] == true;
                  return CheckboxListTile(
                    value: isChecked,
                    onChanged: _isSaving
                        ? null
                        : (v) => _toggleGoBagItem(key, v ?? false),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    controlAffinity: ListTileControlAffinity.leading,
                    activeColor: _primaryBlue,
                    title: Text(
                      label,
                      style: TextStyle(
                        color: AppColors.primaryText,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        decoration: isChecked
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Micro-Training Modules Section
        Row(
          children: [
            Expanded(
              child: Text(
                'Seasonal Micro-Training',
                style: TextStyle(
                  color: _darkHeading,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Text(
              '$passedCount/$totalModules passed',
              style: TextStyle(
                color: AppColors.softBlueFg,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_modules.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              'No micro-training modules available yet.',
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: 13,
              ),
            ),
          )
        else
          ..._modules.map((module) {
            final title = module['title']?.toString() ?? 'Training Module';
            final summary = module['summary']?.toString() ?? '';
            final duration = (module['duration_minutes'] as num?)?.toInt() ?? 4;
            final hazard =
                (module['hazard_type']?.toString() ?? 'general').toUpperCase();
            final progress = module['progress'] is Map
                ? Map<String, dynamic>.from(module['progress'] as Map)
                : const <String, dynamic>{};
            final passed = progress['passed'] == true;
            final bestScore = (progress['best_score_percent'] as num?)?.toInt();

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => _openModule(module),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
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
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.softBlueBg,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                '$hazard · $duration min',
                                style: TextStyle(
                                  color: AppColors.softBlueFg,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const Spacer(),
                            if (passed)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.softGreenBg,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  bestScore != null
                                      ? 'Passed · $bestScore%'
                                      : 'Passed',
                                  style: TextStyle(
                                    color: AppColors.softGreenText,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          title,
                          style: TextStyle(
                            color: _darkHeading,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (summary.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            summary,
                            style: TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 12.5,
                              height: 1.35,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Text(
                              passed ? 'Review & Retake Quiz' : 'Start Lesson & Quiz',
                              style: const TextStyle(
                                color: _primaryBlue,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 15,
                              color: _primaryBlue,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _TrainingQuizScreen extends StatefulWidget {
  final ReadinessRepository repository;
  final Map<String, dynamic> module;

  const _TrainingQuizScreen({
    required this.repository,
    required this.module,
  });

  @override
  State<_TrainingQuizScreen> createState() => _TrainingQuizScreenState();
}

class _TrainingQuizScreenState extends State<_TrainingQuizScreen> {
  static const _primaryBlue = Color(0xFF2563EB);

  final Map<int, int> _selectedAnswers = {};
  bool _submitting = false;
  Map<String, dynamic>? _quizResult;

  Future<void> _submitQuiz(int questionCount) async {
    if (_selectedAnswers.length < questionCount) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please answer all quiz questions before submitting.'),
        ),
      );
      return;
    }

    final moduleId = (widget.module['id'] as num?)?.toInt();
    if (moduleId == null) return;

    final answers = List<int>.generate(
      questionCount,
      (i) => _selectedAnswers[i] ?? 0,
    );

    setState(() => _submitting = true);
    try {
      final result = await widget.repository.submitQuiz(moduleId, answers);
      if (!mounted) return;
      setState(() {
        _quizResult = result;
        _submitting = false;
      });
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
        const SnackBar(content: Text('Unable to grade quiz right now.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final title = widget.module['title']?.toString() ?? 'Micro-Training';
    final lessonPoints = widget.module['lesson_points'] is List
        ? (widget.module['lesson_points'] as List)
            .map((e) => e.toString())
            .toList()
        : const <String>[];
    final questions = widget.module['quiz_questions'] is List
        ? (widget.module['quiz_questions'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : const <Map<String, dynamic>>[];
    final passingScore = (widget.module['passing_score'] as num?)?.toInt() ?? 75;

    final passed = _quizResult?['passed'] == true;
    final scorePercent = (_quizResult?['score_percent'] as num?)?.toInt();
    final resultsList = _quizResult?['results'] is List
        ? (_quizResult!['results'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : const <Map<String, dynamic>>[];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pop(_quizResult != null);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.darkHeading,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.of(context).pop(_quizResult != null),
          ),
          title: Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
          children: [
            if (_quizResult != null) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: passed ? AppColors.softGreenBg : AppColors.softRedBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: (passed
                            ? AppColors.softGreenText
                            : AppColors.softRedText)
                        .withValues(alpha: 0.3),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      passed
                          ? 'Quiz Passed! (${scorePercent ?? 0}%)'
                          : 'Keep Trying (${scorePercent ?? 0}%)',
                      style: TextStyle(
                        color: passed
                            ? AppColors.softGreenText
                            : AppColors.softRedText,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      passed
                          ? 'Your Readiness Tier progress has been updated.'
                          : 'Passing score is $passingScore%. Review the lesson points and try again.',
                      style: TextStyle(
                        color: passed
                            ? AppColors.softGreenText
                            : AppColors.softRedText,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            if (lessonPoints.isNotEmpty) ...[
              Text(
                'KEY LESSON POINTS',
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: lessonPoints.asMap().entries.map((entry) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 22,
                            height: 22,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.softBlueBg,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '${entry.key + 1}',
                              style: TextStyle(
                                color: AppColors.softBlueFg,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              entry.value,
                              style: TextStyle(
                                color: AppColors.primaryText,
                                fontSize: 13,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 20),
            ],

            if (questions.isNotEmpty) ...[
              Text(
                'QUICK CHECK QUIZ (PASS: $passingScore%)',
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 10),
              ...questions.asMap().entries.map((qEntry) {
                final qIdx = qEntry.key;
                final q = qEntry.value;
                final prompt = q['question']?.toString() ??
                    q['prompt']?.toString() ??
                    'Question ${qIdx + 1}';
                final options = q['options'] is List
                    ? (q['options'] as List).map((e) => e.toString()).toList()
                    : const <String>[];
                final resultForQ =
                    qIdx < resultsList.length ? resultsList[qIdx] : null;
                final explanation =
                    resultForQ?['explanation']?.toString().trim() ?? '';

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${qIdx + 1}. $prompt',
                        style: TextStyle(
                          color: AppColors.darkHeading,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...options.asMap().entries.map((optEntry) {
                        final optIdx = optEntry.key;
                        final selected = _selectedAnswers[qIdx] == optIdx;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: _submitting
                                ? null
                                : () => setState(
                                      () => _selectedAnswers[qIdx] = optIdx,
                                    ),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.softBlueBg
                                    : AppColors.elevatedSurface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: selected
                                      ? _primaryBlue
                                      : AppColors.border,
                                  width: selected ? 1.5 : 1,
                                ),
                              ),
                              child: Text(
                                optEntry.value,
                                style: TextStyle(
                                  color: selected
                                      ? AppColors.softBlueFg
                                      : AppColors.primaryText,
                                  fontSize: 13,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                      if (explanation.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          explanation,
                          style: TextStyle(
                            color: resultForQ?['is_correct'] == true
                                ? AppColors.softGreenText
                                : AppColors.softRedText,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed:
                      _submitting ? null : () => _submitQuiz(questions.length),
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
                      : Text(
                          _quizResult == null ? 'Submit Quiz' : 'Retake Quiz',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
