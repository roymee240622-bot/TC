import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

class Formatters {
  static final NumberFormat _currencyFull = NumberFormat('#,##0.00', 'en_US');
  static final NumberFormat _currencyWhole = NumberFormat('#,##0', 'en_US');

  static const List<String> thaiMonths = [
    'มกราคม',
    'กุมภาพันธ์',
    'มีนาคม',
    'เมษายน',
    'พฤษภาคม',
    'มิถุนายน',
    'กรกฎาคม',
    'สิงหาคม',
    'กันยายน',
    'ตุลาคม',
    'พฤศจิกายน',
    'ธันวาคม',
  ];

  static const List<String> thaiMonthsShort = [
    'ม.ค.',
    'ก.พ.',
    'มี.ค.',
    'เม.ย.',
    'พ.ค.',
    'มิ.ย.',
    'ก.ค.',
    'ส.ค.',
    'ก.ย.',
    'ต.ค.',
    'พ.ย.',
    'ธ.ค.',
  ];

  /// แปลงจำนวนเงินเป็นรูปแบบ ฿1,250 หรือ ฿1,250.50
  static String currency(double amount, {bool showSign = false, bool isIncome = false}) {
    final absVal = amount.abs();
    final hasDecimals = (absVal - absVal.truncateToDouble()).abs() > 0.001;
    final formatted = hasDecimals
        ? _currencyFull.format(absVal)
        : _currencyWhole.format(absVal);
    if (showSign) {
      return '${isIncome ? '+' : '-'}฿$formatted';
    }
    return amount < 0 ? '-฿$formatted' : '฿$formatted';
  }

  /// ย่อจำนวนเงินสำหรับแกนกราฟ เช่น 1.5k, 12k
  static String compactNumber(double value) {
    final absVal = value.abs();
    if (absVal >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    }
    if (absVal >= 1000) {
      final k = value / 1000;
      return k == k.truncateToDouble()
          ? '${k.toInt()}k'
          : '${k.toStringAsFixed(1)}k';
    }
    return value.toInt().toString();
  }

  /// แปลง DateTime เป็น key เดือน yyyy-MM
  static String monthKey(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}';
  }

  /// แปลง DateTime เป็น key วัน yyyy-MM-dd
  static String dateKey(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  /// แปลง yyyy-MM-dd เป็น DateTime
  static DateTime parseDate(String isoDate) {
    final parts = isoDate.split('-');
    if (parts.length >= 3) {
      final y = int.tryParse(parts[0]) ?? DateTime.now().year;
      final m = int.tryParse(parts[1]) ?? 1;
      final d = int.tryParse(parts[2].substring(0, 2)) ?? 1;
      return DateTime(y, m, d);
    }
    return DateTime.tryParse(isoDate) ?? DateTime.now();
  }

  /// ชื่อเดือนภาษาไทยแบบ พ.ศ. เช่น "ธันวาคม 2569"
  static String thaiMonthYear(DateTime date) {
    final buddhistYear = date.year + 543;
    return '${thaiMonths[date.month - 1]} $buddhistYear';
  }

  /// วันที่แบบไทย เช่น "20 ธ.ค. 2569" หรือ "วันนี้" / "เมื่อวาน"
  static String thaiDateLabel(String isoDate, {bool relative = true}) {
    final date = parseDate(isoDate);
    if (relative) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final target = DateTime(date.year, date.month, date.day);
      final diff = today.difference(target).inDays;
      if (diff == 0) return 'วันนี้ • ${date.day} ${thaiMonthsShort[date.month - 1]}';
      if (diff == 1) return 'เมื่อวาน • ${date.day} ${thaiMonthsShort[date.month - 1]}';
    }
    return '${date.day} ${thaiMonthsShort[date.month - 1]} ${date.year + 543}';
  }

  /// แปลง hex string เป็น Color เช่น "#0D9488"
  static Color colorFromHex(String hex, {Color fallback = const Color(0xFF0D9488)}) {
    var clean = hex.trim().replaceFirst('#', '');
    if (clean.length == 6) clean = 'FF$clean';
    if (clean.length != 8) return fallback;
    final parsed = int.tryParse(clean, radix: 16);
    return parsed != null ? Color(parsed) : fallback;
  }

  /// แปลง Color เป็น hex string เช่น "#0D9488"
  static String colorToHex(Color color) {
    final rgb = color.toARGB32() & 0x00FFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }
}
