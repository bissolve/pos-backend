class TalabatMockPayloads {
  /// A realistic JSON response payload for OAuth2 Client Credentials authentication.
  static const String mockAuthSuccessResponse = '''
  {
    "access_token": "mock_talabat_oauth2_token_xyz123abc",
    "token_type": "Bearer",
    "expires_in": 3600,
    "scope": "partner-api"
  }
  ''';

  /// A mock of a successful order confirmation API response.
  static const String mockConfirmSuccessResponse = '''
  {
    "order_id": "987654321",
    "status": "ACCEPTED",
    "updated_at": "2026-06-20T16:30:00Z"
  }
  ''';

  /// A mock of a successful order ready status API response.
  static const String mockReadySuccessResponse = '''
  {
    "order_id": "987654321",
    "status": "READY",
    "updated_at": "2026-06-20T16:45:00Z"
  }
  ''';

  /// A mock of a successful order cancel status API response.
  static const String mockCancelSuccessResponse = '''
  {
    "order_id": "987654321",
    "status": "CANCELLED",
    "reason_code": "OUT_OF_STOCK",
    "updated_at": "2026-06-20T16:35:00Z"
  }
  ''';

  /// A mock of a successful item availability status API response.
  static const String mockAvailabilitySuccessResponse = '''
  {
    "vendor_code": "VND-449",
    "item_code": "ITEM-BURGER-01",
    "is_available": false,
    "updated_at": "2026-06-20T16:35:00Z"
  }
  ''';

  /// A highly realistic Talabat order webhook payload.
  /// Represents a double beef burger meal and a soft drink with modifiers, delivery details,
  /// discount, delivery fees, and tax in AED.
  static const String mockWebhookOrderPayload = '''
  {
    "order_id": "987654321",
    "vendor_code": "VND-449",
    "status": "PLACED",
    "created_at": "2026-06-20T16:26:00Z",
    "customer": {
      "first_name": "Hamdan",
      "last_name": "Al Maktoum",
      "phone": "+971501234567",
      "email": "hamdan.maktoum@example.ae"
    },
    "delivery": {
      "delivery_type": "DELIVERY_BY_MARKETPLACE",
      "address": {
        "formatted_address": "Sheikh Zayed Road, Rolex Tower, Apt 3402, Dubai, UAE",
        "city": "Dubai",
        "street": "Sheikh Zayed Road",
        "latitude": 25.2048,
        "longitude": 55.2708
      },
      "dispatch_notes": "Please leave at the reception desk if I don't pick up the phone."
    },
    "payment": {
      "type": "ONLINE",
      "subtotal": 65.00,
      "delivery_fee": 7.00,
      "discount": 5.00,
      "vat_amount": 3.35,
      "total": 70.35
    },
    "items": [
      {
        "id": "TAL-ITEM-001",
        "code": "ITEM-BURGER-01",
        "name": "Double Truffle Beef Burger Meal",
        "quantity": 1,
        "unit_price": 50.00,
        "total_price": 50.00,
        "comment": "No onions, extra truffle sauce please.",
        "modifiers": [
          {
            "id": "TAL-MOD-001",
            "code": "MOD-CHEESE",
            "name": "Extra Cheddar Cheese",
            "unit_price": 3.00,
            "quantity": 1
          },
          {
            "id": "TAL-MOD-002",
            "code": "MOD-FRIES-LG",
            "name": "Upgrade to Large French Fries",
            "unit_price": 4.00,
            "quantity": 1
          }
        ]
      },
      {
        "id": "TAL-ITEM-002",
        "code": "ITEM-DRINK-02",
        "name": "Coca-Cola Zero",
        "quantity": 2,
        "unit_price": 4.00,
        "total_price": 8.00,
        "modifiers": []
      }
    ]
  }
  ''';
}
