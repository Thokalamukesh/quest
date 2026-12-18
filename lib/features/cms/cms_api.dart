import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:http_parser/http_parser.dart';

import 'cms_http_client.dart';

http.Client _httpClient = createCmsHttpClient();

void _resetHttpClient() {
  if (kIsWeb) return;
  try {
    _httpClient.close();
  } catch (_) {}
  _httpClient = createCmsHttpClient();
}

/// Flutter client for the existing Next.js QR admin API. Set API_BASE_URL to
/// the backend origin when it is not available on the current web host.
class CmsApi {
  CmsApi({String? baseUrl}) : _baseUrl = baseUrl ?? _configuredBaseUrl();

  static const _definedBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const _defaultProductionBaseUrl = 'https://quest-backend.vercel.app';
  static const _requestTimeout = Duration(seconds: 20);
  static const _uploadTimeout = Duration(seconds: 60);

  static String _configuredBaseUrl() {
    final override = _definedBaseUrl.trim();
    if (override.isNotEmpty) {
      return override.replaceAll(RegExp(r'/$'), '');
    }
    if (kIsWeb) {
      if (Uri.base.host == 'localhost' || Uri.base.host == '127.0.0.1') {
        return 'http://localhost:3000';
      }
      if (Uri.base.host.endsWith('.vercel.app')) {
        return _defaultProductionBaseUrl;
      }
      // Production deployments can serve the API from the same origin.
      return Uri.base.origin;
    }
    // Native Android/iOS/desktop builds default to the production backend
    // unless overridden with --dart-define=API_BASE_URL=...
    return _defaultProductionBaseUrl;
  }

  String _baseUrl;
  String? _cookie;
  String get baseUrl => _baseUrl;
  set baseUrl(String value) =>
      _baseUrl = value.trim().replaceAll(RegExp(r'/$'), '');
  bool get isConfigured => _baseUrl.isNotEmpty;
  Uri _uri(String path) => Uri.parse('$_baseUrl/qr-code/api$path');
  Map<String, String> get _headers => {
    'Accept': 'application/json',
    'Cookie': ?_cookie,
  };

  Map<String, dynamic> _decodeJsonObject(String body) {
    if (body.trim().isEmpty) return <String, dynamic>{};
    try {
      final decoded = jsonDecode(body);
      return decoded is Map<String, dynamic>
          ? decoded
          : decoded is Map
          ? Map<String, dynamic>.from(decoded)
          : <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  Future<Map<String, dynamic>> _json(
    String path, {
    String method = 'GET',
    Object? body,
  }) async {
    final headers = {
      ..._headers,
      if (body != null) 'Content-Type': 'application/json',
    };
    final encodedBody = body != null ? jsonEncode(body) : null;
    final maxAttempts = method == 'GET' ? 2 : 1;

    Object? lastError;
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      try {
        final request = http.Request(method, _uri(path))
          ..headers.addAll(headers);
        if (encodedBody != null) request.body = encodedBody;
        final response = await _httpClient
            .send(request)
            .timeout(_requestTimeout);
        final result = await http.Response.fromStream(
          response,
        ).timeout(_requestTimeout);
        final data = _decodeJsonObject(result.body);
        _saveCookie(result.headers);
        if (result.statusCode < 200 ||
            result.statusCode >= 300 ||
            data['ok'] == false) {
          throw CmsApiException(
            data['error']?.toString() ??
                'Request failed (${result.statusCode}).',
          );
        }
        return data;
      } on CmsApiException {
        rethrow;
      } catch (error) {
        lastError = error;
        // On Android/mobile, stale keep-alive sockets often close mid-request.
        // Reset the HTTP client pool and retry once cleanly.
        _resetHttpClient();
        if (attempt + 1 < maxAttempts) {
          await Future<void>.delayed(const Duration(milliseconds: 300));
          continue;
        }
      }
    }
    throw lastError ?? const CmsApiException('Network connection interrupted.');
  }

  void _saveCookie(Map<String, String> headers) {
    if (kIsWeb) {
      return; // Browser sends its HttpOnly same-origin cookie automatically.
    }
    final value = headers['set-cookie'];
    if (value == null || value.isEmpty) return;
    final match = RegExp(
      r'(?:^|,\s*)(qr_admin_session=[^;,\s]+)',
    ).firstMatch(value);
    if (match != null) {
      final sessionPair = match.group(1)!;
      _cookie = sessionPair == 'qr_admin_session=' ? null : sessionPair;
    }
  }

  Future<Map<String, dynamic>> login(String username, String password) async =>
      (await _json(
            '/auth/login',
            method: 'POST',
            body: {'username': username, 'password': password},
          ))['user']
          as Map<String, dynamic>;

  Future<Map<String, dynamic>> session() async => _json('/auth/session');
  Future<void> logout() async {
    await _json('/auth/logout', method: 'POST');
    _cookie = null;
  }

  Future<List<Map<String, dynamic>>> parks() async =>
      List<Map<String, dynamic>>.from((await _json('/parks'))['parks'] as List);
  Future<Map<String, dynamic>> park(String slug) async =>
      (await _json('/parks/${Uri.encodeComponent(slug)}'))['config']
          as Map<String, dynamic>;
  Future<Map<String, dynamic>> savePark(
    String slug,
    Map<String, dynamic> config,
  ) async =>
      (await _json(
            '/parks/${Uri.encodeComponent(slug)}',
            method: 'PUT',
            body: config,
          ))['config']
          as Map<String, dynamic>;
  Future<Map<String, dynamic>> createPark(String name, String location) async =>
      (await _json(
            '/parks',
            method: 'POST',
            body: {'name': name, 'location': location},
          ))['park']
          as Map<String, dynamic>;
  Future<void> deletePark(String slug) async {
    await _json('/parks/${Uri.encodeComponent(slug)}', method: 'DELETE');
  }

  Future<List<Map<String, dynamic>>> users() async =>
      List<Map<String, dynamic>>.from((await _json('/users'))['users'] as List);
  Future<void> createUser(Map<String, dynamic> user) async {
    await _json('/users', method: 'POST', body: user);
  }

  Future<void> deleteUser(String username) async {
    await _json('/users/${Uri.encodeComponent(username)}', method: 'DELETE');
  }

  Future<void> updateUserPermissions(
    String username,
    List<String> permissions,
  ) async {
    await _json(
      '/users/${Uri.encodeComponent(username)}',
      method: 'PATCH',
      body: {'permissions': permissions},
    );
  }

  Future<Map<String, dynamic>> mapSettings() async => _json('/map-settings');
  Future<void> saveMapSettings(String apiKey) async {
    await _json('/map-settings', method: 'PUT', body: {'apiKey': apiKey});
  }

  Future<Map<String, dynamic>> aiSettings() async => _json('/ai-settings');
  Future<Map<String, dynamic>> saveAiSettings(String apiKey) async =>
      _json('/ai-settings', method: 'PUT', body: {'apiKey': apiKey});
  Future<Map<String, dynamic>> testAiSettings() async =>
      _json('/ai-settings', method: 'POST', body: {'action': 'test'});

  Future<Map<String, dynamic>> siteUrl() async => _json('/site-url');

  Future<String> uploadImage(String parkSlug, XFile file) async {
    final name = file.name.toLowerCase();
    final type = name.endsWith('.png')
        ? 'image/png'
        : name.endsWith('.webp')
        ? 'image/webp'
        : name.endsWith('.gif')
        ? 'image/gif'
        : 'image/jpeg';
    return _uploadMedia(
      parkSlug,
      file,
      path: 'images',
      field: 'image',
      type: type,
      maxBytes: 5 * 1024 * 1024,
      limitLabel: 'Choose an image under 5 MB.',
    );
  }

  Future<String> uploadVideo(String parkSlug, XFile file) {
    final name = file.name.toLowerCase();
    final type = name.endsWith('.webm')
        ? 'video/webm'
        : name.endsWith('.mov')
        ? 'video/quicktime'
        : 'video/mp4';
    return _uploadMedia(
      parkSlug,
      file,
      path: 'videos',
      field: 'video',
      type: type,
      maxBytes: 50 * 1024 * 1024,
      limitLabel: 'Choose a video under 50 MB.',
    );
  }

  Future<String> _uploadMedia(
    String parkSlug,
    XFile file, {
    required String path,
    required String field,
    required String type,
    required int maxBytes,
    required String limitLabel,
  }) async {
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty || bytes.length > maxBytes) {
      throw CmsApiException(limitLabel);
    }
    final request =
        http.MultipartRequest(
            'POST',
            _uri('/parks/${Uri.encodeComponent(parkSlug)}/$path'),
          )
          ..headers.addAll(_headers)
          ..files.add(
            http.MultipartFile.fromBytes(
              field,
              bytes,
              filename: file.name,
              contentType: MediaType.parse(type),
            ),
          );
    final streamed = await _httpClient.send(request).timeout(_uploadTimeout);
    final response = await http.Response.fromStream(
      streamed,
    ).timeout(_uploadTimeout);
    final data = _decodeJsonObject(response.body);
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        data['ok'] != true) {
      final fallbackError = path == 'videos' && response.statusCode == 404
          ? 'Video uploads are not enabled on the connected CMS server yet.'
          : 'Media upload failed (${response.statusCode}).';
      throw CmsApiException(data['error']?.toString() ?? fallbackError);
    }
    return data['url'] as String;
  }
}

class CmsApiException implements Exception {
  const CmsApiException(this.message);
  final String message;
  @override
  String toString() => message;
}
