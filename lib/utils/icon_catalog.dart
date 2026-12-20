import 'package:material_ui/material_ui.dart';

class IconCatalog {
  static const Map<String, IconData> icons = {
    'restaurant': Icons.restaurant_rounded,
    'local_cafe': Icons.local_cafe_rounded,
    'directions_car': Icons.directions_car_rounded,
    'directions_bus': Icons.directions_bus_rounded,
    'home': Icons.home_rounded,
    'bolt': Icons.bolt_rounded,
    'wifi': Icons.wifi_rounded,
    'shopping_bag': Icons.shopping_bag_rounded,
    'shopping_cart': Icons.shopping_cart_rounded,
    'medical_services': Icons.medical_services_rounded,
    'fitness_center': Icons.fitness_center_rounded,
    'movie': Icons.movie_rounded,
    'sports_esports': Icons.sports_esports_rounded,
    'flight': Icons.flight_rounded,
    'school': Icons.school_rounded,
    'pets': Icons.pets_rounded,
    'phone_android': Icons.phone_android_rounded,
    'savings': Icons.savings_rounded,
    'payments': Icons.payments_rounded,
    'card_giftcard': Icons.card_giftcard_rounded,
    'work': Icons.work_rounded,
    'trending_up': Icons.trending_up_rounded,
    'storefront': Icons.storefront_rounded,
    'account_balance_wallet': Icons.account_balance_wallet_rounded,
    'receipt_long': Icons.receipt_long_rounded,
    'category': Icons.category_rounded,
  };

  static const List<String> colorPalette = [
    '#0D9488', // Teal
    '#10B981', // Emerald
    '#06B6D4', // Cyan
    '#3B82F6', // Blue
    '#6366F1', // Indigo
    '#8B5CF6', // Violet
    '#EC4899', // Pink
    '#E11D48', // Rose
    '#EF4444', // Red
    '#F97316', // Orange
    '#EAB308', // Amber
    '#64748B', // Slate
  ];

  static IconData get(String key) {
    return icons[key] ?? Icons.category_rounded;
  }
}
