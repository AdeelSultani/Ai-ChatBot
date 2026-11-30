import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class Message {
  final String text;
  final bool isUser;
  final bool isError; // error messages are not sent back to the API as history
  Message(this.text, this.isUser, {this.isError = false});
}

class ChatProvider extends ChangeNotifier {
  // For testing only: paste your own API key here (inside the quotes).
  // Remove it before pushing the code to GitHub.
  static const _apiKey = 'GEMINI_API_KEY';

  // The model name is part of the URL. Change it here if Google renames it.
  static const _url =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash:generateContent';

  final List<Message> messages = [];
  bool isLoading = false;

  Future<void> sendMessage(String text) async {
    if (text.trim().isEmpty || isLoading) return;

    // 1) Add the user's message and refresh the UI
    messages.add(Message(text.trim(), true));
    isLoading = true;
    notifyListeners();

    // Stop early if the key was not pasted
    if (_apiKey.isEmpty || _apiKey == 'PASTE_YOUR_API_KEY_HERE') {
      messages.add(Message(
          'API key is missing. Paste your key in chat_provider.dart.',
          false,
          isError: true));
      isLoading = false;
      notifyListeners();
      return;
    }

    try {
      // 2) Send the query: full chat history so the bot remembers context
      final body = jsonEncode({
        'contents': messages
            .where((m) => !m.isError)
            .map((m) => {
                  'role': m.isUser ? 'user' : 'model',
                  'parts': [
                    {'text': m.text}
                  ],
                })
            .toList(),
      });

      final response = await http.post(
        Uri.parse(_url),
        headers: {
          'Content-Type': 'application/json',
          'x-goog-api-key': _apiKey,
        },
        body: body,
      );

      // 3) Read the response
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        // The reply text is at: candidates -> content -> parts -> text
        final reply = data['candidates'][0]['content']['parts'][0]['text'];
        messages.add(Message(reply, false));
      } else {
        // Show only the short error message instead of the full JSON
        String msg = 'Error ${response.statusCode}';
        try {
          msg += ': ${jsonDecode(response.body)['error']['message']}';
        } catch (_) {}
        messages.add(Message(msg, false, isError: true));
      }
    } catch (e) {
      messages.add(Message(
          'Something went wrong. Please check your internet and try again.',
          false,
          isError: true));
    }

    // 4) Stop loading and refresh the UI
    isLoading = false;
    notifyListeners();
  }
}