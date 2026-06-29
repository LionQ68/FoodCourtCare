import 'package:flutter/material.dart';
import '../../features/home/presentation/widgets/greeting_section.dart';
import '../../features/home/presentation/widgets/search_section.dart';
import '../../features/home/presentation/widgets/category_section.dart';
import '../../features/home/presentation/widgets/rush_menu_section.dart';
import '../../features/home/presentation/widgets/recommendation_section.dart';
import '../../features/home/presentation/widgets/vendor_section.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SingleChildScrollView(
        physics: BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: 8),
            GreetingSection(),
            SizedBox(height: 4),
            SearchSection(),
            SizedBox(height: 16),
            CategorySection(),
            SizedBox(height: 20),
            RushMenuSection(),
            SizedBox(height: 20),
            RecommendationSection(),
            SizedBox(height: 20),
            VendorSection(),
            SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
