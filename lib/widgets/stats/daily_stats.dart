// lib/widgets/stats/daily_stats.dart
import 'package:flutter/material.dart';

class DailyStats extends StatelessWidget {
  const DailyStats({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          _buildStatCard('Шаги', '8,234', 'цель: 10,000', Icons.directions_walk, Colors.green),
          const SizedBox(height: 16),
          _buildStatCard('Дистанция', '6.2 км', 'цель: 8 км', Icons.directions_run, Colors.blue),
          const SizedBox(height: 16),
          _buildStatCard('Калории', '420 ккал', 'сожжено', Icons.local_fire_department, Colors.orange),
          const SizedBox(height: 16),
          _buildStatCard('Сон', '7ч 30м', 'глубокий: 2ч 15м', Icons.nightlight_round, Colors.purple),
          const SizedBox(height: 16),
          _buildHeartRateStats(),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, String subtitle, IconData icon, Color color) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withAlpha(25),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeartRateStats() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: const Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.favorite, color: Colors.red),
                SizedBox(width: 8),
                Text(
                  'Пульс',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                HeartRateItem('Средний', '72', 'уд/мин'),
                HeartRateItem('Макс.', '125', 'уд/мин'),
                HeartRateItem('Мин.', '58', 'уд/мин'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class HeartRateItem extends StatelessWidget {
  final String title;
  final String value;
  final String unit;

  const HeartRateItem(this.title, this.value, this.unit, {super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.red,
          ),
        ),
        Text(
          unit,
          style: const TextStyle(
            fontSize: 10,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }
}