// lib/widgets/shared/app_bar.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/connection_provider.dart';

class CustomAppBar extends StatelessWidget {
  final int selectedIndex;

  const CustomAppBar({super.key, required this.selectedIndex});

  @override
  Widget build(BuildContext context) {
    String appBarTitle = 'Главная';
    if (selectedIndex == 1) appBarTitle = 'Статистика';
    if (selectedIndex == 2) appBarTitle = 'Настройки';

    IconData icon = Icons.dashboard;
    if (selectedIndex == 1) icon = Icons.bar_chart;
    if (selectedIndex == 2) icon = Icons.settings;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF00BCD4),
            Color(0xFF0097A7),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: Colors.white.withAlpha(51),
            child: Icon(icon, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                appBarTitle,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              _ConnectionStatusText(),
            ],
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.notifications_none, color: Colors.white),
            onPressed: () {},
          ),
        ],
      ),
    );
  }
}

class _ConnectionStatusText extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<ConnectionProvider>(
      builder: (context, provider, child) {
        return Text(
          provider.isConnected ? 'Подключено' : 'Не подключено',
          style: TextStyle(
            color: Colors.white.withAlpha(204),
            fontSize: 12,
          ),
        );
      },
    );
  }
}