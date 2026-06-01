import 'package:flutter_riverpod/flutter_riverpod.dart';

final languageProvider = StateProvider<String>((ref) => 'ar');

const Map<String, Map<String, String>> translations = {
  'ar': {
    'welcome': 'مرحباً بك!',
    'previous_orders': 'طلباتي السابقة',
    'logout': 'تسجيل الخروج',
    'search_hint': 'ابحث عن مطعمك المفضل',
    'no_products': 'لا توجد منتجات حالياً',
    'settings': 'الإعدادات',
    'change_language': 'تغيير اللغة (English)',
    'burger': 'برجر',
    'pizza': 'بيتزا',
    'sweets': 'حلا',
    'cake': 'كيك',
    'healthy': 'صحي',
  },
  'en': {
    'welcome': 'Welcome!',
    'previous_orders': 'Previous Orders',
    'logout': 'Logout',
    'search_hint': 'Search for your favorite restaurant',
    'no_products': 'No products available',
    'settings': 'Settings',
    'change_language': 'Change Language (عربي)',
    'burger': 'Burger',
    'pizza': 'Pizza',
    'sweets': 'Sweets',
    'cake': 'Cake',
    'healthy': 'Healthy',
  }
};

String tr(String key, String lang) {
  return translations[lang]?[key] ?? key;
}
