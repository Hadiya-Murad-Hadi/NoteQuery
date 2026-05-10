import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';
import '../models/message_model.dart';

class GroqService {
  static const _url = 'https://api.groq.com/openai/v1/chat/completions';

  Future<String> askQuestion({
    required String documentContent,
    required String question,
    required List<MessageModel> history,
  }) async {
    final messages = <Map<String, String>>[];

    messages.add({
      'role': 'system',
      'content': 'You are a helpful study assistant. '
          'Answer questions ONLY based on the document below. '
          'Be concise. If the answer is not in the document say '
          '"I could not find that in the document."\n\n'
          '--- DOCUMENT ---\n$documentContent\n--- END ---',
    });

    for (final m in history) {
      messages.add({
        'role': m.isUser ? 'user' : 'assistant',
        'content': m.content,
      });
    }

    messages.add({'role': 'user', 'content': question});

    final res = await http.post(
      Uri.parse(_url),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${AppConfig.groqApiKey}',
      },
      body: jsonEncode({
        'model': AppConfig.groqModel,
        'messages': messages,
        'temperature': 0.3,
        'max_tokens': 512,
      }),
    );

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return (data['choices'][0]['message']['content'] as String).trim();
    } else {
      final err = jsonDecode(res.body);
      throw Exception('Groq ${res.statusCode}: ${err['error']['message']}');
    }
  }
}