import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../utils/constants.dart';
import '../models/api_response.dart';

class ApiService {
  static const _storage = FlutterSecureStorage();
  static const String _tokenKey = 'auth_token';

  static Future<String?> getToken() async {
    return await _storage.read(key: _tokenKey);
  }

  static Future<void> setToken(String token) async {
    await _storage.write(key: _tokenKey, value: token);
  }

  static Future<void> removeToken() async {
    await _storage.delete(key: _tokenKey);
  }

  static Future<Map<String, String>> _getHeaders() async {
    final token = await getToken();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future<ApiResponse<T>> _handleResponse<T>(
    http.Response response,
    T Function(dynamic)? fromJson,
  ) async {
    try {
      final Map<String, dynamic> body = json.decode(response.body);
      
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return ApiResponse<T>(
          success: body['success'] ?? true,
          message: body['message'] ?? 'Success',
          data: body['data'] != null && fromJson != null 
              ? fromJson(body['data']) 
              : body['data'],
        );
      } else {
        return ApiResponse<T>(
          success: false,
          message: body['message'] ?? 'Error occurred',
          errors: body['errors'],
        );
      }
    } catch (e) {
      return ApiResponse<T>(
        success: false,
        message: 'Failed to parse response: $e',
      );
    }
  }

  // GET request
  static Future<ApiResponse<T>> get<T>(
    String url, {
    T Function(dynamic)? fromJson,
  }) async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse(url), 
        headers: headers,
      ).timeout(const Duration(seconds: 30));
      return _handleResponse(response, fromJson);
    } catch (e) {
      return ApiResponse<T>(
        success: false,
        message: 'Network error: $e',
      );
    }
  }

  // POST request
  static Future<ApiResponse<T>> post<T>(
    String url, {
    Map<String, dynamic>? body,
    T Function(dynamic)? fromJson,
  }) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: body != null ? json.encode(body) : null,
      ).timeout(const Duration(seconds: 30));
      return _handleResponse(response, fromJson);
    } catch (e) {
      return ApiResponse<T>(
        success: false,
        message: 'Network error: $e',
      );
    }
  }

  // POST request with file upload
  static Future<ApiResponse<T>> postMultipart<T>(
    String url, {
    required Map<String, String> fields,
    File? file,
    String? fileKey,
    T Function(dynamic)? fromJson,
  }) async {
    try {
      final token = await getToken();
      final request = http.MultipartRequest('POST', Uri.parse(url));
      
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      request.headers['Accept'] = 'application/json';
      
      request.fields.addAll(fields);
      
      if (file != null && fileKey != null) {
        request.files.add(
          await http.MultipartFile.fromPath(fileKey, file.path),
        );
      }
      
      final streamedResponse = await request.send().timeout(const Duration(seconds: 60));
      final response = await http.Response.fromStream(streamedResponse);
      
      return _handleResponse(response, fromJson);
    } catch (e) {
      return ApiResponse<T>(
        success: false,
        message: 'Network error: $e',
      );
    }
  }

  // PUT request
  static Future<ApiResponse<T>> put<T>(
    String url, {
    Map<String, dynamic>? body,
    T Function(dynamic)? fromJson,
  }) async {
    try {
      final headers = await _getHeaders();
      final response = await http.put(
        Uri.parse(url),
        headers: headers,
        body: body != null ? json.encode(body) : null,
      ).timeout(const Duration(seconds: 30));
      return _handleResponse(response, fromJson);
    } catch (e) {
      return ApiResponse<T>(
        success: false,
        message: 'Network error: $e',
      );
    }
  }
}