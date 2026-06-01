import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../restaurant/domain/restaurant_model.dart';
import '../../../../core/utils/glass_effect.dart';

class RestaurantCard extends StatelessWidget {
  final RestaurantModel restaurant;
  final VoidCallback onTap;
  final double? distanceKm;

  const RestaurantCard({super.key, required this.restaurant, required this.onTap, this.distanceKm});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: GlassEffect(
        borderRadius: BorderRadius.circular(24),
        opacity: isDark ? 0.05 : 0.4,
        blur: 15,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: RadialGradient(
              center: Alignment.topCenter,
              radius: 0.8,
              colors: [
                AppColors.greenGlow.withValues(alpha: 0.15),
                Colors.transparent,
              ],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Floating Image at top
                Expanded(
                  flex: 3,
                  child: Hero(
                    tag: 'restaurant_image_${restaurant.id}',
                    child: Image.network(
                      restaurant.imageUrl,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.fastfood,
                        size: 50,
                        color: AppColors.textSecondaryDark,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                // Title and Description
                Text(
                  restaurant.name,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  restaurant.description,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                if (distanceKm != null)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.location_on, size: 14, color: AppColors.primary),
                      const SizedBox(width: 4),
                      Text(
                        'يبعد ${distanceKm!.toStringAsFixed(1)} كم',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.white70 : Colors.black87,
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 8),
                // Rating and Price row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: List.generate(5, (index) {
                        return Icon(
                          index < restaurant.rating.floor() ? Icons.star : Icons.star_border,
                          size: 14,
                          color: AppColors.accentRating,
                        );
                      }),
                    ),
                    Text(
                      '199 د.ج', // Or use avg price or delivery fee
                      style: TextStyle(
                        color: AppColors.accentPrice,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}
