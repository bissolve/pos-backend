import 'package:dio/dio.dart';
import '../../sync/services/backend_setup_service.dart';

class ParsedLineItem {
  final String name;
  final double quantity;
  final double? unitPrice;
  final double? confidence;

  const ParsedLineItem({
    required this.name,
    required this.quantity,
    this.unitPrice,
    this.confidence,
  });

  factory ParsedLineItem.fromJson(Map<String, dynamic> json) => ParsedLineItem(
        name: json['name'] as String,
        quantity: (json['quantity'] as num).toDouble(),
        unitPrice: (json['unitPrice'] as num?)?.toDouble(),
        confidence: (json['confidence'] as num?)?.toDouble(),
      );
}

class ParsedBillResult {
  final String rawText;
  final List<ParsedLineItem> items;
  const ParsedBillResult({required this.rawText, required this.items});
}

/// Uploads a bill/receipt photo to the backend, which runs it through a
/// Python OCR service (preprocessing + Tesseract + heuristic parsing) —
/// replaces the old on-device ML Kit + Dart-regex pipeline. Requires the app
/// to be connected to a backend (see BackendSetupService).
class BillScanApiService {
  Future<ParsedBillResult> scanBill(String imagePath) async {
    final settings = await BackendSetupService.loadSettings();
    if (settings == null) {
      throw Exception(
          'Not connected to a backend. Connect one from the sync screen first.');
    }

    final dio = Dio(BaseOptions(
      baseUrl: '${settings.baseUrl}/api/v1',
      headers: {'Authorization': 'Bearer ${settings.token}'},
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 30),
    ));

    final form = FormData.fromMap({
      'file': await MultipartFile.fromFile(imagePath),
    });

    final res = await dio.post('/bill-scan/parse', data: form);
    var raw = res.data;
    if (raw is Map && raw.containsKey('data') && raw['data'] is Map) {
      raw = raw['data'];
    }
    final map = Map<String, dynamic>.from(raw as Map);
    final items = (map['items'] as List? ?? [])
        .map((e) => ParsedLineItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    return ParsedBillResult(
      rawText: map['rawText']?.toString() ?? '',
      items: items,
    );
  }
}

/// True once the app is connected to a backend — bill scanning now runs
/// server-side, so it works on every platform (not just Android/iOS like
/// the old on-device OCR), the only requirement is a backend connection.
Future<bool> isBillScanAvailable() async {
  final settings = await BackendSetupService.loadSettings();
  return settings != null;
}
