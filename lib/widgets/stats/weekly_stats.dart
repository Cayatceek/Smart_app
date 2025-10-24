// lib/widgets/stats/weekly_stats.dart
import 'package:flutter/material.dart';

class WeeklyStats extends StatelessWidget {
  const WeeklyStats({super.key});

  @override
  Widget build(BuildContext context) {
    return const SingleChildScrollView(
      padding: EdgeInsets.all(20),
      child: Column(
        children: [
          Center(
            child: Column(
              children: [
                Icon(Icons.auto_graph, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  'Графики за неделю',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Text(
                  'Данные по активности за 7 дней',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}