import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/guide_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/chatbot_fab.dart';
import '../community/community_widgets.dart';
import '../community/evacuation_centers_screen.dart';
import '../community/preparedness_tips_screen.dart';

const String kGuidePrivacyAndSafetyNote =
    "Answers come from barangay-approved content, but AI responses may be "
    "inaccurate, so always double-check important safety instructions. "
    "In an emergency call 911. "
    "Questions to the Guide are processed by Google's Gemini service, and "
    "Google may use them to improve its products. Do not type personal details.";

class GuideScreen extends StatefulWidget {
  const GuideScreen({super.key});

  @override
  State<GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends State<GuideScreen> {
  static const _primaryBlue = Color(0xFF2563EB);
  static Color get _darkHeading => AppColors.darkHeading;
  static const _redAlert = Color(0xFFDC2626);
  static Color get _amberBg => AppColors.softAmberBg;
  static Color get _amberBorder => AppColors.softAmberBorder;
  static Color get _amberText => AppColors.softAmberText;
  static Color get _amberIcon =>
      AppColors.isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);

  static const _suggestedQuestions = [
    'What do I do in a flood?',
    'May sunog, ano ang gagawin ko?',
    'Saan ang evacuation center?',
    'How do I check in with a duty code?',
  ];

  final _inputController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _sendQuestion([String? overrideText]) async {
    final text = (overrideText ?? _inputController.text).trim();
    if (text.isEmpty) return;

    final controller = context.read<GuideController>();
    if (controller.isThinking) return;

    if (overrideText == null) {
      _inputController.clear();
      setState(() {});
    }

    _scrollToBottom();
    await controller.ask(text);
    if (mounted) {
      _scrollToBottom();
    }
  }

  String _formatTime(BuildContext context, DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds.abs() < 60) {
      return 'Just now';
    }
    return MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(dt));
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<GuideController>();
    final messages = controller.messages;
    final charCount = _inputController.text.length;
    final canSend =
        !controller.isThinking && _inputController.text.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context, controller),
            _buildFixedPrivacyBanner(),
            Expanded(
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                children: [
                  if (messages.isEmpty && !controller.isThinking) ...[
                    _buildGreetingCard(),
                    const SizedBox(height: 16),
                    _buildSuggestedQuestions(controller.isThinking),
                  ] else ...[
                    ...messages.map(
                      (msg) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: msg.isUser
                            ? _buildUserBubble(msg)
                            : _buildGuideReplyCard(context, controller, msg),
                      ),
                    ),
                    if (controller.isThinking) _buildThinkingCard(),
                  ],
                ],
              ),
            ),
            if (messages.isNotEmpty)
              _buildSuggestedQuestionsStrip(controller.isThinking),
            _buildInputBar(
              charCount: charCount,
              isThinking: controller.isThinking,
              canSend: canSend,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, GuideController controller) {
    final canPop = Navigator.canPop(context);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(
          bottom: BorderSide(color: AppColors.border),
        ),
      ),
      padding: EdgeInsets.fromLTRB(14, canPop ? 8 : 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (canPop) ...[
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => Navigator.pop(context),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 2, vertical: 3),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.chevron_left_rounded,
                      color: _primaryBlue,
                      size: 20,
                    ),
                    SizedBox(width: 2),
                    Text(
                      'Back',
                      style: TextStyle(
                        color: _primaryBlue,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
          ],
          Row(
            children: [
              const ChatbotMascotIcon(size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'E-Sagip Guide',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _darkHeading,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              height: 1.15,
                            ),
                          ),
                        ),
                        const SizedBox(width: 7),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.softGreenBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'ONLINE',
                            style: TextStyle(
                              color: AppColors.softGreenText,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Barangay Santolan official assistant',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              if (controller.messages.isNotEmpty) ...[
                IconButton(
                  tooltip: 'Clear chat',
                  visualDensity: VisualDensity.compact,
                  onPressed:
                      controller.isThinking ? null : controller.clearMessages,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 19,
                    color: AppColors.secondaryText,
                  ),
                ),
              ],
              const SizedBox(width: 4),
              const Emergency911Button(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFixedPrivacyBanner() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: _amberBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _amberBorder, width: 1.2),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(
                Icons.gpp_maybe_outlined,
                size: 16,
                color: _amberIcon,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text.rich(
                TextSpan(
                  style: TextStyle(
                    color: _amberText,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    height: 1.45,
                  ),
                  children: _highlightedSafetyNoteSpans(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<TextSpan> _highlightedSafetyNoteSpans() {
    const highlightPhrase = 'AI responses may be inaccurate';
    final idx = kGuidePrivacyAndSafetyNote.indexOf(highlightPhrase);
    if (idx < 0) {
      return const [TextSpan(text: kGuidePrivacyAndSafetyNote)];
    }
    final before = kGuidePrivacyAndSafetyNote.substring(0, idx);
    final after =
        kGuidePrivacyAndSafetyNote.substring(idx + highlightPhrase.length);
    return [
      TextSpan(text: before),
      TextSpan(
        text: highlightPhrase,
        style: TextStyle(
          color: AppColors.isDark
              ? const Color(0xFFFFE4E6)
              : const Color(0xFFB91C1C),
          backgroundColor: AppColors.isDark
              ? const Color(0xFF7F1D1D)
              : const Color(0xFFFEE2E2),
          fontWeight: FontWeight.w800,
        ),
      ),
      TextSpan(text: after),
    ];
  }

  Widget _buildSuggestedQuestions(bool disabled) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'SUGGESTED QUESTIONS',
          style: TextStyle(
            color: Color(0xFF64748B),
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.7,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _suggestedQuestions
              .map(
                (q) => Material(
                  color: AppColors.isDark
                      ? AppColors.elevatedSurface
                      : AppColors.surface,
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: disabled ? null : () => _sendQuestion(q),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: AppColors.isDark
                              ? AppColors.border
                              : AppColors.softBlueBorder,
                        ),
                      ),
                      child: Text(
                        q,
                        style: TextStyle(
                          color:
                              AppColors.isDark ? Colors.white : _primaryBlue,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  Widget _buildSuggestedQuestionsStrip(bool disabled) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.background,
        border: Border(
          top: BorderSide(color: AppColors.border),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(0, 8, 0, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 16, bottom: 6),
            child: Text(
              'SUGGESTED QUESTIONS',
              style: TextStyle(
                color: Color(0xFF64748B),
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.7,
              ),
            ),
          ),
          SizedBox(
            height: 32,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: _suggestedQuestions.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, index) {
                final q = _suggestedQuestions[index];
                return Material(
                  color: AppColors.isDark
                      ? AppColors.elevatedSurface
                      : AppColors.surface,
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: disabled ? null : () => _sendQuestion(q),
                    child: Container(
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: disabled || AppColors.isDark
                              ? AppColors.border
                              : AppColors.softBlueBorder,
                        ),
                      ),
                      child: Text(
                        q,
                        style: TextStyle(
                          color: disabled
                              ? const Color(0xFF94A3B8)
                              : AppColors.isDark
                                  ? Colors.white
                                  : _primaryBlue,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGreetingCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ChatbotMascotIcon(size: 32),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              "Hi! I'm your E-Sagip Guide. Ask me in English or Filipino about disaster safety, Santolan evacuation centers, emergency contacts, or how to use the volunteer app.",
              style: TextStyle(
                color: _darkHeading,
                fontSize: 13,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserBubble(GuideMessage msg) {
    return Align(
      alignment: Alignment.centerRight,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 290),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
          decoration: BoxDecoration(
            color: _primaryBlue,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(18),
              topRight: Radius.circular(18),
              bottomLeft: Radius.circular(18),
              bottomRight: Radius.circular(6),
            ),
            boxShadow: [
              BoxShadow(
                color: _primaryBlue.withValues(alpha: 0.18),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Text(
            msg.text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGuideReplyCard(
    BuildContext context,
    GuideController controller,
    GuideMessage msg,
  ) {
    if (msg.isError) {
      final isRateLimited = controller.lastStatusCode == 429 &&
          identical(msg, controller.messages.lastOrNull);
      if (isRateLimited) {
        return _buildRateLimitCard(context, msg);
      }

      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.softRedBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.softRedBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 16,
                  color: _redAlert,
                ),
                SizedBox(width: 6),
                Text(
                  'Unable to get an answer',
                  style: TextStyle(
                    color: AppColors.softRedText,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              msg.text,
              style: const TextStyle(
                color: Color(0xFF7F1D1D),
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
            if (msg.failedQuestion != null) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: _redAlert,
                  side: BorderSide(color: AppColors.softRedBorder),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () => _sendQuestion(msg.failedQuestion),
                icon: const Icon(Icons.refresh_rounded, size: 15),
                label: const Text(
                  'Retry',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    }

    final isUrgent = msg.urgent;
    final cardBorder = isUrgent ? AppColors.softRedBorder : AppColors.border;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cardBorder),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const ChatbotMascotIcon(size: 24),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (isUrgent)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: _redAlert,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'URGENT · EMERGENCY',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        if (msg.isKeywordMatched)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3.5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.softBlueBg,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.local_offer_outlined,
                                  size: 11,
                                  color: _primaryBlue,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Keyword match',
                                  style: TextStyle(
                                    color: _primaryBlue,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _formatTime(context, msg.timestamp),
                    style: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                msg.text,
                style: TextStyle(
                  color: _darkHeading,
                  fontSize: 13.5,
                  height: 1.48,
                ),
              ),
              if (msg.sources.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.elevatedSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 1.5),
                        child: Icon(
                          Icons.menu_book_outlined,
                          size: 14,
                          color: _primaryBlue,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          'Based on: ${msg.sources.join(' · ')}',
                          style: const TextStyle(
                            color: Color(0xFF475569),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            height: 1.38,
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
        if (msg.contacts.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.softRedBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.softRedBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'EMERGENCY CONTACTS · TAP TO CALL',
                  style: TextStyle(
                    color: _redAlert,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 8),
                ...msg.contacts.map(
                  (contact) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _buildContactCard(context, contact),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildRateLimitCard(BuildContext context, GuideMessage msg) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _amberBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _amberBorder, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.access_time_rounded,
                size: 17,
                color: _amberIcon,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Guide question limit reached',
                  style: TextStyle(
                    color: _amberIcon,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            msg.text,
            style: TextStyle(
              color: _darkHeading,
              fontSize: 12.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.surface,
                    foregroundColor: _amberIcon,
                    side: BorderSide(color: _amberBorder),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const EvacuationCentersScreen(),
                      ),
                    );
                  },
                  child: const Text(
                    'Evacuation Centers',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.surface,
                    foregroundColor: _amberIcon,
                    side: BorderSide(color: _amberBorder),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const PreparednessTipsScreen(),
                      ),
                    );
                  },
                  child: const Text(
                    'Preparedness Tips',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildContactCard(BuildContext context, Map<String, dynamic> contact) {
    final name = contact['name']?.toString() ?? 'Emergency Hotline';
    final phone =
        (contact['phone_number'] ?? contact['phone'])?.toString().trim() ?? '';
    final category = contact['category']?.toString().trim() ?? '';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.softRedBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (category.isNotEmpty)
                  Text(
                    category.toUpperCase(),
                    style: const TextStyle(
                      color: _primaryBlue,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                Text(
                  name,
                  style: TextStyle(
                    color: _darkHeading,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (phone.isNotEmpty)
                  Text(
                    phone,
                    style: const TextStyle(
                      color: _redAlert,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: _redAlert,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: phone.isEmpty ? null : () => launchPhoneCall(context, phone),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.call_rounded, size: 14, color: Colors.white),
                    SizedBox(width: 5),
                    Text(
                      'Call',
                      style: TextStyle(
                        color: Colors.white,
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
    );
  }

  Widget _buildThinkingCard() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.softBlueBorder, width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                _ThinkingDots(),
                SizedBox(width: 9),
                Text(
                  'E-Sagip Guide is thinking...',
                  style: TextStyle(
                    color: _primaryBlue,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Checking official Barangay Santolan preparedness tips and advisories...',
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: 11.5,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              height: 8,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.elevatedSurface,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(height: 7),
            FractionallySizedBox(
              widthFactor: 0.65,
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                  color: AppColors.elevatedSurface,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputBar({
    required int charCount,
    required bool isThinking,
    required bool canSend,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.border),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: _inputController,
                  enabled: !isThinking,
                  maxLines: 3,
                  minLines: 1,
                  textInputAction: TextInputAction.send,
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(
                      GuideController.maxQuestionLength,
                    ),
                  ],
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _sendQuestion(),
                  decoration: InputDecoration(
                    hintText: 'Ask about floods, evacuation, or app help...',
                    hintStyle: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 13,
                    ),
                    filled: true,
                    fillColor: AppColors.background,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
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
                      borderSide: const BorderSide(color: _primaryBlue),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 44,
                height: 44,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _primaryBlue,
                    disabledBackgroundColor: AppColors.disabledBg,
                    disabledForegroundColor: AppColors.disabledFg,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: canSend ? () => _sendQuestion() : null,
                  child: const Icon(Icons.send_rounded, size: 19),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Answered from official BDRRMC Santolan sources',
                  style: TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 10.5,
                  ),
                ),
              ),
              Text(
                '$charCount/${GuideController.maxQuestionLength}',
                style: TextStyle(
                  color: charCount >= GuideController.maxQuestionLength
                      ? _redAlert
                      : const Color(0xFF94A3B8),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ThinkingDots extends StatefulWidget {
  const _ThinkingDots();

  @override
  State<_ThinkingDots> createState() => _ThinkingDotsState();
}

class _ThinkingDotsState extends State<_ThinkingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, _) {
        final activeIndex = (_controller.value * 3).floor() % 3;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (index) {
            final isActive = index == activeIndex;
            final isNext = index == (activeIndex + 1) % 3;
            final color = isActive
                ? const Color(0xFF2563EB)
                : isNext
                    ? const Color(0xFF60A5FA)
                    : AppColors.softBlueBorder;
            return Padding(
              padding: EdgeInsets.only(right: index < 2 ? 4 : 0),
              child: Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
