
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import '../services/ble_service.dart';

class ConnectionProvider with ChangeNotifier {
  final BleService _bleService = BleService();

  BluetoothDevice? _device;
  bool _isConnected = false;
  bool _isScanning = false;
  bool _isBluetoothSupported = true;
  BluetoothAdapterState _adapterState = BluetoothAdapterState.unknown;

  StreamSubscription<List<ScanResult>>? _scanSubscription;
  StreamSubscription<BluetoothAdapterState>? _adapterStateSubscription;

  // Getters
  BluetoothDevice? get device => _device;
  bool get isConnected => _isConnected;
  bool get isScanning => _isScanning;
  bool get isBluetoothSupported => _isBluetoothSupported;
  BluetoothAdapterState get adapterState => _adapterState;

  ConnectionProvider() {
    _initializeBluetooth();
  }

  /// Инициализация Bluetooth
  Future<void> _initializeBluetooth() async {
    // Проверяем поддержку Bluetooth
    _isBluetoothSupported = await FlutterBluePlus.isSupported;
    if (!_isBluetoothSupported) {
      print("Bluetooth not supported by this device");
      notifyListeners();
      return;
    }

    // Слушаем состояние адаптера Bluetooth
    _adapterStateSubscription = FlutterBluePlus.adapterState.listen((BluetoothAdapterState state) {
      print("Bluetooth adapter state: $state");
      _adapterState = state;

      if (state == BluetoothAdapterState.on) {
        print("Bluetooth is ON");
      } else if (state == BluetoothAdapterState.off) {
        print("Bluetooth is OFF");
        _isScanning = false;
        _isConnected = false;
      } else if (state == BluetoothAdapterState.unauthorized) {
        print("Bluetooth unauthorized");
      }

      notifyListeners();
    });
  }

  /// Сканируем устройства и подключаемся к первому найденному Mi Band
  Future<void> scanAndConnect() async {
    // Проверяем поддержку Bluetooth
    if (!_isBluetoothSupported) {
      print("Bluetooth not supported by this device");
      return;
    }

    // Проверяем, включен ли Bluetooth
    if (_adapterState != BluetoothAdapterState.on) {
      print("Bluetooth is not enabled");
      return;
    }

    // Отменяем старую подписку, если была
    await _scanSubscription?.cancel();

    _isScanning = true;
    notifyListeners();

    _scanSubscription = _bleService.scanForDevices().listen((results) async {
      for (var r in results) {
        final name = r.device.name;
        final localName = r.advertisementData.localName;

        // Ищем Mi Band устройства
        if ((name.isNotEmpty && name.contains("Mi Band")) ||
            (localName.isNotEmpty && localName.contains("Mi Band")) ||
            (name.isNotEmpty && name.contains("MiBand")) ||
            (localName.isNotEmpty && localName.contains("MiBand"))) {

          await _bleService.stopScan();
          _isScanning = false;
          notifyListeners();

          try {
            await _bleService.connectToDevice(r.device);
            _device = _bleService.connectedDevice;
            _isConnected = _device != null;
            notifyListeners();
            print("✅ Successfully connected to Mi Band");
          } catch (e) {
            print('❌ Error connecting to device: $e');
            _isScanning = false;
            notifyListeners();
          }
          break;
        }
      }
    }, onError: (err) {
      print('❌ Scan error: $err');
      _isScanning = false;
      notifyListeners();
    });

    // Автоматически останавливаем сканирование через 10 секунд
    Timer(const Duration(seconds: 10), () async {
      if (_isScanning) {
        await stopScan();
        print("🛑 Scan stopped automatically after 10 seconds");
      }
    });
  }

  Future<void> stopScan() async {
    await _scanSubscription?.cancel();
    _scanSubscription = null;
    _isScanning = false;
    await _bleService.stopScan();
    notifyListeners();
  }

  /// Отключаемся и очищаем состояние
  Future<void> disconnect() async {
    await _scanSubscription?.cancel();
    _scanSubscription = null;

    await _bleService.disconnect();

    _isConnected = false;
    _device = null;
    notifyListeners();
  }

  /// Принудительно включить Bluetooth (только Android)
  Future<void> turnOnBluetooth() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        await FlutterBluePlus.turnOn();
        print("Bluetooth turn on requested");
      } catch (e) {
        print("Error turning on Bluetooth: $e");
      }
    }
  }

  @override
  void dispose() {
    _scanSubscription?.cancel();
    _adapterStateSubscription?.cancel();
    super.dispose();
  }
}