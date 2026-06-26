import 'package:dio/dio.dart';

import '../models/models.dart';

enum AgentIntent {
  explainMove('explain_move'),
  overlay('overlay'),
  analogs('analogs');

  const AgentIntent(this.wireName);

  final String wireName;
}

final class AgentRequest {
  const AgentRequest({
    required this.marketId,
    required this.intent,
    required this.question,
    this.activeLayers = const <String>[],
    this.context = const <String, Object?>{},
  });

  final String marketId;
  final AgentIntent intent;
  final String question;
  final List<String> activeLayers;
  final Map<String, Object?> context;

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'marketId': marketId,
      'intent': intent.wireName,
      'question': question,
      'activeLayers': activeLayers,
      'context': context,
    };
  }
}

abstract interface class AgentGateway {
  Future<DashboardSpec> ask(AgentRequest request);
}

final class AgentClient implements AgentGateway {
  AgentClient({Dio? dio, String baseUrl = 'http://127.0.0.1:8787'})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: baseUrl,
              connectTimeout: const Duration(seconds: 8),
              receiveTimeout: const Duration(seconds: 18),
              headers: const <String, Object?>{
                'content-type': 'application/json',
              },
            ),
          );

  final Dio _dio;

  @override
  Future<DashboardSpec> ask(AgentRequest request) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/agent',
        data: request.toJson(),
      );
      final data = response.data;
      if (data == null) {
        throw StateError('Agent returned an empty response.');
      }
      return DashboardSpec.fromJson(data);
    } on DioException catch (error) {
      final message = _agentErrorMessage(error);
      throw StateError(message);
    }
  }

  String _agentErrorMessage(DioException error) {
    final data = error.response?.data;
    if (data case {'error': {'message': final String message}}) {
      return message;
    }
    if (data case {'message': final String message}) {
      return message;
    }
    return error.message ?? 'Agent request failed.';
  }
}
