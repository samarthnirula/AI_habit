import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:momentum_app/features/ai/state/ai_chat_provider.dart';

class AiAssistantScreen extends ConsumerStatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  ConsumerState<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends ConsumerState<AiAssistantScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  bool _sending = false;

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;

    _controller.clear();

    setState(() {
      _sending = true;
    });

    try {
      await ref.read(aiChatProvider.notifier).sendMessage(text);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to send message: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
        });
      }
    }

    await _scrollToBottom();
  }

  Future<void> _scrollToBottom() async {
    await Future.delayed(const Duration(milliseconds: 80));
    if (!_scrollController.hasClients) return;

    await _scrollController.animateTo(
      _scrollController.position.maxScrollExtent + 140,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  void _fillQuickPrompt(String value) {
    _controller.text = value;
    _controller.selection = TextSelection.fromPosition(
      TextPosition(offset: _controller.text.length),
    );
    setState(() {});
  }

  List<_CompactTaskLine> _extractCompactTaskLines(String text) {
    final lines = text
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .map((e) => e.replaceFirst(RegExp(r'^[-*•]\s*'), ''))
        .map((e) => e.replaceFirst(RegExp(r'^\d+[.)]\s*'), ''))
        .toList();

    final result = <_CompactTaskLine>[];

    for (final line in lines) {
      if (line.length < 5) continue;

      final normalized = line.replaceAll(' - ', ' — ');
      if (!normalized.contains('—')) continue;

      final parts = normalized.split('—').map((e) => e.trim()).toList();
      if (parts.length >= 2) {
        result.add(
          _CompactTaskLine(
            title: parts.first,
            meta: parts.sublist(1).join(' • '),
          ),
        );
      }
    }

    return result;
  }

  @override
  Widget build(BuildContext context) {
    final messages = ref.watch(aiChatProvider);

    final latestAssistant = messages.isEmpty
        ? null
        : messages.lastWhere(
            (m) => !m.isUser,
            orElse: () => messages.first,
          );

    final latestCompactTasks = latestAssistant == null || latestAssistant.isUser
        ? <_CompactTaskLine>[]
        : _extractCompactTaskLines(latestAssistant.text);

    return Scaffold(
      backgroundColor: const Color(0xFF101321),
      appBar: AppBar(
        title: const Text(
          'AI Planner',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            onPressed: () async {
              await ref.read(aiChatProvider.notifier).clearChat();
            },
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF6C63FF),
                  Color(0xFF8E7CFF),
                ],
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6C63FF).withValues(alpha: 0.22),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Talk naturally',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Short, smart planning help.',
                  style: TextStyle(
                    color: Colors.white,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              children: [
                _QuickChip(
                  label: 'Plan my week',
                  onTap: () => _fillQuickPrompt('Plan my week'),
                ),
                _QuickChip(
                  label: 'Plan my day',
                  onTap: () => _fillQuickPrompt('Plan my day'),
                ),
                _QuickChip(
                  label: 'What next?',
                  onTap: () => _fillQuickPrompt('What should I do next?'),
                ),
                _QuickChip(
                  label: 'Reschedule missed',
                  onTap: () => _fillQuickPrompt('Reschedule my missed tasks'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final message = messages[index];
                final isUser = message.isUser;
                final compactTasks =
                    isUser ? <_CompactTaskLine>[] : _extractCompactTaskLines(message.text);

                if (!isUser && compactTasks.length >= 2) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _CompactAssistantCard(
                      title: 'Suggested plan',
                      tasks: compactTasks,
                    ),
                  );
                }

                return Align(
                  alignment:
                      isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    constraints: const BoxConstraints(maxWidth: 320),
                    decoration: BoxDecoration(
                      color: isUser
                          ? const Color(0xFF6C63FF)
                          : Colors.white.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isUser
                            ? Colors.transparent
                            : Colors.white.withValues(alpha: 0.06),
                      ),
                    ),
                    child: isUser
                        ? Text(
                            message.text,
                            style: const TextStyle(height: 1.35),
                          )
                        : _SimpleMarkdownText(text: message.text),
                  ),
                );
              },
            ),
          ),
          if (latestCompactTasks.isNotEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Latest plan',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...latestCompactTasks.take(4).map(
                        (task) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _CompactTaskRow(task: task),
                        ),
                      ),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _scrollToBottom,
                          child: const Text('Jump to latest'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => context.go('/plan'),
                          child: const Text('View schedule'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        hintText: 'Message your AI planner...',
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 96,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: _sending ? null : _send,
                      child: Text(_sending ? '...' : 'Send'),
                    ),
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

class _SimpleMarkdownText extends StatelessWidget {
  const _SimpleMarkdownText({
    required this.text,
  });

  final String text;

  @override
  Widget build(BuildContext context) {
    final lines = text.split('\n');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: lines.map((line) {
        final trimmed = line.trim();

        if (trimmed.isEmpty) {
          return const SizedBox(height: 6);
        }

        final isBullet = trimmed.startsWith('- ') || trimmed.startsWith('• ');
        final content = isBullet ? trimmed.substring(2).trim() : trimmed;

        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isBullet) ...[
                const Padding(
                  padding: EdgeInsets.only(top: 3),
                  child: Text(
                    '• ',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
              Expanded(
                child: RichText(
                  text: TextSpan(
                    children: _parseBold(content),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      height: 1.35,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  List<TextSpan> _parseBold(String input) {
    final spans = <TextSpan>[];
    final regex = RegExp(r'\*\*(.*?)\*\*');
    int currentIndex = 0;

    for (final match in regex.allMatches(input)) {
      if (match.start > currentIndex) {
        spans.add(
          TextSpan(text: input.substring(currentIndex, match.start)),
        );
      }

      spans.add(
        TextSpan(
          text: match.group(1) ?? '',
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      );

      currentIndex = match.end;
    }

    if (currentIndex < input.length) {
      spans.add(
        TextSpan(text: input.substring(currentIndex)),
      );
    }

    if (spans.isEmpty) {
      spans.add(TextSpan(text: input));
    }

    return spans;
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        backgroundColor: Colors.white.withValues(alpha: 0.08),
        side: BorderSide(
          color: Colors.white.withValues(alpha: 0.08),
        ),
        label: Text(label),
        onPressed: onTap,
      ),
    );
  }
}

class _CompactAssistantCard extends StatelessWidget {
  const _CompactAssistantCard({
    required this.title,
    required this.tasks,
  });

  final String title;
  final List<_CompactTaskLine> tasks;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 10),
          ...tasks.take(6).map(
                (task) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _CompactTaskRow(task: task),
                ),
              ),
        ],
      ),
    );
  }
}

class _CompactTaskRow extends StatelessWidget {
  const _CompactTaskRow({
    required this.task,
  });

  final _CompactTaskLine task;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFF8E7CFF),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  task.meta,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactTaskLine {
  const _CompactTaskLine({
    required this.title,
    required this.meta,
  });

  final String title;
  final String meta;
}