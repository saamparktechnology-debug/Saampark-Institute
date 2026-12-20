import 'package:material_ui/material_ui.dart';

import '../../../app/app_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localization.dart';
import '../../../core/services/student_portal_api.dart';
import '../../../shared/widgets/app_drawer.dart';

class AiDoubtSolverScreen extends StatefulWidget {
  const AiDoubtSolverScreen({super.key, this.onThemeModeChanged});

  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<AiDoubtSolverScreen> createState() => _AiDoubtSolverScreenState();
}

class _AiDoubtSolverScreenState extends State<AiDoubtSolverScreen> {
  final TextEditingController _msgCtrl = TextEditingController();
  bool _loading = true;
  bool _sending = false;
  String? _conversationId;
  List<Map<String, dynamic>> _messages = const [];

  @override
  void initState() {
    super.initState();
    _initChat();
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _initChat() async {
    setState(() => _loading = true);
    try {
      final convs = await StudentPortalApi.listAiConversations();
      if (convs.isNotEmpty) {
        final firstId = (convs.first['id'] ?? '').toString();
        final detail = await StudentPortalApi.getAiConversation(firstId);
        final msgs = detail['messages'] is List
            ? (detail['messages'] as List)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
            : <Map<String, dynamic>>[];
        if (!mounted) return;
        setState(() {
          _conversationId = firstId;
          _messages = msgs;
        });
      }
    } catch (_) {
      // Start fresh on send
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sendQuestion() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty || _sending) return;

    setState(() {
      _sending = true;
      _messages = [
        ..._messages,
        {'role': 'USER', 'content': text},
      ];
    });
    _msgCtrl.clear();

    try {
      String convId = _conversationId ?? '';
      if (convId.isEmpty) {
        final created = await StudentPortalApi.createAiConversation(
          title: text.length > 40 ? text.substring(0, 40) : text,
        );
        convId = (created['id'] ?? '').toString();
        _conversationId = convId;
      }

      await StudentPortalApi.sendAiDoubtMessage(
        conversationId: convId,
        question: text,
      );
      final detail = await StudentPortalApi.getAiConversation(convId);
      final msgs = detail['messages'] is List
          ? (detail['messages'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
          : _messages;
      if (!mounted) return;
      setState(() => _messages = msgs);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(StudentPortalApi.errorMessage(e))),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold(context),
      appBar: AppBar(
        title: Text(context.t('AI Doubt Solver')),
        actions: [
          IconButton(
            tooltip: context.t('New Chat'),
            icon: const Icon(Icons.add_comment_outlined),
            onPressed: () {
              setState(() {
                _conversationId = null;
                _messages = const [];
              });
            },
          ),
        ],
      ),
      drawer: AppDrawer(
        currentRoute: AppRouter.aiDoubts,
        onThemeModeChanged: widget.onThemeModeChanged,
      ),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _messages.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: const BoxDecoration(
                                  color: AppColors.softBlueBg,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 32,
                                  color: AppColors.navyPrimary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Ask Saampark AI Tutor',
                                style: TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.titleText(context),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Get instant step-by-step explanations for your course concepts and assignments.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.subText(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _messages.length,
                        itemBuilder: (_, i) {
                          final m = _messages[i];
                          final role =
                              (m['role'] ?? m['sender'] ?? 'USER').toString().toUpperCase();
                          final isUser = role == 'USER' || role == 'STUDENT';
                          final content =
                              (m['content'] ?? m['message'] ?? m['text'] ?? '').toString();

                          return Align(
                            alignment: isUser
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 11,
                              ),
                              constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.of(context).size.width * 0.8,
                              ),
                              decoration: BoxDecoration(
                                color: isUser
                                    ? AppColors.navyPrimary
                                    : AppColors.card(context),
                                borderRadius: BorderRadius.circular(16),
                                border: isUser
                                    ? null
                                    : Border.all(
                                        color: AppColors.cardOutline(context),
                                      ),
                              ),
                              child: Text(
                                content,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  height: 1.4,
                                  color: isUser
                                      ? Colors.white
                                      : AppColors.titleText(context),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              decoration: BoxDecoration(
                color: AppColors.card(context),
                border: Border(
                  top: BorderSide(color: AppColors.cardOutline(context)),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgCtrl,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendQuestion(),
                      decoration: InputDecoration(
                        hintText: context.t('Ask your study doubt...'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _sending ? null : _sendQuestion,
                    icon: _sending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
