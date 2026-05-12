import 'package:flutter/material.dart';

/// 将 emoji 图标映射为 Material Icons
IconData getMaterialIcon(String emoji) {
  const map = {
    '🍜': Icons.restaurant,
    '🚗': Icons.directions_car,
    '🚕': Icons.local_taxi,
    '🛒': Icons.shopping_cart,
    '🏠': Icons.home,
    '🎮': Icons.games,
    '💊': Icons.medical_services,
    '📚': Icons.menu_book,
    '📱': Icons.phone_android,
    '👔': Icons.checkroom,
    '💄': Icons.face,
    '⚽': Icons.sports_soccer,
    '🍻': Icons.local_bar,
    '💰': Icons.account_balance_wallet,
    '🎁': Icons.card_giftcard,
    '📈': Icons.trending_up,
    '💼': Icons.work,
    '🧧': Icons.redeem,
    '💵': Icons.payments,
    '💳': Icons.credit_card,
    '💬': Icons.chat,
    '🏦': Icons.account_balance,
    '📦': Icons.inventory_2,
    '📊': Icons.bar_chart,
    '✈️': Icons.flight,
    '🎬': Icons.movie,
    '☕': Icons.coffee,
    '🎵': Icons.music_note,
    '🏥': Icons.local_hospital,
    '⛽': Icons.local_gas_station,
    '🎓': Icons.school,
    '↩️': Icons.undo,
  };
  return map[emoji] ?? Icons.category;
}

/// 获取分类/账户的显示图标
Widget getCategoryIconWidget(String emoji, {double size = 20, Color? color}) {
  final iconData = getMaterialIcon(emoji);
  return Icon(iconData, size: size, color: color);
}
