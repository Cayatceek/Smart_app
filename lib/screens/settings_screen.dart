// lib/screens/settings_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../widgets/shared/setting_card.dart';
import '../providers/theme_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = true;
  bool _vibrationEnabled = true;
  bool _heartRateMonitoring = true;
  bool _sleepTracking = true;
  String _selectedLanguage = 'Русский';

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Настройки устройства',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),

          SettingCard(
            title: 'Внешний вид',
            icon: Icons.palette,
            children: [
              _buildThemeSetting(themeProvider),
            ],
          ),
          const SizedBox(height: 16),

          SettingCard(
            title: 'Уведомления',
            icon: Icons.notifications,
            children: [
              _buildSwitchSetting('Включить уведомления', _notificationsEnabled, (value) {
                setState(() => _notificationsEnabled = value);
              }),
              _buildSwitchSetting('Вибрация', _vibrationEnabled, (value) {
                setState(() => _vibrationEnabled = value);
              }),
            ],
          ),
          const SizedBox(height: 16),

          SettingCard(
            title: 'Мониторинг',
            icon: Icons.monitor_heart,
            children: [
              _buildSwitchSetting('Мониторинг пульса', _heartRateMonitoring, (value) {
                setState(() => _heartRateMonitoring = value);
              }),
              _buildSwitchSetting('Отслеживание сна', _sleepTracking, (value) {
                setState(() => _sleepTracking = value);
              }),
            ],
          ),
          const SizedBox(height: 16),

          SettingCard(
            title: 'Язык',
            icon: Icons.language,
            children: [
              _buildDropdownSetting(
                'Язык приложения',
                _selectedLanguage,
                ['Русский', 'English', 'Deutsch', 'Español'],
                    (value) => setState(() => _selectedLanguage = value!),
              ),
            ],
          ),
          const SizedBox(height: 16),

          SettingCard(
            title: 'О приложении',
            icon: Icons.info,
            children: [
              _buildInfoSetting('Версия', '1.0.0'),
              _buildInfoSetting('Сборка', '2024.01.001'),
              _buildActionSetting('Лицензия', Icons.description, () {
                _showLicenseDialog(context);
              }),
              _buildActionSetting('Политика конфиденциальности', Icons.privacy_tip, () {
                _showPrivacyDialog(context);
              }),
            ],
          ),
          const SizedBox(height: 20),
          _buildDangerZone(),
        ],
      ),
    );
  }

  Widget _buildThemeSetting(ThemeProvider themeProvider) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text('Тема'),
          DropdownButton<String>(
            value: themeProvider.currentThemeString,
            onChanged: (String? newValue) {
              if (newValue != null) {
                themeProvider.setThemeFromString(newValue);
              }
            },
            items: <String>['Системная', 'Светлая', 'Тёмная']
                .map<DropdownMenuItem<String>>((String value) {
              return DropdownMenuItem<String>(
                value: value,
                child: Text(value),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSwitchSetting(String title, bool value, Function(bool) onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: Colors.blue,
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownSetting(String title, String value, List<String> items, Function(String?) onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title),
          DropdownButton<String>(
            value: value,
            onChanged: onChanged,
            items: items.map((String item) {
              return DropdownMenuItem<String>(
                value: item,
                child: Text(item),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoSetting(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title),
          Text(
            value,
            style: const TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildActionSetting(String title, IconData icon, VoidCallback onTap) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, size: 20),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  Widget _buildDangerZone() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Colors.red, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.warning, color: Colors.red),
                SizedBox(width: 8),
                Text(
                  'Опасная зона',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Эти действия нельзя отменить',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.delete, color: Colors.red),
                label: const Text(
                  'Сбросить настройки',
                  style: TextStyle(color: Colors.red),
                ),
                onPressed: () => _showResetDialog(context),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.red),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showLicenseDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Лицензия'),
        content: const SingleChildScrollView(
          child: Text(
            'Mi Band Master\nВерсия 1.0.0\n\nЛицензировано по MIT License.\n\nПриложение для управления устройствами Mi Band через Bluetooth LE.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Закрыть'),
          ),
        ],
      ),
    );
  }

  void _showPrivacyDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Политика конфиденциальности'),
        content: const SingleChildScrollView(
          child: Text(
            'Мы ценим вашу конфиденциальность. Приложение Mi Band Master:\n\n'
                '• Не собирает личные данные\n'
                '• Все данные хранятся локально на устройстве\n'
                '• Для работы требуется только доступ к Bluetooth\n'
                '• Мы не передаем данные третьим лицам',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Понятно'),
          ),
        ],
      ),
    );
  }

  void _showResetDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Сброс настроек'),
        content: const Text('Вы уверены, что хотите сбросить все настройки к значениям по умолчанию? Это действие нельзя отменить.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Настройки сброшены'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            child: const Text(
              'Сбросить',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}