import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:intl/intl.dart';

class KotItem {
  final String name;
  final int quantity;
  final String? notes;
  const KotItem({required this.name, required this.quantity, this.notes});
}

class BillItem {
  final String name;
  final int quantity;
  final double unitPrice;
  final double vatRate;
  const BillItem({
    required this.name,
    required this.quantity,
    required this.unitPrice,
    this.vatRate = 0.05,
  });

  double get lineSubtotal => unitPrice * quantity;
  double get lineVat => lineSubtotal * vatRate;
}

/// Builds ESC/POS byte payloads for the kitchen ticket and the customer bill.
/// Best-effort formatting — real receipts vary by printer width/firmware, so
/// this targets a generic 80mm profile.
class TicketBuilder {
  static final _aed = NumberFormat.currency(symbol: 'AED ', decimalDigits: 2);
  static final _dateFmt = DateFormat('dd MMM yyyy, HH:mm');

  static Future<List<int>> buildKot({
    required String orderNumber,
    required String tableLabel,
    String? waiterName,
    required List<KotItem> items,
  }) async {
    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm80, profile);
    final bytes = <int>[];

    bytes.addAll(generator.text(
      'KITCHEN ORDER TICKET',
      styles: const PosStyles(
          align: PosAlign.center,
          bold: true,
          height: PosTextSize.size2,
          width: PosTextSize.size2),
    ));
    bytes.addAll(generator.hr());
    bytes.addAll(generator.text('Order #$orderNumber',
        styles: const PosStyles(bold: true, height: PosTextSize.size2)));
    bytes.addAll(generator.text(tableLabel,
        styles: const PosStyles(height: PosTextSize.size2)));
    if (waiterName != null && waiterName.isNotEmpty) {
      bytes.addAll(generator.text('Waiter: $waiterName'));
    }
    bytes.addAll(generator.text(_dateFmt.format(DateTime.now())));
    bytes.addAll(generator.hr());

    for (final item in items) {
      bytes.addAll(generator.row([
        PosColumn(
          text: '${item.quantity}x',
          width: 2,
          styles: const PosStyles(bold: true, height: PosTextSize.size2),
        ),
        PosColumn(
          text: item.name,
          width: 10,
          styles: const PosStyles(bold: true, height: PosTextSize.size2),
        ),
      ]));
      if (item.notes != null && item.notes!.isNotEmpty) {
        bytes.addAll(generator.text('  >> ${item.notes}',
            styles: const PosStyles(bold: true)));
      }
    }

    bytes.addAll(generator.hr());
    bytes.addAll(generator.feed(2));
    bytes.addAll(generator.cut());
    return bytes;
  }

  static Future<List<int>> buildBill({
    required String orderNumber,
    required String tableLabel,
    required List<BillItem> items,
    double discountAmount = 0,
    double deliveryFee = 0,
    required String paymentMethod,
  }) async {
    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm80, profile);
    final bytes = <int>[];

    bytes.addAll(generator.text(
      'RESTAURANT POS',
      styles: const PosStyles(
          align: PosAlign.center,
          bold: true,
          height: PosTextSize.size2,
          width: PosTextSize.size2),
    ));
    bytes.addAll(
        generator.text('Tax Invoice', styles: const PosStyles(align: PosAlign.center)));
    bytes.addAll(generator.hr());
    bytes.addAll(generator.text('Order #$orderNumber'));
    bytes.addAll(generator.text(tableLabel));
    bytes.addAll(generator.text(_dateFmt.format(DateTime.now())));
    bytes.addAll(generator.hr());

    double subtotal = 0;
    double vatTotal = 0;
    for (final item in items) {
      subtotal += item.lineSubtotal;
      vatTotal += item.lineVat;
      bytes.addAll(generator.row([
        PosColumn(text: item.name, width: 7),
        PosColumn(
            text: '${item.quantity}',
            width: 1,
            styles: const PosStyles(align: PosAlign.center)),
        PosColumn(
            text: _aed.format(item.lineSubtotal),
            width: 4,
            styles: const PosStyles(align: PosAlign.right)),
      ]));
    }

    bytes.addAll(generator.hr());
    bytes.addAll(generator.row([
      PosColumn(text: 'Subtotal', width: 8),
      PosColumn(
          text: _aed.format(subtotal),
          width: 4,
          styles: const PosStyles(align: PosAlign.right)),
    ]));
    bytes.addAll(generator.row([
      PosColumn(text: 'VAT', width: 8),
      PosColumn(
          text: _aed.format(vatTotal),
          width: 4,
          styles: const PosStyles(align: PosAlign.right)),
    ]));
    if (deliveryFee > 0) {
      bytes.addAll(generator.row([
        PosColumn(text: 'Delivery Fee', width: 8),
        PosColumn(
            text: _aed.format(deliveryFee),
            width: 4,
            styles: const PosStyles(align: PosAlign.right)),
      ]));
    }
    if (discountAmount > 0) {
      bytes.addAll(generator.row([
        PosColumn(text: 'Discount', width: 8),
        PosColumn(
            text: '-${_aed.format(discountAmount)}',
            width: 4,
            styles: const PosStyles(align: PosAlign.right)),
      ]));
    }

    final total = subtotal + vatTotal + deliveryFee - discountAmount;
    bytes.addAll(generator.hr());
    bytes.addAll(generator.row([
      PosColumn(
          text: 'TOTAL',
          width: 8,
          styles: const PosStyles(bold: true, height: PosTextSize.size2)),
      PosColumn(
          text: _aed.format(total),
          width: 4,
          styles: const PosStyles(
              bold: true, align: PosAlign.right, height: PosTextSize.size2)),
    ]));
    bytes.addAll(generator.text('Paid via ${paymentMethod.toUpperCase()}',
        styles: const PosStyles(align: PosAlign.center)));
    bytes.addAll(generator.hr());
    bytes.addAll(generator.text('Thank you!',
        styles: const PosStyles(align: PosAlign.center, bold: true)));
    bytes.addAll(generator.feed(2));
    bytes.addAll(generator.cut());
    return bytes;
  }
}
