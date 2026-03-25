import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:momentum_app/data/models/ai_planner_task.dart';

class AiAssistantResponse {
  final String reply;
  final List<AiPlannerTask> tasks;

  const AiAssistantResponse({
    required this.reply,
    required this.tasks,
  });
}

class AiBackendService {
  static String get baseUrl {
    const override = String.fromEnvironment('AI_BACKEND_URL');

    if (override.isNotEmpty) {
      return override;
    }

    if (kIsWeb) {
      return 'http://localhost:3000';
    }

    if (Platform.isAndroid) {
      return 'http://10.0.2.2:3000';
    }

    if (Platform.isIOS || Platform.isMacOS) {
      return 'http://localhost:3000';
    }

    return 'http://localhost:3000';
  }

  Future<AiAssistantResponse> sendPlannerMessage({
    required String message,
    required String plannerContext,
  }) async {
    final uri = Uri.parse('$baseUrl/ai/chat');

    final response = await http.post(
      uri,
      headers: const {
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'message': message,
        'plannerContext': plannerContext,
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'AI backend error: ${response.statusCode} ${response.body}',
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final reply = decoded['reply'];
    final rawTasks = decoded['tasks'];

    if (reply is! String || reply.trim().isEmpty) {
      throw Exception('AI backend returned an invalid reply.');
    }

    final tasks = <AiPlannerTask>[];
    if (rawTasks is List) {
      for (final item in rawTasks) {
        if (item is Map<String, dynamic>) {
          tasks.add(AiPlannerTask.fromMap(item));
        } else if (item is Map) {
          tasks.add(AiPlannerTask.fromMap(Map<String, dynamic>.from(item)));
        }
      }
    }

    return AiAssistantResponse(
      reply: reply.trim(),
      tasks: tasks,
    );
  }
}