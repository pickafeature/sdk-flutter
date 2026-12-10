import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:typed_data';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:http/http.dart' as http;

import '../services/api_service.dart' show ApiException, ApiService;
import 'support_models.dart';

/// Talks to the support chat endpoints. Every call carries the project's API
/// key plus this install's device ID and secret; the secret is what keeps one
/// device from reading another's conversation.
class SupportApi {
  final String baseUrl;
  final String apiKey;
  final String deviceId;
  final String deviceSecret;
  final http.Client _client;

  // Keep in sync with pubspec.yaml.
  static const sdkVersion = '1.2.1';

  /// Tests replace the network with this.
  @visibleForTesting
  static http.Client? clientOverride;

  SupportApi({
    required this.baseUrl,
    required this.apiKey,
    required this.deviceId,
    required this.deviceSecret,
    http.Client? client,
  }) : _client = client ?? clientOverride ?? http.Client();

  Map<String, String> get headers => {
    'Content-Type': 'application/json',
    'x-api-key': apiKey,
    'x-device-id': deviceId,
    'x-device-secret': deviceSecret,
    'x-sdk-version': sdkVersion,
  };

  String attachmentUrl(String id) => '$baseUrl/support/attachments/$id';

  Future<Map<String, dynamic>> _send(String method, String path, [Map<String, dynamic>? body]) async {
    final uri = Uri.parse('$baseUrl/support/$path');
    try {
      final response = method == 'GET'
          ? await _client.get(uri, headers: headers).timeout(const Duration(seconds: 20))
          : await _client
              .post(uri, headers: headers, body: jsonEncode(body ?? const {}))
              .timeout(const Duration(seconds: 30));
      Map<String, dynamic> json = const {};
      try {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map<String, dynamic>) json = decoded;
      } catch (_) {
        // Not JSON; the status code below decides.
      }
      if (response.statusCode >= 200 && response.statusCode < 300) return json;
      throw ApiException(
        (json['error'] as String?) ?? 'Request failed',
        response.statusCode,
        retryAfter: int.tryParse(response.headers['retry-after'] ?? ''),
      );
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Network error: $e', 0);
    }
  }

  /// Registers this install or updates what it reported before. Only the keys
  /// present in [changes] are changed on the server.
  Future<Map<String, dynamic>> syncDevice(Map<String, dynamic> changes, {String? appVersion}) {
    final locale = PlatformDispatcher.instance.locale;
    return _send('POST', 'device', {
      'platform': ApiService.platformName,
      'osVersion': Platform.operatingSystemVersion,
      'locale': locale.toLanguageTag(),
      'timezone': DateTime.now().timeZoneName,
      if (appVersion != null) 'appVersion': appVersion,
      ...changes,
    });
  }

  Future<SupportPage> messages({int? after}) async {
    final json = await _send('GET', after == null ? 'messages' : 'messages?after=$after');
    return SupportPage(
      hasConversation: json['conversation'] != null,
      messages: ((json['messages'] as List?) ?? const [])
          .map((m) => SupportMessage.fromJson(m as Map<String, dynamic>))
          .toList(),
      unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
      blocked: json['blocked'] == true,
      typing: json['typing'] == true,
    );
  }

  /// Stores the message. `typing` is true when an answer is already being
  /// written, so the chat can show it at once.
  Future<({SupportMessage message, bool typing})> sendMessage({
    required String clientId,
    required String text,
    List<String> attachmentIds = const [],
  }) async {
    final json = await _send('POST', 'messages', {
      'clientId': clientId,
      'text': text,
      'attachmentIds': attachmentIds,
    });
    return (
      message: SupportMessage.fromJson(json['message'] as Map<String, dynamic>),
      typing: json['typing'] == true,
    );
  }

  Future<String> upload(Uint8List bytes, {required int width, required int height}) async {
    final json = await _send('POST', 'uploads', {
      'contentType': 'image/jpeg',
      'data': base64Encode(bytes),
      'width': width,
      'height': height,
    });
    return json['attachmentId'] as String;
  }

  /// Returns how many team messages are still unread.
  Future<int> markRead(int throughSeq) async {
    final json = await _send('POST', 'read', {'throughSeq': throughSeq});
    return (json['unreadCount'] as num?)?.toInt() ?? 0;
  }

  Future<Map<String, dynamic>> unread() => _send('GET', 'unread');

  Future<void> reportTap(String messageId) async {
    await _send('POST', 'action', {'messageId': messageId});
  }
}
