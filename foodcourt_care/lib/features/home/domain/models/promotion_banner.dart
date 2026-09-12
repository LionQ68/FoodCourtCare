import 'package:flutter/material.dart';

class PromotionBanner {
  final String id;
  final String title;
  final String description;
  final String? imageUrl;
  final String? promoCode;
  final List<Color> gradientColors;

  const PromotionBanner({
    required this.id,
    required this.title,
    required this.description,
    this.imageUrl,
    this.promoCode,
    required this.gradientColors,
  });
}
