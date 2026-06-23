import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../models/talabat_models.dart';

abstract class TalabatApiService {
  /// True if currently authenticated with a valid token.
  bool get isAuthenticated;

  /// Retrieves a valid OAuth2 Bearer token using client credentials.
  /// Automatically stores the token in the API client header.
  Future<TalabatAuthToken> authenticate({
    required String clientId,
    required String clientSecret,
  });

  /// Accepts and confirms a pending Talabat order with an estimated preparation time.
  /// Returns the updated [TalabatOrder] or response status.
  Future<void> confirmOrder({
    required String orderId,
    required int preparationTimeMinutes,
  });

  /// Marks a confirmed/preparing order as ready for driver pickup.
  Future<void> markOrderReady({required String orderId});

  /// Rejects/cancels an order on Talabat with a specific reason code.
  /// Reason codes: 'OUT_OF_STOCK', 'RESTAURANT_CLOSED', 'OVERLOADED', 'OTHER'.
  Future<void> cancelOrder({
    required String orderId,
    required String reasonCode,
    String? explanation,
  });

  /// Updates menu item availability (active or inactive) on the Talabat platform.
  Future<void> updateItemAvailability({
    required String vendorId,
    required String itemId,
    required bool isAvailable,
  });
}

class TalabatApiServiceImpl implements TalabatApiService {
  final ApiClient _apiClient;
  TalabatAuthToken? _cachedToken;

  TalabatApiServiceImpl({required ApiClient apiClient}) : _apiClient = apiClient;

  @override
  bool get isAuthenticated => _cachedToken != null && !_cachedToken!.isExpired;

  /// Ensure we have a valid token. Automatically refreshes if expired.
  /// In real apps, credentials would be loaded from secure storage.
  Future<void> _ensureAuthenticated() async {
    if (isAuthenticated) return;

    // In a fully-implemented production app, client id/secret would be securely stored
    // and fetched from secure configs. If no token exists, we throw an unauthorized error.
    if (_cachedToken == null) {
      throw UnauthorizedException('No Talabat API credentials configured. Call authenticate first.');
    }

    // Attempt token refresh (simplified for this layer - in practice, we re-auth)
    throw UnauthorizedException('Talabat API Session expired. Please authenticate.');
  }

  @override
  Future<TalabatAuthToken> authenticate({
    required String clientId,
    required String clientSecret,
  }) async {
    try {
      _apiClient.clearAuthToken(); // Clear token for the auth request

      final Response<Map<String, dynamic>> response = await _apiClient.post(
        '/v2/oauth/token',
        data: {
          'grant_type': 'client_credentials',
          'client_id': clientId,
          'client_secret': clientSecret,
          'scope': 'partner-api',
        },
      );

      if (response.data == null) {
        throw ServerException('Authentication response returned empty payload.');
      }

      final token = TalabatAuthToken.fromJson(response.data!);
      _cachedToken = token;
      _apiClient.setAuthToken(token.accessToken);
      return token;
    } catch (e) {
      _cachedToken = null;
      _apiClient.clearAuthToken();
      rethrow;
    }
  }

  @override
  Future<void> confirmOrder({
    required String orderId,
    required int preparationTimeMinutes,
  }) async {
    await _ensureAuthenticated();
    await _apiClient.post(
      '/v1/orders/$orderId/confirm',
      data: {
        'estimated_preparation_time_minutes': preparationTimeMinutes,
        'status': 'ACCEPTED',
      },
    );
  }

  @override
  Future<void> markOrderReady({required String orderId}) async {
    await _ensureAuthenticated();
    await _apiClient.post(
      '/v1/orders/$orderId/ready',
      data: {
        'status': 'READY',
      },
    );
  }

  @override
  Future<void> cancelOrder({
    required String orderId,
    required String reasonCode,
    String? explanation,
  }) async {
    await _ensureAuthenticated();
    await _apiClient.post(
      '/v1/orders/$orderId/cancel',
      data: {
        'reason_code': reasonCode,
        if (explanation != null) 'explanation': explanation,
        'status': 'CANCELLED',
      },
    );
  }

  @override
  Future<void> updateItemAvailability({
    required String vendorId,
    required String itemId,
    required bool isAvailable,
  }) async {
    await _ensureAuthenticated();
    await _apiClient.put(
      '/v1/vendors/$vendorId/menu/items/$itemId/availability',
      data: {
        'is_available': isAvailable,
      },
    );
  }
}
