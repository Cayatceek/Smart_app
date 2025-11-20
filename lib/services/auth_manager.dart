import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:hex/hex.dart';
import 'package:collection/collection.dart';
import 'dart:async';

class AuthManager {
  bool isAuthenticated = false;

  Future<bool> authenticate(BluetoothDevice device) async {
    final prefs = await SharedPreferences.getInstance();
    final authKeyHex = prefs.getString('auth_key');
    debugPrint('Retrieved auth key: $authKeyHex');

    if (authKeyHex == null) {
      debugPrint('Auth key не задан');
      return false;
    }

    // Clean hex string
    String cleanedKey = authKeyHex.toLowerCase();
    if (cleanedKey.startsWith('0x')) cleanedKey = cleanedKey.substring(2);
    cleanedKey = cleanedKey.replaceAll(RegExp(r'[^0-9a-f]'), '');
    debugPrint('Cleaned auth key: $cleanedKey (length: ${cleanedKey.length})');
    if (cleanedKey.length != 32) {
      debugPrint(
        'Auth key неверной длины: ${cleanedKey.length} (ожидается 32)',
      );
      return false;
    }
    final authKey = HEX.decode(cleanedKey); // 16 bytes

    final services = await device.discoverServices();

    final fee1Service = services.firstWhereOrNull(
      (s) =>
          s.uuid.toString().toLowerCase() ==
          '0000fee1-0000-1000-8000-00805f9b34fb',
    );
    final fallbackFee1 = services.firstWhereOrNull(
      (s) => s.uuid.toString().toLowerCase().contains('fee1'),
    );
    if (fee1Service == null && fallbackFee1 == null) {
      debugPrint('Сервис fee1 не найден (и fallback тоже)');
      return false;
    }
    final serviceToUse = fee1Service ?? fallbackFee1!;
    debugPrint('Используем сервис fee1: ${serviceToUse.uuid}');

    // Find auth char (prefer exact uuid)
    BluetoothCharacteristic? authChar =
        serviceToUse.characteristics.firstWhereOrNull(
          (c) =>
              c.uuid.toString().toLowerCase() ==
              '00000009-0000-3512-2118-0009af100700',
        ) ??
        serviceToUse.characteristics.firstWhereOrNull(
          (c) => c.uuid.toString().toLowerCase().contains('00000009-'),
        );

    // fallback to any notify+write or any writable
    if (authChar == null) {
      authChar = serviceToUse.characteristics.firstWhereOrNull(
        (c) =>
            (c.properties.write || c.properties.writeWithoutResponse) &&
            c.properties.notify,
      );
      authChar ??= serviceToUse.characteristics.firstWhereOrNull(
        (c) => c.properties.write || c.properties.writeWithoutResponse,
      );
    }

    if (authChar == null) {
      debugPrint('Не найдена характеристика аутентификации в fee1');
      return false;
    }

    debugPrint('Используем характеристику аутентификации: ${authChar.uuid}');
    // Ensure notify is enabled BEFORE sending request
    try {
      await authChar.setNotifyValue(true);
    } catch (e) {
      debugPrint('Не удалось включить уведомления на authChar: $e');
      return false;
    }

    final completer = Completer<bool>();
    StreamSubscription<List<int>>? sub;

    sub = authChar.lastValueStream.listen((value) async {
      try {
        if (value.isEmpty) return;
        debugPrint('Auth response: ${HEX.encode(value)}');

        // Ignore echo 01 08
        if (value.length >= 2 && value[0] == 0x01 && value[1] == 0x08) {
          debugPrint('Echo 0108 — игнорируем');
          return;
        }

        // Find any occurrence of 0x10 0x01 inside the packet
        int idx = -1;
        for (int i = 0; i + 1 < value.length; i++) {
          if (value[i] == 0x10 && value[i + 1] == 0x01) {
            idx = i;
            break;
          }
        }

        // Also check for 0x10 0x02 pattern
        if (idx == -1) {
          for (int i = 0; i + 1 < value.length; i++) {
            if (value[i] == 0x10 && value[i + 1] == 0x02) {
              idx = i;
              break;
            }
          }
        }

        if (idx == -1) {
          debugPrint(
            'Non-auth response or unknown format: ${HEX.encode(value)}',
          );
          return;
        }

        final base = idx; // position of 0x10
        if (value.length <= base + 2) {
          debugPrint('Auth packet too short, waiting for more data.');
          return;
        }

        // CASE: 10 02 01 XX XX XX ...  (final confirmation)
        if (value.length >= base + 3 &&
            value[base] == 0x10 &&
            value[base + 1] == 0x02 &&
            value[base + 2] == 0x01) {
          debugPrint(
            'Final confirmation (10 02 01) — authentication fully complete',
          );
          isAuthenticated = true;
          if (!completer.isCompleted) completer.complete(true);
          return;
        }

        final marker = value[base + 2];

        // Case: 10 01 01  -> success
        if (marker == 0x01) {
          debugPrint('Authentication successful (10 01 01)');
          isAuthenticated = true;
          if (!completer.isCompleted) completer.complete(true);
          return;
        }

        // Case: 10 01 04 -> fail
        if (marker == 0x04) {
          debugPrint('Authentication failed (10 01 04)');
          if (!completer.isCompleted) completer.complete(false);
          return;
        }

        // Case: 10 01 00 <16 bytes>  -> challenge at base+3..base+18
        if (marker == 0x00 && value.length >= base + 19) {
          final challenge = value.sublist(base + 3, base + 19);
          debugPrint('Challenge found at base+3: ${HEX.encode(challenge)}');
          // encrypt and respond
          try {
            final enc = encrypt.Encrypter(
              encrypt.AES(
                encrypt.Key(Uint8List.fromList(authKey)),
                mode: encrypt.AESMode.ecb,
                padding: null,
              ),
            );
            final encryptedChallenge = enc.encryptBytes(challenge).bytes;
            debugPrint(
              'Encrypted challenge: ${HEX.encode(encryptedChallenge)}',
            );
            await authChar!.write(
              [0x02, 0x08] + encryptedChallenge,
              withoutResponse: true,
            );
          } catch (e) {
            debugPrint('Ошибка шифрования/отправки challenge: $e');
            if (!completer.isCompleted) completer.complete(false);
          }
          return;
        }

        // Case: sometimes device sends 10 01 81 01 <16 bytes> (as you've observed)
        // marker == 0x81 and next byte 0x01 -> challenge at base+4..base+19
        if (marker == 0x81 &&
            value.length >= base + 20 &&
            value[base + 3] == 0x01) {
          final challenge = value.sublist(base + 4, base + 20);
          debugPrint(
            'Challenge found at base+4 (81 01 variant): ${HEX.encode(challenge)}',
          );
          try {
            final enc = encrypt.Encrypter(
              encrypt.AES(
                encrypt.Key(Uint8List.fromList(authKey)),
                mode: encrypt.AESMode.ecb,
                padding: null,
              ),
            );
            final encryptedChallenge = enc.encryptBytes(challenge).bytes;
            debugPrint(
              'Encrypted challenge: ${HEX.encode(encryptedChallenge)}',
            );
            await authChar!.write(
              [0x02, 0x08] + encryptedChallenge,
              withoutResponse: true,
            );
          } catch (e) {
            debugPrint('Ошибка шифрования/отправки challenge (81 variant): $e');
            if (!completer.isCompleted) completer.complete(false);
          }
          return;
        }

        // If we reach here — unknown subformat; log and keep waiting (device may send multiple fragments)
        debugPrint('Unknown auth response subformat: ${HEX.encode(value)}');
      } catch (e) {
        debugPrint('Exception in auth listener: $e');
        if (!completer.isCompleted) completer.complete(false);
      }
    });

    // STEP 1: Request challenge
    debugPrint('STEP 1: Requesting challenge');
    try {
      await authChar.write([0x01, 0x08], withoutResponse: true);
    } catch (e) {
      debugPrint('Ошибка на шаге 1 (запрос challenge): $e');
      await sub.cancel();
      return false;
    }

    // Wait for result with timeout
    final result = await completer.future.timeout(
      const Duration(seconds: 12),
      onTimeout: () {
        debugPrint('Authentication timeout');
        return false;
      },
    );

    await sub.cancel();

    debugPrint('Authentication result: $result');
    return result;
  }

  Future<void> saveAuthStatus() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_authenticated', isAuthenticated);
  }

  Future<void> loadAuthStatus() async {
    final prefs = await SharedPreferences.getInstance();
    isAuthenticated = prefs.getBool('is_authenticated') ?? false;
  }
}
