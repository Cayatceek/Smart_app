class HeartRate {
  final DateTime time;
  final int bpm;

  HeartRate({
    required this.time,
    required this.bpm,
  });

  Map<String, dynamic> toJson() => {
    "time": time.toIso8601String(),
    "bpm": bpm,
  };

  factory HeartRate.fromJson(Map<String, dynamic> json) => HeartRate(
    time: DateTime.parse(json["time"]),
    bpm: json["bpm"],
  );
}
