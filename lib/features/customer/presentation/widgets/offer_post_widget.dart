import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/glass_effect.dart';
import '../../../restaurant/domain/menu_item_model.dart';
import '../../../restaurant/domain/restaurant_model.dart';

class OfferPostWidget extends StatelessWidget {
  final MenuItemModel offer;
  final RestaurantModel? restaurant;
  final VoidCallback onOrderTap;

  const OfferPostWidget({
    super.key,
    required this.offer,
    this.restaurant,
    required this.onOrderTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 24.0),
      child: GlassEffect(
        borderRadius: BorderRadius.circular(28),
        opacity: isDark ? 0.05 : 0.6,
        blur: 20,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Restaurant Header (if available)
            if (restaurant != null)
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: AppColors.primaryLight.withValues(alpha: 0.2),
                      backgroundImage: restaurant!.imageUrl.isNotEmpty ? NetworkImage(restaurant!.imageUrl) : null,
                      child: restaurant!.imageUrl.isEmpty 
                        ? const Icon(Icons.storefront, color: AppColors.primary, size: 20) 
                        : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            restaurant!.name,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          Text(
                            'Sponsored • ${offer.category}',
                            style: TextStyle(color: isDark ? Colors.white54 : Colors.black54, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.more_horiz, color: isDark ? Colors.white54 : Colors.black54),
                  ],
                ),
              ),

            // Huge Offer Image
            if (offer.imageUrl.isNotEmpty)
              Image.network(
                offer.imageUrl,
                height: 250,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (ctx, err, tr) => Container(
                  height: 200,
                  color: isDark ? Colors.black26 : Colors.black12,
                  child: const Center(child: Icon(Icons.fastfood, size: 100, color: Colors.white24)),
                ),
              )
            else
              Container(
                height: 200,
                color: isDark ? Colors.black26 : Colors.black12,
                child: const Center(child: Icon(Icons.fastfood, size: 100, color: Colors.white24)),
              ),
              
            // Offer Caption & Price
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          offer.name,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black,
                          ),
                        ),
                      ),
                      Text(
                        '${offer.price} د.ج',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'جرب أحدث عروضنا خصيصاً لك، طعم لا يقاوم ومكونات طازجة 100%. اطلب الآن التوصيل سريع جداً! 🔥',
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 20),
                  
                  // Order Button
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 50,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [AppColors.primary, AppColors.primaryLight]),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4)),
                            ],
                          ),
                          child: ElevatedButton(
                            onPressed: onOrderTap,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.shopping_bag_outlined, color: Colors.white),
                                SizedBox(width: 8),
                                Text('أطلب العرض الآن', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Container(
                        height: 50,
                        width: 50,
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.favorite_border),
                          color: Colors.redAccent,
                          onPressed: () {},
                        ),
                      ),
                    ],
                  )
                ],
              ),
            ),
          ],
        ),
      ),
    ).animate().fade(duration: 500.ms).slideY(begin: 0.2, end: 0);
  }
}
