import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:permission_handler/permission_handler.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

/// print_bluetooth_thermal only ships Android/iOS native implementations.
bool get isPrintingSupported =>
    !kIsWeb && (Platform.isAndroid || Platform.isIOS);

/// Thin wrapper around the Bluetooth Classic (SPP) thermal-printer plugin.
class PrinterService {
  Future<bool> requestPermissions() async {
    if (!isPrintingSupported) return false;
    final statuses = await [
      Permission.bluetoothConnect,
      Permission.bluetoothScan,
    ].request();
    return statuses.values.every((s) => s.isGranted || s.isLimited);
  }

  Future<List<BluetoothInfo>> pairedDevices() =>
      PrintBluetoothThermal.pairedBluetooths;

  Future<bool> connect(String macAddress) =>
      PrintBluetoothThermal.connect(macPrinterAddress: macAddress);

  Future<bool> get isConnected => PrintBluetoothThermal.connectionStatus;

  Future<bool> disconnect() => PrintBluetoothThermal.disconnect;

  Future<bool> printBytes(List<int> bytes) =>
      PrintBluetoothThermal.writeBytes(bytes);
}
