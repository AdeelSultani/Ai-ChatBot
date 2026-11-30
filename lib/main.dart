import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'chat_provider.dart';

void main() {
  runApp(
    // Provides ChatProvider to the whole app
    ChangeNotifierProvider(
      create: (_) => ChatProvider(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
      ),
      home: const ChatScreen(),
    );
  }
}

// StatefulWidget keeps the controllers alive across rebuilds
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send() {
    context.read<ChatProvider>().sendMessage(_controller.text);
    _controller.clear();
  }

  // Scroll to the latest message whenever the list changes
  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: color.surfaceContainerLowest,
      appBar: AppBar(
        backgroundColor: color.primary,
        foregroundColor: Colors.white,
        title: const Row(
          children: [
            CircleAvatar(
              backgroundColor: Colors.white24,
              child: Icon(Icons.smart_toy, color: Colors.white),
            ),
            SizedBox(width: 10),
            Text('AI ChatBot'),
          ],
        ),
      ),
      // SafeArea keeps the input box above the gesture bar and keyboard
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Consumer<ChatProvider>(
                builder: (context, chat, _) {
                  _scrollToBottom();

                  // Empty state
                  if (chat.messages.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.chat_bubble_outline,
                              size: 64, color: color.primary),
                          const SizedBox(height: 12),
                          const Text('How can I help you?'),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(12),
                    // +1 for the "Typing..." bubble while waiting for the reply
                    itemCount: chat.messages.length + (chat.isLoading ? 1 : 0),
                    itemBuilder: (context, i) {
                      if (i == chat.messages.length) {
                        return const _Bubble(text: 'Typing...', isUser: false);
                      }
                      final m = chat.messages[i];
                      return _Bubble(
                          text: m.text, isUser: m.isUser, isError: m.isError);
                    },
                  );
                },
              ),
            ),

            // Input bar (bottom, rounded)
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
              decoration: const BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                      blurRadius: 6,
                      color: Colors.black12,
                      offset: Offset(0, -2)),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'Type your message...',
                        filled: true,
                        fillColor: Colors.grey.shade100,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: color.primary,
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white),
                      onPressed: _send,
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
}

// A single chat bubble: user on the right (colored), bot on the left (white)
class _Bubble extends StatelessWidget {
  final String text;
  final bool isUser;
  final bool isError;
  const _Bubble(
      {required this.text, required this.isUser, this.isError = false});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
        decoration: BoxDecoration(
          color: isError
              ? Colors.red.shade50
              : isUser
                  ? primary
                  : Colors.white,
          // One smaller corner makes it look like a real chat bubble
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isUser ? 18 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 18),
          ),
          boxShadow: const [BoxShadow(blurRadius: 3, color: Colors.black12)],
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 15,
            color: isError
                ? Colors.red.shade800
                : isUser
                    ? Colors.white
                    : Colors.black87,
          ),
        ),
      ),
    );
  }
}