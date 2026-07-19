import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import '../../../core/theme/app_theme.dart';
import '../providers/printer_provider.dart';
import '../services/printer_service.dart';
import '../services/ticket_builder.dart';

class PrinterSettingsScreen extends ConsumerStatefulWidget {
  const PrinterSettingsScreen({super.key});

  @override
  ConsumerState<PrinterSettingsScreen> createState() =>
      _PrinterSettingsScreenState();
}

class _PrinterSettingsScreenState extends ConsumerState<PrinterSettingsScreen> {
  List<BluetoothInfo> _paired = [];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (isPrintingSupported) _loadPaired();
  }

  Future<void> _loadPaired() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final service = ref.read(printerServiceProvider);
    final granted = await service.requestPermissions();
    if (!granted) {
      setState(() {
        _loading = false;
        _error = 'Bluetooth permission was not granted.';
      });
      return;
    }
    final devices = await service.pairedDevices();
    setState(() {
      _paired = devices;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final printer = ref.watch(printerProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Printer Settings'),
        actions: [
          if (isPrintingSupported)
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh paired devices',
              onPressed: _loading ? null : _loadPaired,
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: !isPrintingSupported
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Bluetooth printing is only available on Android/iOS devices.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white38),
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        printer.connected
                            ? Icons.print
                            : Icons.print_disabled,
                        color: printer.connected
                            ? AppTheme.secondary
                            : Colors.white38,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              printer.name ?? 'No printer selected',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            Text(
                              printer.connecting
                                  ? 'Connecting…'
                                  : (printer.connected
                                      ? 'Connected'
                                      : 'Not connected'),
                              style: TextStyle(
                                color: printer.connected
                                    ? AppTheme.secondary
                                    : Colors.white38,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (printer.macAddress != null)
                        TextButton(
                          onPressed: () =>
                              ref.read(printerProvider.notifier).forget(),
                          child: const Text('Forget'),
                        ),
                    ],
                  ),
                ),
                if (printer.connected) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.receipt_long, size: 18),
                    label: const Text('Test Print'),
                    onPressed: () => _testPrint(context, ref),
                  ),
                ],
                const SizedBox(height: 24),
                const Text('Paired Bluetooth Devices',
                    style:
                        TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                const Text(
                  'Pair your thermal printer in the device\'s Bluetooth settings first, then select it here.',
                  style: TextStyle(color: Colors.white38, fontSize: 12),
                ),
                const SizedBox(height: 12),
                if (_loading)
                  const Center(
                      child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ))
                else if (_error != null)
                  Text(_error!, style: const TextStyle(color: AppTheme.danger))
                else if (_paired.isEmpty)
                  const Text('No paired devices found',
                      style: TextStyle(color: Colors.white38))
                else
                  ..._paired.map((d) => Card(
                        color: AppTheme.surface,
                        child: ListTile(
                          leading: const Icon(Icons.bluetooth),
                          title: Text(d.name),
                          subtitle: Text(d.macAdress,
                              style: const TextStyle(color: Colors.white38)),
                          trailing: printer.macAddress == d.macAdress &&
                                  printer.connected
                              ? const Icon(Icons.check_circle,
                                  color: AppTheme.secondary)
                              : null,
                          onTap: () async {
                            final ok = await ref
                                .read(printerProvider.notifier)
                                .selectAndConnect(d.macAdress, d.name);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(ok
                                      ? 'Connected to ${d.name}'
                                      : 'Could not connect to ${d.name}'),
                                  backgroundColor: ok
                                      ? AppTheme.secondary
                                      : AppTheme.danger,
                                ),
                              );
                            }
                          },
                        ),
                      )),
              ],
            ),
    );
  }

  Future<void> _testPrint(BuildContext context, WidgetRef ref) async {
    final bytes = await TicketBuilder.buildBill(
      orderNumber: 'TEST',
      tableLabel: 'Printer Test',
      items: const [
        BillItem(name: 'Sample Item', quantity: 1, unitPrice: 10),
      ],
      paymentMethod: 'test',
    );
    final ok = await ref.read(printerServiceProvider).printBytes(bytes);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok ? 'Test ticket sent' : 'Print failed'),
        backgroundColor: ok ? AppTheme.secondary : AppTheme.danger,
      ));
    }
  }
}
