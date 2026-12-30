import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/ads/banner_ad_widget.dart';
import '../../core/constants/app_colors.dart';
import 'bmi_view.dart';
import 'age_view.dart';
import 'unit_view.dart';

class UtilitiesScreen extends StatelessWidget {
  final bool isActive;

  const UtilitiesScreen({super.key, this.isActive = true});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'Daily Utilities',
            style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 19),
          ),
          bottom: TabBar(
            indicatorColor: AppColors.primaryLight,
            indicatorWeight: 2,
            dividerColor: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            labelColor: isDark ? AppColors.primaryLight : AppColors.primary,
            unselectedLabelColor: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
            labelStyle: GoogleFonts.outfit(fontSize: 13.5, fontWeight: FontWeight.w600),
            unselectedLabelStyle: GoogleFonts.outfit(fontSize: 13.5, fontWeight: FontWeight.w400),
            tabs: const [
              Tab(text: 'BMI Health'),
              Tab(text: 'Age & Birthday'),
              Tab(text: 'Unit Converter'),
            ],
          ),
        ),
        body: Column(
          children: [
            const Expanded(
              child: TabBarView(
                children: [
                  BmiView(),
                  AgeView(),
                  UnitView(),
                ],
              ),
            ),
            BannerAdWidget(isActive: isActive),
          ],
        ),
      ),
    );
  }
}
