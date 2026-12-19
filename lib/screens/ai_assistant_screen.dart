import 'package:flutter/material.dart';

import '../models/goal_plan.dart';
import '../models/run_record.dart';
import '../services/ai_service.dart';
import '../services/storage_service.dart';
import '../services/cloud_ai_service.dart';
import '../services/auth_service.dart';

class AIAssistantScreen extends StatefulWidget {
  const AIAssistantScreen({super.key});

  @override
  State<AIAssistantScreen> createState() => _AIAssistantScreenState();
}

class _AIAssistantScreenState extends State<AIAssistantScreen> {
  final StorageService storage = StorageService();
  final AIService aiService = AIService();
  final CloudAiService cloudAiService = CloudAiService();
  final AuthService authService = AuthService();

  final TextEditingController messageController = TextEditingController();
  final ScrollController scrollController = ScrollController();

  List<RunRecord> runs = [];
  GoalPlan goalPlan = GoalPlan.initial();

  final List<_ChatMessage> messages = [
    const _ChatMessage(
      text:
          'Hello! I am your RunMate intelligent coach. Ask me about your latest '
          'run, training, recovery, nutrition, or where to run.',
      isUser: false,
    ),
  ];

  bool isLoading = true;
  bool isReplying = false;

  @override
  void initState() {
    super.initState();
    loadRunningData();
  }

  Future<void> loadRunningData() async {
    try {
      final List<RunRecord> loadedRuns = await storage.loadRuns();
      final GoalPlan loadedGoal = await storage.loadGoalPlan();

      if (!mounted) return;

      setState(() {
        runs = loadedRuns;
        goalPlan = loadedGoal;
        isLoading = false;
      });
    } catch (error, stackTrace) {
      debugPrint('Unable to load AI Coach data: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      showMessage('Unable to load running data.');
    }
  }

  Future<void> sendMessage([String? quickQuestion]) async {
    final String question = (quickQuestion ?? messageController.text).trim();

    if (question.isEmpty || isReplying || isLoading) {
      return;
    }

    setState(() {
      messages.add(_ChatMessage(text: question, isUser: true));

      messageController.clear();
      isReplying = true;
    });

    scrollToBottom();

    String reply;

    try {
      final localReply = aiService.chatReply(
        message: question,
        runs: runs,
        goalPlan: goalPlan,
      );
      if (aiService.isVerifiedAnalysisQuestion(question)) {
        reply = localReply;
      } else {
        final user = authService.currentUser;
        if (user == null || user.isAnonymous) {
          throw StateError('Sign in before using cloud AI Coach.');
        }
        reply = await cloudAiService.ask(
          question: question,
          localAnalysis: aiService.buildVerifiedContext(
            runs: runs,
            goalPlan: goalPlan,
          ),
          conversation: messages
              .take(messages.length - 1)
              .toList()
              .reversed
              .take(8)
              .toList()
              .reversed
              .map(
                (message) => {
                  'role': message.isUser ? 'user' : 'assistant',
                  'text': message.text,
                },
              )
              .toList(),
        );
      }
    } catch (error, stackTrace) {
      debugPrint('AI Coach reply failed: $error');
      debugPrintStack(stackTrace: stackTrace);

      reply = 'I could not reach the cloud AI Coach just now. Please check your '
          'internet connection and try this question again. Your saved running '
          'data is safe.';
    }

    if (!mounted) return;

    setState(() {
      messages.add(_ChatMessage(text: reply, isUser: false));

      isReplying = false;
    });

    scrollToBottom();
  }

  void scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!scrollController.hasClients) return;

      scrollController.animateTo(
        scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  void showMessage(String text) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Widget buildHeaderCard() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [Color(0xFF00F5A0), Color(0xFF00D9F5)],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.cyanAccent.withValues(alpha: 0.20),
            blurRadius: 18,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.smart_toy_outlined,
              color: Colors.black,
              size: 30,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Hybrid AI Coach',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  runs.isEmpty
                      ? 'Complete a run to unlock personalized analysis.'
                      : '${runs.length} run record(s) available for analysis.',
                  style: const TextStyle(color: Colors.black87, height: 1.3),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildQuickQuestions() {
    const List<String> questions = [
      'Analyse my latest run',
      'How is my pace?',
      'Was my pace consistent?',
      'How is my cadence?',
      'How many steps did I take?',
      'Am I on track for my goal?',
      'Should I rest today?',
      'What should I eat after running?',
      'Where should I run near me?',
    ];

    return SizedBox(
      height: 44,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: questions.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          return ActionChip(
            label: Text(questions[index]),
            onPressed: isReplying || isLoading
                ? null
                : () => sendMessage(questions[index]),
          );
        },
      ),
    );
  }

  Widget buildMessageBubble(_ChatMessage message) {
    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.82,
        ),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: message.isUser
              ? Colors.cyanAccent.withValues(alpha: 0.16)
              : const Color(0xFF141A2E),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(message.isUser ? 18 : 4),
            bottomRight: Radius.circular(message.isUser ? 4 : 18),
          ),
          border: Border.all(
            color: message.isUser
                ? Colors.cyanAccent.withValues(alpha: 0.45)
                : Colors.purpleAccent.withValues(alpha: 0.25),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.isUser ? 'You' : 'RunMate Coach',
              style: TextStyle(
                color: message.isUser ? Colors.cyanAccent : Colors.purpleAccent,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message.text,
              style: const TextStyle(color: Colors.white, height: 1.45),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildLoadingBubble() {
    return const Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: EdgeInsets.only(bottom: 14),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 10),
            Text('Thinking with verified RunMate data...'),
          ],
        ),
      ),
    );
  }

  Widget buildInputArea() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: const BoxDecoration(
        color: Color(0xFF0D1324),
        boxShadow: [BoxShadow(color: Colors.black38, blurRadius: 10)],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: messageController,
              enabled: !isLoading && !isReplying,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              decoration: InputDecoration(
                hintText: 'Ask me anything about running...',
                filled: true,
                fillColor: const Color(0xFF141A2E),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 13,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide.none,
                ),
              ),
              onSubmitted: (_) => sendMessage(),
            ),
          ),
          const SizedBox(width: 10),
          IconButton.filled(
            onPressed: isLoading || isReplying ? null : () => sendMessage(),
            icon: const Icon(Icons.send),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    messageController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Coach'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Refresh running data',
            onPressed: isLoading
                ? null
                : () async {
                    setState(() {
                      isLoading = true;
                    });

                    await loadRunningData();
                  },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            buildHeaderCard(),
            buildQuickQuestions(),
            const SizedBox(height: 10),
            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                      controller: scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: messages.length + (isReplying ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (isReplying && index == messages.length) {
                          return buildLoadingBubble();
                        }

                        return buildMessageBubble(messages[index]);
                      },
                    ),
            ),
            buildInputArea(),
          ],
        ),
      ),
    );
  }
}

class _ChatMessage {
  final String text;
  final bool isUser;

  const _ChatMessage({required this.text, required this.isUser});
}
