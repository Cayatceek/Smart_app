import 'package:flutter/material.dart';

class StatusTile extends StatelessWidget {
  final String title;
  final String value;

  const StatusTile({super.key, required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(8),
      child: ListTile(
        title: Text(title),
        trailing: Text(value, style: const TextStyle(fontSize: 18)),
      ),
    );
  }
}
