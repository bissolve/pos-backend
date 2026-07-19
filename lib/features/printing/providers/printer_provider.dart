import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/printer_service.dart';

const _macKey = 'printer_mac';
const _nameKey = 'printer_name';

final printerServiceProvider = Provider<PrinterService>((ref) => PrinterService());

class PrinterState {
  final String? macAddress;
  final String? name;
  final bool connected;
  final bool connecting;

  const PrinterState({
    this.macAddress,
    this.name,
    this.connected = false,
    this.connecting = false,
  });

  PrinterState copyWith({
    String? macAddress,
    String? name,
    bool? connected,
    bool? connecting,
  }) =>
      PrinterState(
        macAddress: macAddress ?? this.macAddress,
        name: name ?? this.name,
        connected: connected ?? this.connected,
        connecting: connecting ?? this.connecting,
      );
}

class PrinterNotifier extends StateNotifier<PrinterState> {
  final PrinterService _service;
  PrinterNotifier(this._service) : super(const PrinterState()) {
    _restore();
  }

  Future<void> _restore() async {
    if (!isPrintingSupported) return;
    final prefs = await SharedPreferences.getInstance();
    final mac = prefs.getString(_macKey);
    final name = prefs.getString(_nameKey);
    if (mac == null) return;
    state = state.copyWith(macAddress: mac, name: name, connecting: true);
    final ok = await _service.connect(mac);
    state = state.copyWith(connected: ok, connecting: false);
  }

  Future<bool> selectAndConnect(String macAddress, String name) async {
    state = state.copyWith(connecting: true);
    final ok = await _service.connect(macAddress);
    if (ok) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_macKey, macAddress);
      await prefs.setString(_nameKey, name);
      state = PrinterState(macAddress: macAddress, name: name, connected: true);
    } else {
      state = state.copyWith(connecting: false, connected: false);
    }
    return ok;
  }

  Future<void> forget() async {
    await _service.disconnect();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_macKey);
    await prefs.remove(_nameKey);
    state = const PrinterState();
  }
}

final printerProvider = StateNotifierProvider<PrinterNotifier, PrinterState>((ref) {
  return PrinterNotifier(ref.read(printerServiceProvider));
});
