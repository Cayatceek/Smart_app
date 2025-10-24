import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import 'dart:io';

class BleService {
  BluetoothDevice? _connectedDevice;

  BluetoothDevice? get connectedDevice => _connectedDevice;

  Future<void> initializeBluetooth() async {
    if (await FlutterBluePlus.isSupported == false) {
      print("Bluetooth not supported by this device");
      return;
    }

    var subscription = FlutterBluePlus.adapterState.listen((BluetoothAdapterState state) {
      print(state);
      if (state == BluetoothAdapterState.on) {
        print("Bluetooth is ON");
      } else {
        print("Bluetooth is OFF or not available");
      }
    });

    if (Platform.isAndroid) {
      await FlutterBluePlus.turnOn();
    }

    subscription.cancel();
  }

  Stream<List<ScanResult>> scanForDevices() {
    FlutterBluePlus.startScan(
      timeout: const Duration(seconds: 5),
      continuousUpdates: true,
      androidUsesFineLocation: false,
    );
    return FlutterBluePlus.scanResults;
  }

  Future<void> connectToDevice(BluetoothDevice device) async {
    try {
      await device.connect(
        license: License.free,
        timeout: const Duration(seconds: 15),
        autoConnect: false,
      );
      _connectedDevice = device;
      print("✅ Подключено: ${device.remoteId}");

      await device.discoverServices();
      print("✅ Сервисы обнаружены");

    } catch (e) {
      print("❌ Ошибка подключения: $e");
      rethrow;
    }
  }

  Future<void> disconnect() async {
    if (_connectedDevice != null) {
      try {
        await _connectedDevice!.disconnect();
        print("🔌 Отключено: ${_connectedDevice!.remoteId}");
      } catch (e) {
        print("⚠️ Ошибка при отключении: $e");
      } finally {
        _connectedDevice = null;
      }
    }
  }

  Future<void> stopScan() async {
    try {
      await FlutterBluePlus.stopScan();
    } catch (e) {
      print("⚠️ Ошибка при остановке сканирования: $e");
    }
  }

  Stream<BluetoothAdapterState> get adapterState =>
      FlutterBluePlus.adapterState;

  Future<bool> get isBluetoothAvailable async {
    return await FlutterBluePlus.isAvailable;
  }

  Future<bool> get isBluetoothSupported async {
    return await FlutterBluePlus.isSupported;
  }

  Future<void> turnOnBluetooth() async {
    if (Platform.isAndroid && await FlutterBluePlus.isSupported) {
      await FlutterBluePlus.turnOn();
    }
  }
}