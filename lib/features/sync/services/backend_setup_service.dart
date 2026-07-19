import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _keyUrl = 'backend_url';
const _keyToken = 'backend_token';
const _keyBranchId = 'backend_branch_id';
const _keyFranchiseId = 'backend_franchise_id';
const _keyUserId = 'backend_user_id';
const _keyLastSync = 'backend_last_sync';

class BackendSettings {
  final String baseUrl;
  final String token;
  final String branchId;
  final String franchiseId;
  final String userId;
  final DateTime? lastSyncAt;

  const BackendSettings({
    required this.baseUrl,
    required this.token,
    required this.branchId,
    required this.franchiseId,
    required this.userId,
    this.lastSyncAt,
  });
}

class BackendSetupService {
  static Future<BackendSettings?> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final url = prefs.getString(_keyUrl);
    final token = prefs.getString(_keyToken);
    final branchId = prefs.getString(_keyBranchId);
    final franchiseId = prefs.getString(_keyFranchiseId);
    final userId = prefs.getString(_keyUserId);
    if (url == null || token == null || branchId == null ||
        franchiseId == null || userId == null) return null;
    final lastSyncStr = prefs.getString(_keyLastSync);
    return BackendSettings(
      baseUrl: url,
      token: token,
      branchId: branchId,
      franchiseId: franchiseId,
      userId: userId,
      lastSyncAt: lastSyncStr != null ? DateTime.tryParse(lastSyncStr) : null,
    );
  }

  static Future<void> saveSettings(BackendSettings s) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUrl, s.baseUrl);
    await prefs.setString(_keyToken, s.token);
    await prefs.setString(_keyBranchId, s.branchId);
    await prefs.setString(_keyFranchiseId, s.franchiseId);
    await prefs.setString(_keyUserId, s.userId);
    if (s.lastSyncAt != null) {
      await prefs.setString(_keyLastSync, s.lastSyncAt!.toIso8601String());
    }
  }

  static Future<void> updateLastSync(DateTime at) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLastSync, at.toIso8601String());
  }

  static Future<void> clearSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyUrl);
    await prefs.remove(_keyToken);
    await prefs.remove(_keyBranchId);
    await prefs.remove(_keyFranchiseId);
    await prefs.remove(_keyUserId);
    await prefs.remove(_keyLastSync);
  }

  /// Safely parse a Dio response body to Map.
  /// Unwraps the global { success, data, timestamp } envelope if present.
  static Map<String, dynamic> _body(Response res, String step) {
    var d = res.data;
    if (d is! Map) {
      throw Exception('$step: unexpected response (${res.statusCode}): $d');
    }
    final map = Map<String, dynamic>.from(d);
    // Unwrap global response envelope: { success: true, data: {...}, timestamp }
    if (map.containsKey('data') && map['data'] is Map) {
      return Map<String, dynamic>.from(map['data'] as Map);
    }
    return map;
  }

  /// Extract a DioException's server message if available.
  static String _dioMsg(DioException e) {
    final d = e.response?.data;
    if (d is Map && d['message'] != null) return d['message'].toString();
    return e.message ?? e.type.name;
  }

  /// Connect to backend: login or register, then auto-create franchise + branch.
  static Future<BackendSettings> connect({
    required String baseUrl,
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String restaurantName,
  }) async {
    final url = baseUrl.trimRight().replaceAll(RegExp(r'/$'), '');
    final dio = Dio(BaseOptions(
      baseUrl: '$url/api/v1',
      headers: {'Content-Type': 'application/json'},
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
    ));

    String token = '';
    String userId = '';
    String? existingFranchiseId;
    String? existingBranchId;

    // ── Step 1: authenticate ───────────────────────────────────────────────
    try {
      final res = await dio.post('/auth/login',
          data: {'email': email, 'password': password});
      final body = _body(res, 'login');
      token = body['accessToken']?.toString() ?? '';
      final user = body['user'];
      if (user is Map) {
        userId = user['id']?.toString() ?? '';
        existingFranchiseId = user['franchiseId']?.toString();
        existingBranchId = user['branchId']?.toString();
      }
    } on DioException catch (loginErr) {
      final status = loginErr.response?.statusCode;
      if (status == 401 || status == 404) {
        // Account doesn't exist — register as super_admin
        try {
          final res = await dio.post('/auth/register', data: {
            'email': email,
            'password': password,
            'firstName': firstName,
            'lastName': lastName,
            'role': 'super_admin',
          });
          final body = _body(res, 'register');
          token = body['accessToken']?.toString() ?? '';
          final user = body['user'];
          if (user is Map) {
            userId = user['id']?.toString() ?? '';
          }
        } on DioException catch (regErr) {
          final regStatus = regErr.response?.statusCode;
          if (regStatus == 409) {
            throw Exception(
                'Email already registered. Check your password and try again.');
          }
          throw Exception('Registration failed: ${_dioMsg(regErr)}');
        }
      } else {
        throw Exception('Login failed: ${_dioMsg(loginErr)}');
      }
    }

    if (token.isEmpty) throw Exception('No token received from server.');

    dio.options.headers['Authorization'] = 'Bearer $token';

    String franchiseId = existingFranchiseId ?? '';
    String branchId = existingBranchId ?? '';

    // ── Step 2: create franchise if needed ────────────────────────────────
    if (franchiseId.isEmpty) {
      try {
        final res = await dio.post('/franchise', data: {
          'name': restaurantName,
          'email': email,
          'phone': '000',
          'country': 'AE',
          'currency': 'AED',
          'timezone': 'Asia/Dubai',
        });
        final body = _body(res, 'create franchise');
        franchiseId = body['id']?.toString() ?? '';
        if (franchiseId.isEmpty) {
          throw Exception('Franchise created but no ID returned: $body');
        }
      } on DioException catch (e) {
        throw Exception('Failed to create franchise: ${_dioMsg(e)}');
      }
    }

    // ── Step 3: create branch if needed ───────────────────────────────────
    if (branchId.isEmpty) {
      try {
        final res = await dio.post('/branches', data: {
          'franchiseId': franchiseId,
          'name': '$restaurantName - Main Branch',
          'address': 'Main Location',
          'phone': '000',
          'email': email,
          'taxRate': 0.05,
        });
        final body = _body(res, 'create branch');
        branchId = body['id']?.toString() ?? '';
        if (branchId.isEmpty) {
          throw Exception('Branch created but no ID returned: $body');
        }
      } on DioException catch (e) {
        throw Exception('Failed to create branch: ${_dioMsg(e)}');
      }
    }

    final settings = BackendSettings(
      baseUrl: url,
      token: token,
      branchId: branchId,
      franchiseId: franchiseId,
      userId: userId,
    );
    await saveSettings(settings);
    return settings;
  }
}
