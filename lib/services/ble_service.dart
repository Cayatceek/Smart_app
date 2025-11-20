// lib/services/ble_service.dart
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'battery_manager.dart';
import 'auth_manager.dart';
import 'steps_manager.dart';
import 'hr_manager.dart';

class BleService extends ChangeNotifier {
  BluetoothDevice? _device;
  final BatteryManager _batteryManager = BatteryManager();
  final AuthManager _authManager = AuthManager();
  final StepsManager _stepsManager = StepsManager();
  final HrManager _hrManager = HrManager();
  bool _isConnected = false;

  // Persistent data fields
  int _lastSteps = 0;
  double _lastDistanceKm = 0.0;
  int _lastCalories = 0;

  StreamSubscription<BluetoothConnectionState>? _connectionSubscription;
  Timer? _keepAliveTimer;
  Timer? _reinitTimer;

  // Reinitialization tracking
  int _reinitAttempts = 0;
  static const int _maxReinitAttempts = 5;
  bool _hasReceivedValidData = false;
  bool _isHrSubscribed = false;
  bool _isStepsSubscribed = false;

  // Initialize persistent data
  Future<void> _initPersistentData() async {
    final prefs = await SharedPreferences.getInstance();
    _lastSteps = prefs.getInt('last_steps') ?? 0;
    _lastDistanceKm = prefs.getDouble('last_distance_km') ?? 0.0;
    _lastCalories = prefs.getInt('last_calories') ?? 0;
  }

  BleService() {
    // Initialize persistent data
    _initPersistentData();

    // Set up callbacks to notify listeners when data changes
    _batteryManager.onBatteryChanged = (battery) {
      notifyListeners();
    };

    _stepsManager.onStepsChanged = (steps) {
      _saveCurrentData();
      // Mark that we've received valid step data
      if (steps > 0) {
        _hasReceivedValidData = true;
      }
      notifyListeners();
    };

    _hrManager.onHrChanged = (hr) {
      // Mark that we've received valid HR data
      if (hr > 30 && hr < 220) {
        _hasReceivedValidData = true;
      }
      notifyListeners();
    };
  }

  // Getter and setter for device
  BluetoothDevice? get device => _device;
  set device(BluetoothDevice? value) {
    _device = value;
    notifyListeners();
  }

  // Getters for data
  int get battery => _batteryManager.battery;
  int get steps => _isConnected ? _stepsManager.steps : _lastSteps;
  double get distanceKm =>
      _isConnected ? _stepsManager.distanceKm : _lastDistanceKm;
  int get calories => _isConnected ? _stepsManager.calories : _lastCalories;
  int get hr => _hrManager.hr;
  List<int>? get rawStepData =>
      _stepsManager.rawStepData; // Getter for raw step data
  ValueNotifier<int> get hrValueNotifier => _hrManager.hrValueNotifier;

  // Getters for last recorded values (always available)
  int get lastSteps => _lastSteps;
  double get lastDistanceKm => _lastDistanceKm;
  int get lastCalories => _lastCalories;

  // Method to save current data to persistent storage
  Future<void> _saveCurrentData() async {
    if (_isConnected) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('last_steps', _stepsManager.steps);
      await prefs.setDouble('last_distance_km', _stepsManager.distanceKm);
      await prefs.setInt('last_calories', _stepsManager.calories);

      // Update in-memory values
      _lastSteps = _stepsManager.steps;
      _lastDistanceKm = _stepsManager.distanceKm;
      _lastCalories = _stepsManager.calories;
    }
  }

  // Setters for callbacks
  set onBatteryChanged(Function(int)? callback) =>
      _batteryManager.onBatteryChanged = callback;
  set onStepsChanged(Function(int)? callback) =>
      _stepsManager.onStepsChanged = callback;

  Future<void> requestPermissions() async {
    final statuses = await [
      Permission.location,
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
    ].request();

    if (statuses.values.any((status) => status.isDenied)) {
      debugPrint('Некоторые разрешения отклонены!');
    }
  }

  Future<void> startScan() async {
    await requestPermissions();

    if (FlutterBluePlus.isScanningNow) {
      debugPrint('Сканирование уже идёт...');
      return;
    }

    try {
      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 15));
    } on FlutterBluePlusException catch (e) {
      debugPrint('Ошибка сканирования: $e');
      if (e.description?.contains('Bluetooth must be turned on') ?? false) {
        debugPrint('Bluetooth выключен');
      }
      rethrow;
    }
  }

  Future<void> stopScan() async {
    if (FlutterBluePlus.isScanningNow) {
      await FlutterBluePlus.stopScan();
    } else {
      debugPrint('[FBP] stopScan: already stopped');
    }
  }

  Future<void> connect() async {
    if (_device == null) return;

    try {
      debugPrint(
        'Подключаемся к ${_device!.platformName} (${_device!.remoteId})...',
      );

      // Stop scanning before connecting to prevent conflicts
      await stopScan();

      await _device!.connect(
        license: License.free,
        timeout: const Duration(seconds: 15),
        autoConnect: false,
      );
      debugPrint('Подключено!');
      _isConnected = true;

      _connectionSubscription = _device!.connectionState.listen((state) {
        debugPrint('Connection state changed: $state');
        if (state == BluetoothConnectionState.disconnected) {
          _isConnected = false;
          _onDisconnected();
        }
      });

      // Authenticate with retries
      bool authSuccess = false;
      for (int i = 0; i < 3; i++) {
        debugPrint('Authentication attempt ${i + 1}/3');
        authSuccess = await _authManager.authenticate(_device!).catchError((e) {
          debugPrint('Authentication attempt ${i + 1} failed: $e');
          return false;
        });
        if (authSuccess) {
          debugPrint('Authentication successful on attempt ${i + 1}');
          break;
        }
        debugPrint('Authentication failed, waiting before retry...');
        await Future.delayed(const Duration(seconds: 1));
      }

      if (!authSuccess) {
        debugPrint('Authentication failed after 3 attempts');
        await disconnect();
        return;
      }

      await _readAllData();
      // Save the initial data after connecting
      await _saveCurrentData();
      notifyListeners();
    } on FlutterBluePlusException catch (e) {
      debugPrint('Ошибка BLE: ${e.description} (код: ${e.code})');
      await disconnect();
    } catch (e) {
      debugPrint('Неизвестная ошибка: $e');
      await disconnect();
    }
  }

  Future<void> _readAllData() async {
    debugPrint('=== BLE DATA READ START ===');
    if (_device == null || !_authManager.isAuthenticated) {
      debugPrint('Device is null or not authenticated, skipping data read');
      return;
    }

    final state = await _device!.connectionState.first;
    if (state != BluetoothConnectionState.connected) {
      debugPrint('Device is not connected, skipping data read');
      return;
    }

    debugPrint('Discovering services...');
    final services = await _device!.discoverServices();
    debugPrint('Discovered ${services.length} services');

    // Increase delay to allow device to fully initialize services
    debugPrint('Waiting for device services to initialize...');
    await Future.delayed(
      const Duration(milliseconds: 3000),
    ); // Increased to 3 seconds

    // Step 1: Send Mi Band initialization command FIRST
    debugPrint('Step 1: Sending Mi Band initialization command');
    await _sendMiBandInitialization();

    // Small delay after initialization
    debugPrint('Waiting 500ms after initialization');
    await Future.delayed(const Duration(milliseconds: 500));

    // Step 2: Set up battery FIRST (critical for keeping device connected)
    debugPrint('Step 2: Setting up battery');
    await _batteryManager.readBattery(services);

    // Step 3: Additional delay to let battery initialize if it was set up
    debugPrint('Waiting 1000ms for battery to initialize');
    await Future.delayed(const Duration(milliseconds: 1000));

    // Initialize subscription flags
    _isHrSubscribed = false;
    _isStepsSubscribed = false;
    _hasReceivedValidData = false;

    // Start the reinitialization process
    await _startActivitySession(services);

    // Start keep-alive timer
    _startKeepAlive();

    debugPrint('=== BLE DATA READ END ===');
  }

  Future<void> _startActivitySession(List<BluetoothService> services) async {
    _reinitAttempts = 0;

    while (_reinitAttempts < _maxReinitAttempts && !_hasReceivedValidData) {
      _reinitAttempts++;
      debugPrint(
        'Activity session attempt $_reinitAttempts/$_maxReinitAttempts',
      );

      // Enable HR and step notifications (only if not already subscribed)
      await _setupHRNotifications();

      // Add delay between HR and step setup
      await Future.delayed(const Duration(milliseconds: 500));

      await _setupStepNotifications(services);

      // Send Mi Band specific commands to start activity
      await _sendHRControlCommands();

      // Add delay between HR commands and step commands
      await Future.delayed(const Duration(milliseconds: 500));

      await _sendStepStartCommand(services);

      // Wait for data with exponential backoff
      int waitTime = 2000 + (_reinitAttempts * 1000); // 2s, 3s, 4s, 5s, 6s
      debugPrint('Waiting $waitTime ms for data...');
      await Future.delayed(Duration(milliseconds: waitTime));

      // Check if we received valid data
      if (_hasReceivedValidData) {
        debugPrint("Received real data, ending reinitialization");
        break;
      } else {
        debugPrint(
          "Data still empty, reinitialization attempt $_reinitAttempts",
        );
      }
    }

    if (!_hasReceivedValidData) {
      debugPrint(
        "Failed to receive valid data after $_maxReinitAttempts attempts",
      );
    }
  }

  Future<void> _setupHRNotifications() async {
    if (!_isHrSubscribed) {
      try {
        debugPrint('Setting up HR notifications (first time)');
        await _hrManager.activateHrService(_device!);
        _isHrSubscribed = true;
        debugPrint('HR notifications set up successfully');
      } catch (e) {
        debugPrint('Failed to set up HR notifications: $e');
      }
    } else {
      debugPrint('HR notifications already set up, skipping');
    }
  }

  Future<void> _setupStepNotifications(List<BluetoothService> services) async {
    if (!_isStepsSubscribed) {
      try {
        debugPrint('Setting up step notifications (first time)');
        // Find the fee0 service and read steps from it
        BluetoothService? fee0Service;
        for (final service in services) {
          final uuid = service.uuid.toString().toLowerCase();
          if (uuid.contains("fee0")) {
            fee0Service = service;
            debugPrint('Found fee0 service for steps: $uuid');
            break;
          }
        }

        if (fee0Service != null) {
          try {
            await _stepsManager.readSteps(fee0Service);
            _isStepsSubscribed = true;
            debugPrint('Steps setup successful through fee0 service');
          } catch (e) {
            debugPrint('Failed to set up steps for fee0 service: $e');
          }
        } else {
          debugPrint('fee0 service not found for steps');
        }
      } catch (e) {
        debugPrint('Failed to set up step notifications: $e');
      }
    } else {
      debugPrint('Step notifications already set up, skipping');
    }
  }

  Future<void> _sendHRControlCommands() async {
    // HR commands are handled within the HR manager
    debugPrint('HR control commands sent via HR manager');
  }

  Future<void> _sendStepStartCommand(List<BluetoothService> services) async {
    try {
      debugPrint('Sending step start command');
      // The step start command is handled in the steps manager
      debugPrint('Step start command sent');
    } catch (e) {
      debugPrint('Failed to send step start command: $e');
    }
  }

  void _startKeepAlive() {
    // Cancel any existing keep-alive timer
    _keepAliveTimer?.cancel();

    // Start new keep-alive timer
    _keepAliveTimer = Timer.periodic(const Duration(seconds: 12), (
      timer,
    ) async {
      if (_isConnected && _device != null) {
        await _sendKeepAliveCommand();
      }
    });
    debugPrint('Keep-alive timer started (12 seconds interval)');
  }

  Future<void> _sendKeepAliveCommand() async {
    try {
      debugPrint('Sending keep-alive command');
      // Send a simple HR control command as keep-alive
      // This is a placeholder - implement actual keep-alive command based on device requirements
      debugPrint('Keep-alive command sent');
    } catch (e) {
      debugPrint('Failed to send keep-alive command: $e');
    }
  }

  Future<void> _sendMiBandInitialization() async {
    debugPrint('Sending Mi Band initialization command');

    try {
      // Send the initialization command that many Mi Bands require
      final initCmd = [0x01, 0x00];
      // Note: We don't have a specific characteristic to send this to,
      // so we'll just log it for now
      debugPrint(
        'Would send init command: ${initCmd.map((b) => "0x${b.toRadixString(16).padLeft(2, '0')}").join(' ')}',
      );
    } catch (e) {
      debugPrint('Failed to send Mi Band initialization command: $e');
    }
  }

  void _onDisconnected() {
    debugPrint('Device disconnected');
    _isConnected = false;
    _connectionSubscription?.cancel();
    _connectionSubscription = null;

    _keepAliveTimer?.cancel();
    _keepAliveTimer = null;

    _reinitTimer?.cancel();
    _reinitTimer = null;

    // Reset subscription flags
    _isHrSubscribed = false;
    _isStepsSubscribed = false;

    // Save current data before disconnecting
    _saveCurrentData();

    _device = null;
    notifyListeners();
  }

  Future<void> disconnect() async {
    debugPrint('Disconnecting...');
    _isConnected = false;

    _connectionSubscription?.cancel();
    _connectionSubscription = null;

    _keepAliveTimer?.cancel();
    _keepAliveTimer = null;

    _reinitTimer?.cancel();
    _reinitTimer = null;

    // Reset subscription flags
    _isHrSubscribed = false;
    _isStepsSubscribed = false;

    if (_device != null) {
      try {
        // Check if device is already disconnected
        final state = await _device!.connectionState.first;
        if (state == BluetoothConnectionState.connected) {
          await _device!.disconnect();
          debugPrint('Disconnected successfully');
        } else {
          debugPrint('Device already disconnected');
        }
      } catch (e) {
        debugPrint('Error during disconnect: $e');
      } finally {
        _device = null;
        notifyListeners();
      }
    } else {
      // Even if device is null, notify listeners to update UI
      notifyListeners();
    }
  }

  bool get isAuthenticated => _authManager.isAuthenticated;
  bool get isConnected => _isConnected && _device != null;

  @override
  void dispose() {
    _keepAliveTimer?.cancel();
    _reinitTimer?.cancel();
    _hrManager.dispose();
    super.dispose();
  }
}
