import 'package:flutter/material.dart';
import '../widgets/shared/app_bar.dart';
import '../widgets/shared/bottom_nav_bar.dart';
import '../widgets/dashboard/connection_card.dart';
import '../widgets/dashboard/quick_actions.dart';
import '../widgets/dashboard/health_stats.dart';
import '../widgets/dashboard/device_info.dart';
import 'stats_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _scaleAnimation = Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            CustomAppBar(selectedIndex: _selectedIndex),
            Expanded(
              child: IndexedStack(
                index: _selectedIndex,
                children: [
                  _buildDashboard(),
                  const StatsScreen(),
                  const SettingsScreen(),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: CustomBottomNavBar(
        selectedIndex: _selectedIndex,
        onItemSelected: _onItemSelected,
      ),
    );
  }

  Widget _buildDashboard() {
    return AnimatedBuilder(
      animation: _scaleAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: const SingleChildScrollView(
            padding: EdgeInsets.all(20),
            child: Column(
              children: [
                ConnectionCard(),
                SizedBox(height: 20),
                QuickActions(),
                SizedBox(height: 20),
                HealthStats(),
                SizedBox(height: 20),
                DeviceInfo(),
              ],
            ),
          ),
        );
      },
    );
  }

  void _onItemSelected(int index) {
    setState(() {
      _selectedIndex = index;
      _animationController.reset();
      _animationController.forward();
    });
  }
}