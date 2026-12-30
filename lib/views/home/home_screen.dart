import 'package:flutter/material.dart';
import '../../core/ads/ad_helper.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/app_update_service.dart';
import '../../core/utils/haptic_service.dart';
import '../calculator/calculator_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../financial/financial_screen.dart';
import '../utilities/utilities_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AdHelper.showAppOpenAdIfAvailable();
      // Delay update check slightly so it never collides with startup UI or App Open ad
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          AppUpdateService.checkForUpdate(context);
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          const CalculatorScreen(),
          const DashboardScreen(),
          FinancialScreen(isActive: _currentIndex == 2),
          UtilitiesScreen(isActive: _currentIndex == 3),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          HapticService.selectionClick();
          setState(() {
            _currentIndex = index;
          });
        },
        backgroundColor: AppColors.darkBackground,
        indicatorColor: AppColors.primary,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.calculate_outlined, color: Color(0xFF94A3B8)),
            selectedIcon: Icon(Icons.calculate_rounded, color: Colors.white),
            label: 'Calculator',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined, color: Color(0xFF94A3B8)),
            selectedIcon: Icon(Icons.grid_view_rounded, color: Colors.white),
            label: 'All Tools (18+)',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_outlined, color: Color(0xFF94A3B8)),
            selectedIcon: Icon(Icons.account_balance_rounded, color: Colors.white),
            label: 'Finance',
          ),
          NavigationDestination(
            icon: Icon(Icons.widgets_outlined, color: Color(0xFF94A3B8)),
            selectedIcon: Icon(Icons.widgets_rounded, color: Colors.white),
            label: 'Utilities',
          ),
        ],
      ),
    );
  }
}
