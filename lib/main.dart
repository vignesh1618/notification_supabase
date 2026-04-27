import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://vivpeqznzkjgwvekjfnu.supabase.co',
    anonKey: 'sb_publishable_AwJdE7Nawx6SY8idhZpGTw_62Z47k4W',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: ChatPage(),
    );
  }
}

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final supabase = Supabase.instance.client;
  final TextEditingController controller = TextEditingController();

  List messages = [];
  String lastMessageId = ""; // duplicate snackbar avoid

  @override
  void initState() {
    super.initState();
    listenMessages();
  }

  void listenMessages() {
    supabase
        .from('messages')
        .stream(primaryKey: ['id'])
        .order('created_at')
        .listen(
      (data) {
        setState(() {
          messages = data;
        });

        // 🔔 Notification (only new message)
        if (data.isNotEmpty) {
          final lastMsg = data.last;

          if (lastMsg['id'] != lastMessageId) {
            lastMessageId = lastMsg['id'];

            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("New message: ${lastMsg['text']}"),
                  duration: const Duration(seconds: 2),
                ),
              );
            }
          }
        }
      },
      onError: (error) {
        debugPrint("Realtime Error: $error");
      },
    );
  }

  void sendMessage() async {
    final text = controller.text.trim();
    if (text.isEmpty) return;

    try {
      await supabase.from('messages').insert({
        'text': text,
        'created_at': DateTime.now().toIso8601String(),
      });

      controller.clear();
    } catch (e) {
      debugPrint("Insert Error: $e");

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to send message ❌")),
        );
      }
    }
  }

  Widget messageBubble(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.red.shade100,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(text),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Realtime Chat"),
        backgroundColor: Colors.red,
      ),
      body: Column(
        children: [
          Expanded(
            child: messages.isEmpty
                ? const Center(child: Text("No messages"))
                : ListView.builder(
                    reverse: true,
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final msg = messages[messages.length - 1 - index];

                      return messageBubble(msg['text'] ?? '');
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    decoration: const InputDecoration(
                      hintText: "Type message...",
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: Colors.red,
                  child: IconButton(
                    onPressed: sendMessage,
                    icon: const Icon(Icons.send, color: Colors.white),
                  ),
                )
              ],
            ),
          )
        ],
      ),
    );
  }
}