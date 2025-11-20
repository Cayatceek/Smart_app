import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BatteryManager {
  int battery = 0;

  // Callback для уведомления об изменении батареи
  Function(int)? onBatteryChanged;

  Future<void> readBattery(List<BluetoothService> services) async {
    debugPrint('Entering readBattery');
    // Use full UUID for Mi Band 6 battery characteristic
    BluetoothCharacteristic? batChar;

    for (final service in services) {
      for (final c in service.characteristics) {
        final uuid = c.uuid.toString().toLowerCase();
        debugPrint(
          'Checking characteristic: $uuid, properties: write=${c.properties.write}, read=${c.properties.read}',
        );
        if (uuid == '00002a19-0000-1000-8000-00805f9b34fb' ||
            uuid.contains('2a19')) {
          batChar = c;
          break;
        }
      }

      if (batChar != null) {
        break;
      }
    }

    if (batChar == null) {
      debugPrint('Характеристика батареи не найдена в 180f');
      return;
    }

    try {
      debugPrint('Reading battery from characteristic: ${batChar.uuid}');
      final value = await batChar.read();
      if (value.isNotEmpty) {
        battery = value[0];
        debugPrint('Батарея: $battery%');

        // Notify listeners
        onBatteryChanged?.call(battery);
      }
    } catch (e) {
      debugPrint('Ошибка чтения батареи: $e');
    }
  }

  Future<void> saveBatteryData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('last_battery', battery);
  }

  Future<void> loadBatteryData() async {
    final prefs = await SharedPreferences.getInstance();
    battery = prefs.getInt('last_battery') ?? 0;
  }
}
