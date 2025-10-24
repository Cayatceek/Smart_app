import 'package:flutter/material.dart';
import '../widgets/steps_chart.dart';

class DataScreen extends StatelessWidget {
  const DataScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Данные Mi Band")),
      body: Column(
        children: const [
          Expanded(child: StepsChart()),
          Text("Пульс: -- bpm"),
          Text("Батарея: 100%"),
        ],
      ),
    );
  }
}
