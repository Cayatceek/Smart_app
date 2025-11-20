import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/ble_service.dart';

class ComprehensiveScreen extends StatefulWidget {
  const ComprehensiveScreen({super.key});

  @override
  State<ComprehensiveScreen> createState() => _ComprehensiveScreenState();
}

class _ComprehensiveScreenState extends State<ComprehensiveScreen> {
  String _userName = '';
  String _userWeight = '';
  String _userHeight = '';
  String _userAge = '';

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  Future<void> _loadProfileData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userName = prefs.getString('user_name') ?? '';
      _userWeight = prefs.getString('user_weight') ?? '';
      _userHeight = prefs.getString('user_height') ?? '';
      _userAge = prefs.getString('user_age') ?? '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final ble = Provider.of<BleService>(context);
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Комплексная статистика'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              // Refresh data
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Обновление данных...')),
              );
            },
          ),
        ],
        elevation: 0,
        backgroundColor: theme.colorScheme.primary.withValues(
          alpha: isDarkMode ? 0.2 : 0.1,
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Device connection status
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: ble.isConnected
                            ? Colors.green.withValues(alpha: 0.2)
                            : Colors.red.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        ble.isConnected
                            ? Icons.bluetooth_connected
                            : Icons.bluetooth_disabled,
                        color: ble.isConnected ? Colors.green : Colors.red,
                        size: 30,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ble.isConnected
                                ? ble.device!.platformName
                                : 'Нет подключения',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            ble.isConnected ? 'Подключено' : 'Отключено',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (ble.isConnected)
                      ElevatedButton(
                        onPressed: ble.disconnect,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Отключить'),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Steps section
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.blue.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.directions_walk,
                            color: Colors.blue,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Шаги',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${ble.steps}',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: (ble.steps / 10000.0).clamp(
                        0.0,
                        1.0,
                      ), // Assuming 10,000 steps goal
                      backgroundColor: Colors.grey[300],
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(3),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      ble.steps >= 10000
                          ? 'Цель достигнута! 🎉'
                          : 'Ещё ${10000 - ble.steps}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isDarkMode ? Colors.blue[400] : Colors.blue,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Detailed step information
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDarkMode ? Colors.grey[800] : Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          // Distance
                          Column(
                            children: [
                              Icon(
                                Icons.map,
                                color: isDarkMode
                                    ? Colors.blue[400]
                                    : Colors.blue,
                                size: 20,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${ble.distanceKm.toStringAsFixed(2)} km',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: isDarkMode
                                      ? Colors.blue[400]
                                      : Colors.blue,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Дистанция',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: Colors.grey[600],
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          // Separator
                          Container(
                            height: 40,
                            width: 1,
                            color: Colors.grey[400],
                          ),
                          // Calories
                          Column(
                            children: [
                              Icon(
                                Icons.local_fire_department,
                                color: isDarkMode
                                    ? Colors.orange[400]
                                    : Colors.orange,
                                size: 20,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${ble.calories} kcal',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: isDarkMode
                                      ? Colors.orange[400]
                                      : Colors.orange,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Калории',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: Colors.grey[600],
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Heart Rate section
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.red.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.favorite,
                            color: Colors.red,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Пульс',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              ValueListenableBuilder<int>(
                                valueListenable: ble.hrValueNotifier,
                                builder: (context, hrValue, child) {
                                  return Text(
                                    hrValue > 0 ? '$hrValue BPM' : 'Нет данных',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: Colors.grey[600],
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    ValueListenableBuilder<int>(
                      valueListenable: ble.hrValueNotifier,
                      builder: (context, hrValue, child) {
                        if (hrValue > 0) {
                          return Column(
                            children: [
                              const SizedBox(height: 12),
                              LinearProgressIndicator(
                                value: (hrValue / 200.0).clamp(
                                  0.0,
                                  1.0,
                                ), // Assuming max 200 BPM
                                backgroundColor: Colors.grey[300],
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.red,
                                ),
                                minHeight: 6,
                                borderRadius: BorderRadius.circular(3),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                hrValue < 60
                                    ? 'Ниже нормы'
                                    : hrValue > 100
                                    ? 'Выше нормы'
                                    : 'Норма',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: hrValue < 60 || hrValue > 100
                                      ? Colors.orange
                                      : Colors.green,
                                ),
                              ),
                            ],
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // User Profile Summary with BMI
            if (_userName.isNotEmpty || _userWeight.isNotEmpty || _userHeight.isNotEmpty)
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.purple.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.account_circle,
                              color: Colors.purple,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Профиль пользователя',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _userName.isNotEmpty ? _userName : 'Пользователь',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          if (_userAge.isNotEmpty)
                            Column(
                              children: [
                                Icon(
                                  Icons.cake,
                                  color: Colors.blue,
                                  size: 20,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '$_userAge лет',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Возраст',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: Colors.grey[600],
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          if (_userWeight.isNotEmpty)
                            Column(
                              children: [
                                Icon(
                                  Icons.monitor_weight,
                                  color: Colors.green,
                                  size: 20,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${_userWeight} кг',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Вес',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: Colors.grey[600],
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          if (_userHeight.isNotEmpty)
                            Column(
                              children: [
                                Icon(
                                  Icons.straighten,
                                  color: Colors.orange,
                                  size: 20,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${_userHeight} см',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Рост',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: Colors.grey[600],
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                      if (_userWeight.isNotEmpty && _userHeight.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        _buildBMICalculator(double.parse(_userWeight), double.parse(_userHeight)),
                      ],
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),

            // Health Tips Section
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.teal.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.tips_and_updates,
                            color: Colors.teal,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Советы по здоровью',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildHealthTip(ble.steps, ble.calories),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Activity Summary
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.indigo.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.analytics,
                            color: Colors.indigo,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Анализ активности',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildActivityAnalysis(ble.steps, ble.distanceKm, ble.calories),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // BMI Calculator Widget
  Widget _buildBMICalculator(double weight, double height) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    
    // Calculate BMI: weight (kg) / (height (m))²
    double heightInMeters = height / 100;
    double bmi = weight / (heightInMeters * heightInMeters);
    
    String bmiCategory;
    Color bmiColor;
    
    if (bmi < 18.5) {
      bmiCategory = 'Недостаточный вес';
      bmiColor = Colors.blue;
    } else if (bmi < 25) {
      bmiCategory = 'Нормальный вес';
      bmiColor = Colors.green;
    } else if (bmi < 30) {
      bmiCategory = 'Избыточный вес';
      bmiColor = Colors.orange;
    } else {
      bmiCategory = 'Ожирение';
      bmiColor = Colors.red;
    }
    
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDarkMode ? Colors.grey[800] : Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(
            'Индекс массы тела (BMI)',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${bmi.toStringAsFixed(1)} - $bmiCategory',
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: bmiColor,
            ),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: (bmi / 40).clamp(0.0, 1.0),
            backgroundColor: Colors.grey[300],
            valueColor: AlwaysStoppedAnimation<Color>(bmiColor),
            minHeight: 6,
            borderRadius: BorderRadius.circular(3),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Недостаток', style: theme.textTheme.bodySmall),
              Text('Норма', style: theme.textTheme.bodySmall),
              Text('Избыток', style: theme.textTheme.bodySmall),
            ],
          ),
        ],
      ),
    );
  }

  // Health Tips Widget
  Widget _buildHealthTip(int steps, int calories) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    
    String tipTitle;
    String tipDescription;
    IconData tipIcon;
    Color tipColor;
    
    if (steps < 5000) {
      tipTitle = 'Пора двигаться!';
      tipDescription = 'Постарайтесь пройти хотя бы 10000 шагов сегодня. Даже небольшая активность полезна для здоровья.';
      tipIcon = Icons.directions_walk;
      tipColor = Colors.blue;
    } else if (steps < 10000) {
      tipTitle = 'Хороший прогресс!';
      tipDescription = 'Вы уже прошли ${steps} шагов. Постарайтесь достичь цели в 10 000 шагов для отличного самочувствия.';
      tipIcon = Icons.thumb_up;
      tipColor = Colors.green;
    } else {
      tipTitle = 'Отличная работа!';
      tipDescription = 'Поздравляем! Вы прошли ${steps} шагов. Так держать! Регулярная активность укрепляет здоровье.';
      tipIcon = Icons.celebration;
      tipColor = Colors.purple;
    }
    
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDarkMode ? Colors.grey[800] : Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            tipIcon,
            color: tipColor,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tipTitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: tipColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tipDescription,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Activity Analysis Widget
  Widget _buildActivityAnalysis(int steps, double distance, int calories) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    
    // Calculate estimated activity level
    String activityLevel;
    Color levelColor;
    
    if (steps < 3000) {
      activityLevel = 'Низкая активность';
      levelColor = Colors.grey;
    } else if (steps < 7000) {
      activityLevel = 'Средняя активность';
      levelColor = Colors.blue;
    } else if (steps < 12000) {
      activityLevel = 'Высокая активность';
      levelColor = Colors.green;
    } else {
      activityLevel = 'Очень высокая активность';
      levelColor = Colors.purple;
    }
    
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDarkMode ? Colors.grey[800] : Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Уровень активности: $activityLevel',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: levelColor,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildActivityStat('Шаги', steps.toString(), Icons.directions_walk, Colors.blue),
              _buildActivityStat('Дистанция', '${distance.toStringAsFixed(1)} км', Icons.map, Colors.green),
              _buildActivityStat('Калории', '$calories ккал', Icons.local_fire_department, Colors.orange),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Продолжайте в том же духе! Регулярная физическая активность улучшает здоровье сердца, настроение и общий тонус тела.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.grey[600],
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  // Helper widget for activity stats
  Widget _buildActivityStat(String label, String value, IconData icon, Color color) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: Colors.grey[600],
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}