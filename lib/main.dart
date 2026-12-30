import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const MiniAI());

class MiniAI extends StatelessWidget {
  const MiniAI({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Mini-ai',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
          useMaterial3: true,
        ),
        home: const ChatPage(),
      );
}

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final input = TextEditingController();
  final keyInput = TextEditingController();
  final messages = <Map<String, String>>[
    {
      'role': 'assistant',
      'text': 'မင်္ဂလာပါ။ Settings ထဲမှာ Groq API key ထည့်ပြီး မေးခွန်းမေးနိုင်ပါတယ်။'
    }
  ];
  String apiKey = '';
  bool loading = false;

  @override
  void initState() {
    super.initState();
    loadKey();
  }

  Future<void> loadKey() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => apiKey = prefs.getString('groq_key') ?? '');
  }

  Future<void> saveKey(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('groq_key', value.trim());
    setState(() => apiKey = value.trim());
  }

  Future<void> askAI() async {
    final text = input.text.trim();
    if (text.isEmpty || loading) return;

    setState(() {
      messages.add({'role': 'user', 'text': text});
      input.clear();
      loading = true;
    });

    if (apiKey.isEmpty) {
      setState(() {
        messages.add({
          'role': 'assistant',
          'text': 'အပေါ်ညာဘက် Settings ထဲမှာ Groq API key ထည့်ပါ။'
        });
        loading = false;
      });
      return;
    }

    try {
      final response = await http.post(
        Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': 'llama-3.1-8b-instant',
          'messages': [
            {
              'role': 'system',
              'content':
                  'You are Mini-ai, a helpful assistant. Reply in the user language, especially Burmese when Burmese is used.'
            },
            ...messages.map((m) => {
                  'role': m['role'] == 'assistant' ? 'assistant' : 'user',
                  'content': m['text'],
                }),
          ],
          'temperature': 0.7,
          'max_tokens': 700,
        }),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        final answer = data['choices'][0]['message']['content'] as String;
        setState(() => messages.add({'role': 'assistant', 'text': answer}));
      } else {
        setState(() => messages.add({
              'role': 'assistant',
              'text': 'Groq error (${response.statusCode}): ${data['error']?['message'] ?? 'Unknown error'}'
            }));
      }
    } catch (_) {
      setState(() => messages.add({
            'role': 'assistant',
            'text': 'Network error ဖြစ်နေပါတယ်။ Internet စစ်ပြီး ပြန်စမ်းပါ။'
          }));
    } finally {
      setState(() => loading = false);
    }
  }

  void showSettings() {
    keyInput.text = apiKey;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Groq API Settings'),
        content: TextField(
          controller: keyInput,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Groq API key',
            hintText: 'gsk_...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              saveKey(keyInput.text);
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Mini-ai'),
          centerTitle: true,
          actions: [
            IconButton(
              onPressed: showSettings,
              icon: const Icon(Icons.settings),
              tooltip: 'Groq API Settings',
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: messages.length + (loading ? 1 : 0),
                itemBuilder: (_, i) {
                  if (loading && i == messages.length) {
                    return const Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }
                  final message = messages[i];
                  final isUser = message['role'] == 'user';
                  return Align(
                    alignment: isUser
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(13),
                      constraints: const BoxConstraints(maxWidth: 330),
                      decoration: BoxDecoration(
                        color: isUser
                            ? Theme.of(context).colorScheme.primary
                            : Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        message['text']!,
                        style: TextStyle(
                          color: isUser ? Colors.white : Colors.black87,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: input,
                        onSubmitted: (_) => askAI(),
                        decoration: const InputDecoration(
                          hintText: 'မေးခွန်းရေးပါ...',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: askAI,
                      icon: const Icon(Icons.send),
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}
