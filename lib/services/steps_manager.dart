import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

class StepsManager with ChangeNotifier {
  int _steps = 0;
  double _distanceKm = 0.0;
  int _calories = 0;
  List<int>? _rawStepData; // Store raw step data for UI display
  BluetoothCharacteristic? _stepNotify;
  BluetoothCharacteristic? _stepRequest;

  Function(int)? onStepsChanged;

  int get steps => _steps;
  double get distanceKm => _distanceKm;
  int get calories => _calories;
  List<int>? get rawStepData => _rawStepData; // Getter for raw data

  set steps(int value) {
    _steps = value;
    // Only consider data valid if we have meaningful step count
    if (value > 0) {
      onStepsChanged?.call(_steps);
    }
    notifyListeners();
  }

  Future<void> readSteps(BluetoothService service) async {
    final serviceUuid = service.uuid.toString().toLowerCase();
    debugPrint(
      'Entering _readSteps for service: $serviceUuid - MUST be after HR activation',
    );

    // Only process the correct Mi Band 6 activity service (fee0 contains steps characteristics)
    if (!serviceUuid.contains("fee0")) {
      debugPrint('Skipping service $serviceUuid - not Mi Band 6 fee0 service');
      return;
    }

    debugPrint('Processing Mi Band 6 fee0 service');

    // Find step characteristics
    for (final c in service.characteristics) {
      final uuid = c.uuid.toString().toLowerCase();
      debugPrint(
        'Checking characteristic: $uuid, properties: write=${c.properties.write}, read=${c.properties.read}, notify=${c.properties.notify}',
      );

      // Main step characteristic for notifications (00000007)
      if (uuid.startsWith("00000007") && c.properties.notify) {
        _stepNotify = c;
      }

      // Specific step request characteristic (00000017)
      if (uuid.startsWith("00000017") &&
          (c.properties.write || c.properties.writeWithoutResponse)) {
        _stepRequest = c;
      }
    }

    if (_stepNotify == null) {
      debugPrint('Step notification characteristic (0007) not found');
      return;
    }

    debugPrint(
      'Step char: ${_stepNotify!.uuid}, properties: write=${_stepNotify!.properties.write}, read=${_stepNotify!.properties.read}, notify=${_stepNotify!.properties.notify}',
    );

    // Set up step notifications (CRITICAL for step data)
    if (_stepNotify!.properties.notify) {
      try {
        debugPrint(
          'Setting notify value for step characteristic: ${_stepNotify!.uuid}',
        );
        await _stepNotify!.setNotifyValue(true);
        debugPrint('Notify value set successfully for steps');
      } catch (e) {
        debugPrint('Failed to set notify value for step characteristic: $e');
      }
    }

    // Helper function to convert two bytes to 16-bit integer
    int to16(int low, int high) => (high << 8) | low;

    // Function to parse step data from Mi Band 6 packet
    void parseSteps(List<int> data) {
      // Based on the Mi Band 6 packet format you provided:
      // [12, 197, 26, 0, 0, 198, 20, 0, 0, 205, 0, 0, 0]
      // Where:
      // - First byte (12) is flags/type
      // - Bytes 1-2: Steps (little-endian) = 26*256 + 197 = 6853 steps
      // - Bytes 5-6: Distance (little-endian) = 20*256 + 198 = 5318 → 5.318 km
      // - Bytes 9-10: Calories (little-endian) = 0*256 + 205 = 205 kcal

      if (data.length < 11) return;

      // Parse steps (bytes 1-2, little-endian)
      int steps = to16(data[1], data[2]);

      // Parse distance (bytes 5-6, little-endian)
      int distanceRaw = to16(data[5], data[6]);
      double distanceKm = distanceRaw / 1000.0; // Convert to kilometers

      // Parse calories (bytes 9-10, little-endian)
      int calories = to16(data[9], data[10]);

      debugPrint("👣 Steps: $steps");
      debugPrint("📏 Distance: ${distanceKm.toStringAsFixed(3)} km");
      debugPrint("🔥 Calories: $calories kcal");

      // Update the values
      this.steps = steps;
      _distanceKm = distanceKm;
      _calories = calories;
      notifyListeners();
    }

    // Function to parse daily summary (0x10 packet)
    void parseDailySummary(List<int> data) {
      if (data[0] != 0x10) return;
      if (data.length < 11) return;

      int year = 2000 + data[1];
      int month = data[2];
      int day = data[3];

      // Parse steps (bytes 4-5, little-endian)
      int steps = to16(data[4], data[5]);

      // Parse distance (bytes 6-7, little-endian)
      int distanceRaw = to16(data[6], data[7]);
      double km = distanceRaw / 1000.0; // Convert to kilometers

      // Parse calories (bytes 8-9, little-endian)
      int calories = to16(data[8], data[9]);

      debugPrint("📅 $year-$month-$day");
      debugPrint("👣 Steps: $steps");
      debugPrint("📏 Distance: $km km");
      debugPrint("🔥 Calories: $calories");

      // Update the values with daily summary
      this.steps = steps;
      _distanceKm = km;
      _calories = calories;
      notifyListeners();
    }

    // Function to parse activity packet (0x0C) - the actual format being received
    void parseActivityPacket(List<int> data) {
      if (data.length < 10) return;

      // Parse steps (bytes 1-2, little-endian)
      int steps = data[1] + (data[2] << 8);

      // Parse distance (bytes 5-6, little-endian)
      int distance = data[5] + (data[6] << 8);
      double distanceKm = distance / 1000.0; // Convert to kilometers

      // Parse calories (bytes 9-10, little-endian) - according to user packet analysis
      int calories = data.length > 10
          ? (data[9] + (data[10] << 8))
          : (data.length > 9 ? data[9] : 0);

      debugPrint("Parsed STEPS: $steps, CAL: $calories, DIST: $distanceKm");

      // Update the values
      this.steps = steps;
      _distanceKm = distanceKm;
      _calories = calories;
      notifyListeners();
    }

    // Set up listener for step notifications
    _stepNotify!.lastValueStream.listen(
      (value) {
        debugPrint('Raw step notification: $value');

        // Store raw data for UI display
        _rawStepData = value;
        notifyListeners();

        // Handle empty notifications
        if (value.isEmpty) {
          debugPrint('Step notification is empty - normal, ignoring');
          return;
        }

        // Parse step data from Mi Band 6
        if (value.length >= 4) {
          try {
            // Mi Band step format: [0x12, ...] for activity packets
            if (value[0] == 0x12) {
              debugPrint("Received minute activity packet (0x12)");
              parseSteps(value);
            }
            // Daily summary packet (0x10) - what we actually want
            else if (value[0] == 0x10) {
              debugPrint("Received daily summary packet (0x10)");
              parseDailySummary(value);
            }
            // Actual activity packet (0x0C) - the one being received
            else if (value[0] == 0x0C) {
              debugPrint("Received activity packet (0x0C)");
              parseActivityPacket(value);
            }
            // Fallback to old format if needed
            else if (value[0] == 0x07) {
              final stepCount =
                  (value[1] & 0xFF) |
                  ((value[2] & 0xFF) << 8) |
                  ((value[3] & 0xFF) << 16);

              debugPrint('Steps parsed successfully: $stepCount');
              steps = stepCount;
              // Reset distance and calories for fallback
              _distanceKm = 0.0;
              _calories = 0;
              notifyListeners();
            }
          } catch (e) {
            debugPrint('Error parsing steps: $e');
          }
        } else {
          debugPrint(
            'Step notification data too short: length=${value.length}',
          );
        }
      },
      onError: (error) {
        debugPrint('Step notification error: $error');
      },
    );

    // CRITICAL: Add delay before requesting steps to ensure notifications are active
    debugPrint(
      'Waiting 1000ms before requesting steps to ensure notifications are active',
    );
    await Future.delayed(Duration(milliseconds: 1000));

    // Request step data AFTER HR is activated (CRITICAL)
    if (_stepRequest != null) {
      try {
        debugPrint('Sending step request command to: ${_stepRequest!.uuid}');

        // Mi Band 6 specific step request command to get daily summaries
        List<int> stepCommand = [0x01, 0x01]; // Request daily summaries

        // ALWAYS use writeWithoutResponse for Mi Band 6
        if (_stepRequest!.properties.writeWithoutResponse) {
          await _stepRequest!.write(stepCommand, withoutResponse: true);
        } else if (_stepRequest!.properties.write) {
          await _stepRequest!.write(stepCommand, withoutResponse: false);
        }
        debugPrint('Step request command sent successfully');
      } catch (e) {
        debugPrint('Step request command failed: $e');
      }
    } else {
      debugPrint('Step request characteristic not found');
    }

    // DO NOT attempt direct read - it will fail with GATT_READ_NOT_PERMITTED
    debugPrint('Skipping direct read of steps - not supported on Mi Band 6');
  }
}
