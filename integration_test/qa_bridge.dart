import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

const String _bridgeBase = 'http://127.0.0.1:18923';

class QaBridge {
  const QaBridge._();

  static Future<Map<String, dynamic>> capture(String name) async {
    final uri = Uri.parse('$_bridgeBase/capture?name=${Uri.encodeQueryComponent(name)}');
    final resp = await http.get(uri).timeout(const Duration(seconds: 20));
    final body = jsonDecode(resp.body) as Map<String, dynamic>;
    if (body['ok'] != true) {
      throw StateError('Capture failed for $name: ${resp.body}');
    }
    return body;
  }

  static Future<void> configure({
    String? size,
    String? density,
    String? night,
    String? font,
  }) async {
    final query = <String, String>{
      'size': ?size,
      'density': ?density,
      'night': ?night,
      'font': ?font,
    };
    final uri = Uri.parse('$_bridgeBase/config').replace(queryParameters: query);
    final resp = await http.get(uri).timeout(const Duration(seconds: 15));
    final body = jsonDecode(resp.body) as Map<String, dynamic>;
    if (body['ok'] != true) {
      throw StateError('Config failed: ${resp.body}');
    }
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }

  static Future<void> resetConfig() async {
    final uri = Uri.parse('$_bridgeBase/reset');
    await http.get(uri).timeout(const Duration(seconds: 15));
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }

  static Future<void> clearLogcat() async {
    await http.get(Uri.parse('$_bridgeBase/logcat?clear=true')).timeout(const Duration(seconds: 10));
  }

  static Future<Map<String, dynamic>> readLogcat() async {
    final resp = await http.get(Uri.parse('$_bridgeBase/logcat')).timeout(const Duration(seconds: 15));
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  static Future<void> settle(WidgetTester tester, {int ms = 350}) async {
    await tester.pump();
    await Future<void>.delayed(Duration(milliseconds: ms));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
  }
}
