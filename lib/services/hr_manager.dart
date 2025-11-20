import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'dart:async';

class HrManager with ChangeNotifier {
  int _hr = 0;
  bool _isHrActive = false;
  BluetoothCharacteristic? _hrNotify;
  BluetoothCharacteristic? _hrControl;

  final ValueNotifier<int> _hrValueNotifier = ValueNotifier<int>(0);
  ValueNotifier<int> get hrValueNotifier => _hrValueNotifier;

  Function(int)? onHrChanged;

  int get hr => _hr;
  bool get isHrActive => _isHrActive;

  set hr(int value) {
    _hr = value;
    _hrValueNotifier.value = value;
    // Only consider data valid if we have meaningful HR
    if (value > 30 && value < 220) {
      onHrChanged?.call(_hr);
    }
    notifyListeners();
  }

  Future<void> activateHrService(BluetoothDevice device) async {
    debugPrint('Activating HR service for device: ${device.remoteId}');

    try {
      // Discover services to find HR service
      final services = await device.discoverServices();

      // Look for HR service (FEE0) which contains HR characteristics for Mi Band 6
      BluetoothService? hrService;
      for (final service in services) {
        final uuid = service.uuid.toString().toLowerCase();
        debugPrint('Checking service: $uuid');
        if (uuid.contains("fee0")) {
          // Mi Band 6 HR service
          hrService = service;
          debugPrint('Found HR service: $uuid');
          break;
        }
      }

      if (hrService == null) {
        debugPrint(
          'HR service not found, trying to list all services for debugging:',
        );
        for (final service in services) {
          final uuid = service.uuid.toString().toLowerCase();
          debugPrint('  Service: $uuid');
          for (final characteristic in service.characteristics) {
            final charUuid = characteristic.uuid.toString().toLowerCase();
            debugPrint('    Characteristic: $charUuid');
          }
        }
        return;
      }

      // Find HR measurement characteristic (0006) and HR control characteristic (0008)
      for (final characteristic in hrService.characteristics) {
        final uuid = characteristic.uuid.toString().toLowerCase();
        debugPrint('Checking HR characteristic: $uuid');

        // For Mi Band 6, we need to look for the standard HR measurement characteristic
        // Heart Rate Measurement characteristic UUID is 00002a37-0000-1000-8000-00805f9b34fb
        if (uuid.contains("2a37")) {
          _hrNotify = characteristic;
          debugPrint('Found HR measurement characteristic: $uuid');
        }
        // Heart Rate Control Point characteristic UUID is 00002a39-0000-1000-8000-00805f9b34fb
        else if (uuid.contains("2a39")) {
          _hrControl = characteristic;
          debugPrint('Found HR control characteristic: $uuid');
        }
        // Fallback to previous method for compatibility
        else if (uuid.startsWith("00000006") && _hrNotify == null) {
          _hrNotify = characteristic;
          debugPrint('Found fallback HR measurement characteristic: $uuid');
        } else if (uuid.startsWith("00000008") && _hrControl == null) {
          _hrControl = characteristic;
          debugPrint('Found fallback HR control characteristic: $uuid');
        }
      }

      if (_hrNotify == null || _hrControl == null) {
        debugPrint(
          'HR characteristics not found: hrNotify=${_hrNotify != null}, hrControl=${_hrControl != null}',
        );
        return;
      }

      // Enable HR notifications with Mi Band 6 specific commands
      debugPrint('Enabling HR notifications');
      await _hrNotify!.setNotifyValue(true);

      // Increased delay after enabling notifications to ensure device is ready
      debugPrint(
        'Waiting 1000ms for device to be ready after enabling notifications',
      );
      await Future.delayed(Duration(milliseconds: 1000));

      // Send HR control commands to start continuous heart rate monitoring (Mi Band 6 specific)
      // IMPORTANT: Send commands AFTER enabling notifications
      debugPrint('Sending HR control commands');

      // Mi Band 6 specific HR control commands
      // Using the standard Heart Rate Control Point characteristic
      List<List<int>> hrControlCommands = [
        [0x15, 0x01, 0x01], // Start real-time heart rate measurement
        [0x15, 0x02, 0x01], // Continue heart rate measurement
      ];

      // Also try the direct command for Mi Band 6
      List<int> miBandHrCommand = [
        0x2A,
        0x01,
        0x01,
      ]; // Mi Band specific HR command

      for (int i = 0; i < hrControlCommands.length; i++) {
        debugPrint(
          'Sending HR control command ${i + 1}/${hrControlCommands.length}: ${hrControlCommands[i]}',
        );
        try {
          await _hrControl!.write(hrControlCommands[i]);
          debugPrint('HR control command ${i + 1} sent successfully');
        } catch (e) {
          debugPrint('Failed to send HR control command ${i + 1}: $e');
        }
        await Future.delayed(Duration(milliseconds: 500));
      }

      // Send Mi Band specific command
      debugPrint('Sending Mi Band specific HR command: $miBandHrCommand');
      try {
        await _hrControl!.write(miBandHrCommand);
        debugPrint('Mi Band specific HR command sent successfully');
      } catch (e) {
        debugPrint('Failed to send Mi Band specific HR command: $e');
      }

      // Additional delay after sending all commands
      await Future.delayed(Duration(milliseconds: 1000));

      // Set up listener for HR notifications AFTER sending control commands
      debugPrint('Setting up HR notification listener');
      _hrNotify!.lastValueStream.listen(
        (value) {
          debugPrint('Raw HR notification: $value (length: ${value.length})');

          // Handle empty notifications
          if (value.isEmpty) {
            debugPrint('HR notification is empty - normal, ignoring');
            return;
          }

          // Parse HR data from Mi Band 6
          if (value.length >= 2) {
            try {
              // Log the full data for debugging
              final hexValues = value
                  .map((b) => '0x${b.toRadixString(16).padLeft(2, '0')}')
                  .join(' ');
              debugPrint('HR data in hex: $hexValues');

              // Mi Band HR format: [flags, bpm, ...]
              // Flags byte indicates format:
              // Bit 0: HR format (0 = UINT8, 1 = UINT16)
              // Bit 1-2: Sensor contact status
              // Bit 3: Energy expended status
              // Bit 4: RR-Interval status

              final flags = value[0];
              final isUint16 = (flags & 0x01) == 0x01;

              int bpm;
              if (isUint16 && value.length >= 3) {
                // 16-bit BPM value
                bpm = (value[1] << 8) | value[2];
                debugPrint('16-bit HR format detected, BPM: $bpm');
              } else {
                // 8-bit BPM value (most common)
                bpm = value[1];
                debugPrint('8-bit HR format detected, BPM: $bpm');
              }

              // Validate BPM range (reasonable HR values)
              if (bpm >= 30 && bpm <= 220) {
                hr = bpm;
                debugPrint('HR: $bpm BPM');
              } else {
                debugPrint('HR value out of range ($bpm), ignoring');
              }
            } catch (e) {
              debugPrint('Error parsing HR data: $e');
            }
          } else {
            debugPrint(
              'HR notification data too short: length=${value.length}',
            );
          }
        },
        onError: (error) {
          debugPrint('HR notification error: $error');
        },
      );

      // Set HR as active
      _isHrActive = true;
      notifyListeners();

      debugPrint('HR service activated successfully');
    } catch (e) {
      debugPrint('Error activating HR service: $e');
      _isHrActive = false;
    }
  }

  Future<void> deactivateHrService() async {
    _isHrActive = false;
    notifyListeners();
    debugPrint('HR service deactivated');
  }

  @override
  void dispose() {
    _hrValueNotifier.dispose();
    super.dispose();
  }
}
