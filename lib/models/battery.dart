class BatteryData {
  final int level;
  final DateTime time;

  BatteryData({
    required this.level,
    required this.time,
  });

  Map<String, dynamic> toJson() => {
    "level": level,
    "time": time.toIso8601String(),
  };

  factory BatteryData.fromJson(Map<String, dynamic> json) => BatteryData(
    level: json["level"],
    time: DateTime.parse(json["time"]),
  );
}
