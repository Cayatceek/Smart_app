class StepData {
  final DateTime time;
  final int steps;

  StepData({
    required this.time,
    required this.steps,
  });

  Map<String, dynamic> toJson() => {
    "time": time.toIso8601String(),
    "steps": steps,
  };

  factory StepData.fromJson(Map<String, dynamic> json) => StepData(
    time: DateTime.parse(json["time"]),
    steps: json["steps"],
  );
}
