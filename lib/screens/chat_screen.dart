import 'package:flutter/material.dart';
import '../models/document_model.dart';
import '../models/message_model.dart';
import '../services/groq_service.dart';
import '../services/supabase_service.dart';
import '../theme/colors.dart';
import '../widgets/badges.dart';

class ChatScreen extends StatefulWidget {
  final DocumentModel document;
  const ChatScreen({super.key, required this.document});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _db = SupabaseService();
  final _ai = GroqService();
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();

  List<MessageModel> _msgs = [];
  bool _loadingHistory = true;
  bool _thinking = false;

  static const _chips = [
    'Summarize this document',
    'What are the key topics?',
    'Explain the main concept',
    'Give me 5 quiz questions',
  ];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    setState(() => _loadingHistory = true);
    try {
      final msgs = await _db.fetchMessages(widget.document.id);
      setState(() => _msgs = msgs);
      _scrollDown();
    } catch (e) {
      _err('Could not load history: $e');
    } finally {
      setState(() => _loadingHistory = false);
    }
  }

  Future<void> _send(String text) async {
    final q = text.trim();
    if (q.isEmpty || _thinking) return;
    _ctrl.clear();
    setState(() => _thinking = true);

    try {
      // Save user message
      final userMsg = await _db.saveMessage(
          documentId: widget.document.id, role: 'user', content: q);
      setState(() => _msgs.add(userMsg));
      _scrollDown();

      // Call Groq
      final answer = await _ai.askQuestion(
        documentContent: widget.document.content,
        question: q,
        history: _msgs.where((m) => m.id != userMsg.id).toList(),
      );

      // Save AI message
      final aiMsg = await _db.saveMessage(
          documentId: widget.document.id, role: 'ai', content: answer);
      setState(() => _msgs.add(aiMsg));
      _scrollDown();
    } catch (e) {
      _err('Error: $e');
    } finally {
      setState(() => _thinking = false);
    }
  }

  Future<void> _clear() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: NQColors.surface,
        title: const Text('Clear history?',
            style: TextStyle(color: NQColors.text)),
        content: const Text('All messages will be deleted.',
            style: TextStyle(color: NQColors.text2)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel', style: TextStyle(color: NQColors.text3))),
          TextButton(onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Clear', style: TextStyle(color: NQColors.red))),
        ],
      ),
    );
    if (ok == true) {
      await _db.clearMessages(widget.document.id);
      setState(() => _msgs.clear());
    }
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  void _err(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(m), backgroundColor: NQColors.red));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NQColors.bg,
      body: SafeArea(child: Column(children: [

        // ── Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: const BoxDecoration(
            color: NQColors.surface,
            border: Border(bottom: BorderSide(color: NQColors.border)),
          ),
          child: Row(children: [
            NQIconBtn(label: '‹', onTap: () => Navigator.pop(context)),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: NQColors.surface2,
                  border: Border.all(color: NQColors.border),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(children: [
                  const Text('📄', style: TextStyle(fontSize: 14)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.document.name.replaceAll('.pdf', ''),
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12,
                          fontWeight: FontWeight.w500, color: NQColors.text),
                    ),
                  ),
                  Text('${widget.document.pages}p',
                      style: const TextStyle(fontSize: 10, color: NQColors.text3)),
                ]),
              ),
            ),
            const SizedBox(width: 10),
            NQIconBtn(label: '🗑', onTap: _clear),
          ]),
        ),

        // ── Messages
        Expanded(
          child: _loadingHistory
              ? const Center(child: CircularProgressIndicator(color: NQColors.accent))
              : _msgs.isEmpty
                  ? _Welcome(name: widget.document.name)
                  : ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.all(16),
                      itemCount: _msgs.length + (_thinking ? 1 : 0),
                      itemBuilder: (_, i) {
                        if (_thinking && i == _msgs.length) {
                          return const Padding(
                            padding: EdgeInsets.only(bottom: 16),
                            child: _Thinking(),
                          );
                        }
                        final m = _msgs[i];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: m.isUser
                              ? _UserBubble(text: m.content)
                              : _AiBubble(text: m.content),
                        );
                      },
                    ),
        ),

        // ── Input bar
        Container(
          color: NQColors.surface,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 20),
          child: Column(children: [
            // Quick chips (only when empty)
            if (_msgs.isEmpty) ...[
              SizedBox(
                height: 32,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _chips.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemBuilder: (_, i) => GestureDetector(
                    onTap: () => _send(_chips[i]),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                      decoration: BoxDecoration(
                        color: NQColors.surface2,
                        border: Border.all(color: NQColors.border),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(_chips[i],
                          style: const TextStyle(fontSize: 11, color: NQColors.text2)),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],

            // Text field row
            Container(
              padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
              decoration: BoxDecoration(
                color: NQColors.bg2,
                border: Border.all(color: NQColors.border2, width: 1.5),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    style: const TextStyle(fontSize: 14, color: NQColors.text),
                    decoration: const InputDecoration(
                      hintText: 'Ask from your notes...',
                      hintStyle: TextStyle(color: NQColors.text3, fontSize: 14),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                    onSubmitted: _send,
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => _send(_ctrl.text),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 34, height: 34,
                    decoration: BoxDecoration(
                      color: _thinking ? NQColors.surface2 : NQColors.accent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: _thinking
                        ? const Center(child: SizedBox(width: 14, height: 14,
                            child: CircularProgressIndicator(
                                color: NQColors.accent2, strokeWidth: 2)))
                        : const Center(child: Text('➤', style: TextStyle(fontSize: 14))),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      ])),
    );
  }
}

// ── Welcome
class _Welcome extends StatelessWidget {
  final String name;
  const _Welcome({required this.name});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _AiAvatar(),
        const SizedBox(width: 8),
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            decoration: BoxDecoration(
              color: NQColors.surface,
              border: Border.all(color: NQColors.border),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(14), topRight: Radius.circular(14),
                bottomRight: Radius.circular(14), bottomLeft: Radius.circular(3),
              ),
            ),
            child: Text(
              'Hi! I\'ve loaded "${name.replaceAll('.pdf', '')}". '
              'Ask me anything and I\'ll answer based only on this document!',
              style: const TextStyle(fontSize: 13, color: NQColors.text, height: 1.55),
            ),
          ),
        ),
      ]),
    );
  }
}

// ── AI bubble
class _AiBubble extends StatelessWidget {
  final String text;
  const _AiBubble({required this.text});
  @override
  Widget build(BuildContext context) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _AiAvatar(),
      const SizedBox(width: 8),
      Flexible(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
          decoration: BoxDecoration(
            color: NQColors.surface,
            border: Border.all(color: NQColors.border),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(14), topRight: Radius.circular(14),
              bottomRight: Radius.circular(14), bottomLeft: Radius.circular(3),
            ),
          ),
          child: Text(text,
              style: const TextStyle(fontSize: 13, color: NQColors.text, height: 1.55)),
        ),
      ),
    ]);
  }
}

// ── User bubble
class _UserBubble extends StatelessWidget {
  final String text;
  const _UserBubble({required this.text});
  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: const BoxDecoration(
          color: NQColors.accent,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(14), topRight: Radius.circular(14),
            bottomLeft: Radius.circular(14), bottomRight: Radius.circular(3),
          ),
        ),
        child: Text(text,
            style: const TextStyle(fontSize: 13, color: Colors.white, height: 1.55)),
      ),
    );
  }
}

// ── Thinking bubble with animated dots
class _Thinking extends StatelessWidget {
  const _Thinking();
  @override
  Widget build(BuildContext context) {
    return Row(children: [
      _AiAvatar(),
      const SizedBox(width: 8),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: BoxDecoration(
          color: NQColors.surface,
          border: Border.all(color: NQColors.border),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Row(mainAxisSize: MainAxisSize.min, children: [
          _Dot(delay: 0),
          SizedBox(width: 4),
          _Dot(delay: 200),
          SizedBox(width: 4),
          _Dot(delay: 400),
        ]),
      ),
    ]);
  }
}

class _AiAvatar extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: 26, height: 26,
    decoration: BoxDecoration(
      color: NQColors.accentL,
      border: Border.all(color: NQColors.accentB),
      shape: BoxShape.circle,
    ),
    child: const Center(child: Text('🤖', style: TextStyle(fontSize: 13))),
  );
}

class _Dot extends StatefulWidget {
  final int delay;
  const _Dot({required this.delay});
  @override
  State<_Dot> createState() => _DotState();
}

class _DotState extends State<_Dot> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 500))
        ..repeat(reverse: true);
  late final Animation<double> _a = Tween(begin: 0.2, end: 1.0).animate(_c);

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _a,
    child: Container(width: 7, height: 7,
        decoration: const BoxDecoration(color: NQColors.accent2, shape: BoxShape.circle)),
  );
}