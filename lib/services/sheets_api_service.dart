import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/models.dart';

class SheetsApiException implements Exception {
  SheetsApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

class BootstrapResult {
  const BootstrapResult({
    required this.categories,
    required this.transactions,
    required this.budgets,
  });

  final List<CategoryItem> categories;
  final List<TransactionItem> transactions;
  final List<BudgetItem> budgets;
}

class SheetsApiService {
  SheetsApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const Duration _timeout = Duration(seconds: 25);

  /// ตรวจสอบความถูกต้องของ URL Google Apps Script
  static String normalizeUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) {
      throw SheetsApiException('กรุณากรอก URL ของ Google Apps Script');
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || (uri.scheme != 'https' && uri.scheme != 'http')) {
      throw SheetsApiException('รูปแบบ URL ไม่ถูกต้อง (ต้องขึ้นต้นด้วย https://)');
    }
    return trimmed;
  }

  /// ทดสอบการเชื่อมต่อกับ Google Sheets
  Future<String> ping(String rawUrl) async {
    final baseUrl = normalizeUrl(rawUrl);
    final uri = Uri.parse(baseUrl).replace(queryParameters: {
      ...Uri.parse(baseUrl).queryParameters,
      'action': 'ping',
    });
    final json = await _getJson(uri);
    final sheetName = json['sheetName']?.toString();
    if (sheetName != null && sheetName.isNotEmpty) {
      return 'เชื่อมต่อ "$sheetName" สำเร็จ';
    }
    return json['message']?.toString() ?? 'เชื่อมต่อ Google Sheets สำเร็จ';
  }

  /// โหลดข้อมูลทั้งหมด (หมวดหมู่ + รายการ + งบประมาณ)
  /// หากไม่ส่ง month จะดึงข้อมูลทุกเดือนเพื่อให้สรุปกราฟรายเดือนได้ครบ
  Future<BootstrapResult> fetchAll(String rawUrl, {String? month}) async {
    final baseUrl = normalizeUrl(rawUrl);
    final json = await _postAction(baseUrl, 'bootstrap', {
      if (month != null && month.isNotEmpty) 'month': month,
    });
    final data = (json['data'] is Map<String, dynamic>)
        ? json['data'] as Map<String, dynamic>
        : <String, dynamic>{};

    final rawCategories = (data['categories'] as List?) ?? const [];
    final rawTransactions = (data['transactions'] as List?) ?? const [];
    final rawBudgets = (data['budgets'] as List?) ?? const [];

    return BootstrapResult(
      categories: rawCategories
          .whereType<Map<String, dynamic>>()
          .map(CategoryItem.fromJson)
          .toList(),
      transactions: rawTransactions
          .whereType<Map<String, dynamic>>()
          .map(TransactionItem.fromJson)
          .toList(),
      budgets: rawBudgets
          .whereType<Map<String, dynamic>>()
          .map(BudgetItem.fromJson)
          .toList(),
    );
  }

  Future<TransactionItem> addTransaction(
    String rawUrl, {
    required String date,
    required TransactionType type,
    required double amount,
    required String categoryId,
    required String note,
  }) async {
    final json = await _postAction(normalizeUrl(rawUrl), 'add_transaction', {
      'date': date,
      'type': type.value,
      'amount': amount,
      'category_id': categoryId,
      'note': note,
    });
    return TransactionItem.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<TransactionItem> updateTransaction(
    String rawUrl,
    TransactionItem item,
  ) async {
    final json = await _postAction(
      normalizeUrl(rawUrl),
      'update_transaction',
      item.toJson(),
    );
    return TransactionItem.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<void> deleteTransaction(String rawUrl, String id) async {
    await _postAction(normalizeUrl(rawUrl), 'delete_transaction', {'id': id});
  }

  Future<CategoryItem> addCategory(
    String rawUrl, {
    required String name,
    required TransactionType type,
    required String icon,
    required String color,
  }) async {
    final json = await _postAction(normalizeUrl(rawUrl), 'add_category', {
      'name': name,
      'type': type.value,
      'icon': icon,
      'color': color,
    });
    return CategoryItem.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<CategoryItem> updateCategory(
    String rawUrl,
    CategoryItem category,
  ) async {
    final json = await _postAction(
      normalizeUrl(rawUrl),
      'update_category',
      category.toJson(),
    );
    return CategoryItem.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<void> deleteCategory(String rawUrl, String id) async {
    await _postAction(normalizeUrl(rawUrl), 'delete_category', {'id': id});
  }

  Future<BudgetItem> upsertBudget(
    String rawUrl, {
    required String categoryId,
    required double monthlyLimit,
    required String month,
  }) async {
    final json = await _postAction(normalizeUrl(rawUrl), 'upsert_budget', {
      'category_id': categoryId,
      'monthly_limit': monthlyLimit,
      'month': month,
    });
    return BudgetItem.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<void> deleteBudget(String rawUrl, String id) async {
    await _postAction(normalizeUrl(rawUrl), 'delete_budget', {'id': id});
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    try {
      final response = await _client.get(uri).timeout(_timeout);
      return _decodeResponse(response);
    } on TimeoutException {
      throw SheetsApiException('หมดเวลาเชื่อมต่อ กรุณาตรวจสอบอินเทอร์เน็ตแล้วลองใหม่');
    } catch (e) {
      if (e is SheetsApiException) rethrow;
      throw SheetsApiException('ไม่สามารถเชื่อมต่อเซิร์ฟเวอร์ได้: $e');
    }
  }

  /// ส่ง POST ไปยัง Google Apps Script และรองรับ HTTP 302/303 redirect ไปยัง googleusercontent.com
  Future<Map<String, dynamic>> _postAction(
    String baseUrl,
    String action,
    Map<String, dynamic> data,
  ) async {
    try {
      final uri = Uri.parse(baseUrl);
      final payload = jsonEncode({'action': action, 'data': data});

      http.Response response;
      if (kIsWeb) {
        // บนเบราว์เซอร์ (Chrome / Safari PWA) ต้องให้เบราว์เซอร์ตาม 302 redirect เอง
        // และใช้ Content-Type: text/plain เพื่อหลีกเลี่ยง CORS preflight (OPTIONS)
        response = await _client
            .post(
              uri,
              headers: const {'Content-Type': 'text/plain; charset=utf-8'},
              body: payload,
            )
            .timeout(_timeout);
      } else {
        final request = http.Request('POST', uri)
          ..followRedirects = false
          ..headers['Content-Type'] = 'text/plain; charset=utf-8'
          ..body = payload;

        final streamed = await _client.send(request).timeout(_timeout);
        response = await http.Response.fromStream(streamed);

        // Apps Script Web App ส่ง 302/303 กลับมาเพื่อให้ไปอ่านผลลัพธ์ JSON ด้วย GET
        var redirectCount = 0;
        while ((response.statusCode == 301 ||
                response.statusCode == 302 ||
                response.statusCode == 303 ||
                response.statusCode == 307 ||
                response.statusCode == 308) &&
            redirectCount < 5) {
          final location = response.headers['location'];
          if (location == null || location.isEmpty) break;
          final nextUri = uri.resolve(location);
          response = await _client.get(nextUri).timeout(_timeout);
          redirectCount++;
        }
      }

      return _decodeResponse(response);
    } on TimeoutException {
      throw SheetsApiException('หมดเวลาเชื่อมต่อ กรุณาตรวจสอบอินเทอร์เน็ตแล้วลองใหม่');
    } catch (e) {
      if (e is SheetsApiException) rethrow;
      throw SheetsApiException('เชื่อมต่อ Google Sheets ไม่สำเร็จ: $e');
    }
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw SheetsApiException(
        'เซิร์ฟเวอร์ตอบกลับผิดพลาด (HTTP ${response.statusCode})',
      );
    }
    final text = utf8.decode(response.bodyBytes).trim();
    if (text.isEmpty) {
      throw SheetsApiException('ไม่ได้รับข้อมูลตอบกลับจาก Google Sheets');
    }
    if (text.startsWith('<')) {
      throw SheetsApiException(
        'ได้รับหน้าเว็บแทน JSON — กรุณาตรวจสอบว่า Deploy เป็น "ทุกคน (Anyone)" และใช้ URL ที่ลงท้ายด้วย /exec',
      );
    }
    final decoded = jsonDecode(text);
    if (decoded is! Map<String, dynamic>) {
      throw SheetsApiException('รูปแบบข้อมูลจาก Google Sheets ไม่ถูกต้อง');
    }
    if (decoded['ok'] == false) {
      throw SheetsApiException(
        decoded['error']?.toString() ?? 'เกิดข้อผิดพลาดจาก Google Sheets',
      );
    }
    return decoded;
  }
}
