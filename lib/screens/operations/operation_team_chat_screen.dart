import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/api_exception.dart';
import '../../data/auth_controller.dart';
import '../../data/operation_comms_repository.dart';
import '../../theme/app_colors.dart';
import '../../widgets/skeleton_loader.dart';

class OperationTeamChatScreen extends StatefulWidget {
  final int operationId;
  final String operationTitle;
  final OperationCommsRepository? repository;

  const OperationTeamChatScreen({
    super.key,
    required this.operationId,
    required this.operationTitle,
    this.repository,
  });

  @override
  State<OperationTeamChatScreen> createState() =>
      _OperationTeamChatScreenState();
}

class _OperationTeamChatScreenState extends State<OperationTeamChatScreen> {
  static const _primaryBlue = Color(0xFF2563EB);

  late final OperationCommsRepository _repository;
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<Map<String, dynamic>> _updates = [];
  List<Map<String, dynamic>> _messages = [];
  bool _isLocked = false;
  bool _isLoading = true;
  bool _isSending = false;
  String? _error;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? OperationCommsRepository();
    _loadInitial();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 8),
      (_) => _pollNewMessages(),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  int? get _lastMessageId {
    if (_messages.isEmpty) return null;
    final id = _messages.last['id'];
    return id is num ? id.toInt() : null;
  }

  Future<void> _loadInitial() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        _repository.fetchUpdates(widget.operationId),
        _repository.fetchMessages(widget.operationId),
      ]);
      if (!mounted) return;
      final updates = results[0] as List<Map<String, dynamic>>;
      final msgRes = results[1] as OperationMessagesResult;
      setState(() {
        _updates = updates;
        _messages = msgRes.messages;
        _isLocked = msgRes.isLocked;
        _isLoading = false;
      });
      _scrollToBottom();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load operation updates and team chat.';
        _isLoading = false;
      });
    }
  }

  Future<void> _pollNewMessages() async {
    if (!mounted || _isLoading) return;
    try {
      final res = await _repository.fetchMessages(
        widget.operationId,
        afterId: _lastMessageId,
      );
      if (!mounted) return;
      if (res.messages.isNotEmpty || res.isLocked != _isLocked) {
        final existingIds =
            _messages.map((m) => (m['id'] as num?)?.toInt()).toSet();
        final fresh = res.messages
            .where((m) => !existingIds.contains((m['id'] as num?)?.toInt()))
            .toList();
        setState(() {
          _messages = [..._messages, ...fresh];
          _isLocked = res.isLocked;
        });
        if (fresh.isNotEmpty) {
          _scrollToBottom();
        }
      }
    } catch (_) {
      // Non-fatal background poll error
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending || _isLocked) return;

    setState(() => _isSending = true);
    try {
      final created = await _repository.sendMessage(widget.operationId, text);
      if (!mounted) return;
      _messageController.clear();
      setState(() {
        if (created.isNotEmpty) {
          _messages = [..._messages, created];
        }
        _isSending = false;
      });
      _scrollToBottom();
      if (created.isEmpty) {
        await _pollNewMessages();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSending = false;
        if (e.statusCode == 409) {
          _isLocked = true;
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not send message. Try again.')),
      );
    }
  }

  String _formatTime(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    final dt = DateTime.tryParse(raw)?.toLocal();
    if (dt == null) return '';
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    int? currentUserId;
    try {
      final user = context.read<AuthController>().user;
      currentUserId = (user?['id'] as num?)?.toInt();
    } on ProviderNotFoundException {
      currentUserId = null;
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(12, 8, 16, 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Back',
                    icon: Icon(
                      Icons.arrow_back_rounded,
                      color: AppColors.darkHeading,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Operation › Updates & Team Chat',
                          style: TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          widget.operationTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.darkHeading,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Refresh',
                    icon: Icon(
                      Icons.refresh_rounded,
                      color: AppColors.darkHeading,
                    ),
                    onPressed: _loadInitial,
                  ),
                ],
              ),
            ),

            // Pinned Coordinator Updates
            if (_updates.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                decoration: BoxDecoration(
                  color: AppColors.softBlueBg,
                  border: Border(
                    bottom: BorderSide(color: AppColors.softBlueBorder),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.push_pin_rounded,
                          size: 14,
                          color: AppColors.softBlueFg,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'COORDINATOR UPDATES (${_updates.length})',
                          style: TextStyle(
                            color: AppColors.softBlueFg,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ..._updates.take(2).map((u) {
                      final title = u['title']?.toString().trim() ?? '';
                      final body = u['body']?.toString().trim() ?? '';
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          title.isNotEmpty ? '$title: $body' : body,
                          style: TextStyle(
                            color: AppColors.primaryText,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            height: 1.35,
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),

            // Chat Messages
            Expanded(
              child: _buildMessagesList(currentUserId),
            ),

            // Locked banner or Composer
            if (_isLocked)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: AppColors.elevatedSurface,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 16,
                      color: AppColors.secondaryText,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Team chat is locked because this operation has ended or closed.',
                        style: TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        maxLength: 500,
                        minLines: 1,
                        maxLines: 3,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendMessage(),
                        decoration: InputDecoration(
                          counterText: '',
                          hintText: 'Message your operation team...',
                          filled: true,
                          fillColor: AppColors.elevatedSurface,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: AppColors.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: AppColors.border),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 46,
                      height: 46,
                      child: ElevatedButton(
                        onPressed: _isSending ? null : _sendMessage,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primaryBlue,
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: _isSending
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.send_rounded, size: 20),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessagesList(int? currentUserId) {
    if (_isLoading && _messages.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          SkeletonBox(width: 220, height: 54, borderRadius: 16),
          SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: SkeletonBox(width: 200, height: 54, borderRadius: 16),
          ),
        ],
      );
    }

    if (_error != null && _messages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.forum_outlined,
                size: 44,
                color: AppColors.secondaryText,
              ),
              const SizedBox(height: 10),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.darkHeading,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: _loadInitial,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryBlue,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_messages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.chat_bubble_outline_rounded,
                size: 42,
                color: AppColors.secondaryText,
              ),
              const SizedBox(height: 10),
              Text(
                'No team messages yet',
                style: TextStyle(
                  color: AppColors.darkHeading,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Coordinate with fellow volunteers and BDRRMC admins assigned to this operation.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      itemCount: _messages.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final msg = _messages[index];
        final userId = (msg['user_id'] as num?)?.toInt() ??
            (msg['user'] is Map ? (msg['user']['id'] as num?)?.toInt() : null);
        final isMine = currentUserId != null && userId == currentUserId;
        final senderName = msg['user_name']?.toString() ??
            (msg['user'] is Map ? msg['user']['name']?.toString() : null) ??
            'Volunteer';
        final senderRole = msg['user_role']?.toString() ??
            (msg['user'] is Map ? msg['user']['role']?.toString() : null) ??
            '';
        final isAdmin = senderRole == 'admin' || senderRole == 'superadmin';
        final body = msg['body']?.toString() ?? '';
        final time = _formatTime(msg['created_at']?.toString());

        return Align(
          alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.78,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isMine ? _primaryBlue : AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: isMine ? null : Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isMine)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            senderName,
                            style: TextStyle(
                              color: isAdmin
                                  ? AppColors.softBlueFg
                                  : AppColors.darkHeading,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (isAdmin) ...[
                            const SizedBox(width: 5),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.softBlueBg,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                'BDRRMC',
                                style: TextStyle(
                                  color: AppColors.softBlueFg,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  Text(
                    body,
                    style: TextStyle(
                      color: isMine ? Colors.white : AppColors.primaryText,
                      fontSize: 13.5,
                      height: 1.35,
                    ),
                  ),
                  if (time.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      time,
                      style: TextStyle(
                        color: isMine
                            ? Colors.white.withValues(alpha: 0.75)
                            : AppColors.secondaryText,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
