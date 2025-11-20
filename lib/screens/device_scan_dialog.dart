// lib/screens/device_scan_dialog.dart
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:provider/provider.dart';
import '../services/ble_service.dart';

class DeviceScanDialog extends StatefulWidget {
  const DeviceScanDialog({super.key});

  @override
  State<DeviceScanDialog> createState() => _DeviceScanDialogState();
}

class _DeviceScanDialogState extends State<DeviceScanDialog> {
  bool scanning = false;
  late BleService ble;

  @override
  void initState() {
    super.initState();
    ble = Provider.of<BleService>(context, listen: false);
    startScan();
  }

  void startScan() async {
    if (!mounted) return;
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    setState(() => scanning = true);
    try {
      await ble.startScan();
      // Create a local reference to the context to avoid the async gap issue
      final localContext = context;
      Future.delayed(const Duration(seconds: 15), () async {
        if (!localContext.mounted) return;
        if (scanning) {
          await ble.stopScan();
          if (localContext.mounted) {
            setState(() => scanning = false);
          }
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => scanning = false);
      if (mounted) {
        scaffoldMessenger.showSnackBar(
          const SnackBar(content: Text('Включите Bluetooth')),
        );
      }
    }
  }

  @override
  void dispose() {
    ble.stopScan();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;

    return AlertDialog(
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text('Найденные устройства'),
          if (scanning) const CircularProgressIndicator(),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: StreamBuilder<List<ScanResult>>(
          stream: FlutterBluePlus.scanResults,
          initialData: const [],
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final results = snapshot.data ?? [];
            final filtered = results
                .where(
                  (r) =>
                      r.device.platformName.contains('Mi Band') ||
                      r.device.platformName.contains('Mi Smart Band') ||
                      r.device.platformName.contains('Xiaomi') ||
                      r.advertisementData.serviceUuids.any(
                        (uuid) =>
                            uuid.toString().toLowerCase().contains('fee0') ||
                            uuid.toString().toLowerCase().contains('fee1'),
                      ),
                )
                .toList();

            if (filtered.isEmpty) {
              return const Text('Нет устройств...');
            }

            return ListView.builder(
              shrinkWrap: true,
              itemCount: filtered.length,
              itemBuilder: (ctx, i) {
                final r = filtered[i];
                final d = r.device;
                return Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    title: Text(
                      d.platformName.isEmpty ? 'Unknown' : d.platformName,
                      style: TextStyle(
                        color: isDarkMode ? Colors.white : Colors.black,
                      ),
                    ),
                    subtitle: Text(
                      d.remoteId.str,
                      style: TextStyle(
                        color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                      ),
                    ),
                    trailing: Icon(
                      Icons.bluetooth,
                      color: isDarkMode ? Colors.blue[300] : Colors.blue,
                    ),
                    onTap: () async {
                      // Create a local reference to the context to avoid the async gap issue
                      final localContext = context;
                      if (!localContext.mounted) return;
                      setState(() => scanning = false);
                      await ble.stopScan();
                      ble.device = d;
                      await ble.connect();
                      if (localContext.mounted) Navigator.pop(localContext);
                    },
                  ),
                );
              },
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            'Отмена',
            style: TextStyle(color: isDarkMode ? Colors.white : Colors.black),
          ),
        ),
        ElevatedButton(
          onPressed: startScan,
          style: ElevatedButton.styleFrom(
            backgroundColor: isDarkMode ? Colors.blue[700] : Colors.blue,
            foregroundColor: Colors.white,
          ),
          child: const Text('Сканировать снова'),
        ),
      ],
      backgroundColor: isDarkMode ? Colors.grey[850] : Colors.white,
    );
  }
}
