import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api/api_config.dart';

class ApiService {
  static String get baseUrl => ApiConfig.baseUrl;

  static Future<Map<String, String>> _headers({
    bool json = true,
    bool authenticated = false,
  }) async {
    final headers = <String, String>{};
    if (json) headers['Content-Type'] = 'application/json';
    if (authenticated) {
      final token = await getToken();
      if (token == null || token.isEmpty) {
        throw Exception('Silakan login kembali');
      }
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  static Future<Map<String, dynamic>> get(
    String endpoint, {
    bool authenticated = false,
  }) async {
    final response = await http.get(
      Uri.parse('$baseUrl$endpoint'),
      headers: await _headers(authenticated: authenticated),
    );
    return _handleResponse(response);
  }

  static Future<Map<String, dynamic>> post(
    String endpoint,
    Map<String, dynamic> body, {
    bool authenticated = false,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl$endpoint'),
      headers: await _headers(authenticated: authenticated),
      body: jsonEncode(body),
    );
    return _handleResponse(response);
  }

  static Future<Map<String, dynamic>> put(
    String endpoint,
    Map<String, dynamic> body, {
    bool authenticated = false,
  }) async {
    final response = await http.put(
      Uri.parse('$baseUrl$endpoint'),
      headers: await _headers(authenticated: authenticated),
      body: jsonEncode(body),
    );
    return _handleResponse(response);
  }

  static Future<Map<String, dynamic>> patch(
    String endpoint,
    Map<String, dynamic> body, {
    bool authenticated = false,
  }) async {
    final response = await http.patch(
      Uri.parse('$baseUrl$endpoint'),
      headers: await _headers(authenticated: authenticated),
      body: jsonEncode(body),
    );
    return _handleResponse(response);
  }

  static Future<Map<String, dynamic>> delete(
    String endpoint, {
    bool authenticated = false,
  }) async {
    final response = await http.delete(
      Uri.parse('$baseUrl$endpoint'),
      headers: await _headers(authenticated: authenticated, json: false),
    );
    return _handleResponse(response);
  }

  static Future<Map<String, dynamic>> uploadImage(
    String endpoint,
    Map<String, dynamic> body, {
    required Uint8List bytes,
    required String filename,
    required String mimeType,
    required String method,
    String fileField = 'image',
  }) async {
    final request = http.MultipartRequest(
      method,
      Uri.parse('$baseUrl$endpoint'),
    );
    final headers = await _headers(json: false, authenticated: true);
    request.headers.addAll(headers);
    request.fields.addAll(
      body.map(
        (key, value) => MapEntry(
          key,
          value is Map || value is List
              ? jsonEncode(value)
              : value?.toString() ?? '',
        ),
      ),
    );
    request.files.add(
      http.MultipartFile.fromBytes(
        fileField,
        bytes,
        filename: filename,
        contentType: MediaType.parse(mimeType),
      ),
    );
    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    return _handleResponse(response);
  }

  // REGISTER
  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    String? phone,
    String? address,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'email': email,
        'password': password,
        'phone': phone,
        'address': address,
      }),
    );

    return _handleResponse(response);
  }

  // LOGIN
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );

    final result = _handleResponse(response);
    final data = result['data'];
    final token = data is Map<String, dynamic> ? data['token'] : null;

    if (token != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', token.toString());
      final user = data is Map<String, dynamic> ? data['user'] : null;
      if (user is Map<String, dynamic>) {
        await prefs.setString('user', jsonEncode(user));
      }
    }

    return result;
  }

  // GET TOKEN
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Future<Map<String, dynamic>?> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final user = prefs.getString('user');
    if (user == null) return null;
    return Map<String, dynamic>.from(jsonDecode(user) as Map);
  }

  static Future<void> updateCachedUser(Map<String, dynamic> profile) async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString('user');
    final current = cached == null
        ? <String, dynamic>{}
        : Map<String, dynamic>.from(jsonDecode(cached) as Map);
    await prefs.setString('user', jsonEncode({...current, ...profile}));
  }

  // LOGOUT
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('user');
  }

  // HANDLE RESPONSE
  static Map<String, dynamic> _handleResponse(http.Response response) {
    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw Exception('Respons server tidak valid (${response.statusCode})');
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (decoded is Map<String, dynamic>) return decoded;
      throw Exception('Format respons server tidak sesuai');
    }

    if (decoded is Map<String, dynamic>) {
      throw Exception(decoded['message'] ?? 'Request gagal');
    }

    throw Exception('Request gagal (${response.statusCode})');
  }
}
