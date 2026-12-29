import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver.dart';

const String _adbPath = r'C:\Users\BYC-Laptop\AppData\Local\Android\sdk\platform-tools\adb.exe';
const String _deviceSerial = 'emulator-5554';
const int _bridgePort = 18923;

const List<String> _screenshotOutputDirs = <String>[
  r'd:\project\plan_b_trip\qa_reports\screenshots',
  r'C:\Users\BYC-Laptop\.gemini\antigravity\brain\efd82dac-329c-4a82-a8ad-7c25ee913e7f\emulator_screenshots_v5',
  r'C:\Users\BYC-Laptop\.gemini\antigravity\brain\5b7e1afb-9174-474a-a583-0553a55551cc',
];

Future<ProcessResult> _runAdb(List<String> args) async {
  return Process.run(_adbPath, <String>['-s', _deviceSerial, ...args]);
}

Future<void> _ensureDirs() async {
  for (final dirPath in _screenshotOutputDirs) {
    final dir = Directory(dirPath);
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
  }
}

Future<Map<String, Object?>> _captureScreen(String name) async {
  final safeName = name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  final remotePath = '/sdcard/planb_cap.png';
  final primaryPath = '${_screenshotOutputDirs.first}\\$safeName.png';

  final capResult = await _runAdb(<String>['shell', 'screencap', '-p', remotePath]);
  if (capResult.exitCode != 0) {
    return <String, Object?>{
      'ok': false,
      'error': 'screencap failed: ${capResult.stderr}',
    };
  }

  final pullResult = await _runAdb(<String>['pull', remotePath, primaryPath]);
  if (pullResult.exitCode != 0) {
    return <String, Object?>{
      'ok': false,
      'error': 'adb pull failed: ${pullResult.stderr}',
    };
  }

  final sourceFile = File(primaryPath);
  if (!sourceFile.existsSync()) {
    return <String, Object?>{
      'ok': false,
      'error': 'pulled file missing: $primaryPath',
    };
  }

  final bytes = sourceFile.readAsBytesSync();
  for (final dirPath in _screenshotOutputDirs.skip(1)) {
    final dest = File('$dirPath\\$safeName.png');
    dest.writeAsBytesSync(bytes, flush: true);
  }

  await _runAdb(<String>['shell', 'rm', '-f', remotePath]);

  return <String, Object?>{
    'ok': true,
    'name': safeName,
    'bytes': bytes.length,
    'paths': _screenshotOutputDirs.map((d) => '$d\\$safeName.png').toList(),
  };
}

Future<Map<String, Object?>> _applyConfig(Map<String, String> params) async {
  final results = <String, String>{};

  final size = params['size'];
  if (size != null && size.isNotEmpty) {
    final args = size == 'reset'
        ? <String>['shell', 'wm', 'size', 'reset']
        : <String>['shell', 'wm', 'size', size];
    final r = await _runAdb(args);
    results['size'] = '${r.exitCode}:${r.stdout.toString().trim()}${r.stderr.toString().trim()}';
  }

  final density = params['density'];
  if (density != null && density.isNotEmpty) {
    final args = density == 'reset'
        ? <String>['shell', 'wm', 'density', 'reset']
        : <String>['shell', 'wm', 'density', density];
    final r = await _runAdb(args);
    results['density'] = '${r.exitCode}:${r.stdout.toString().trim()}${r.stderr.toString().trim()}';
  }

  final night = params['night'];
  if (night != null && (night == 'yes' || night == 'no' || night == 'auto')) {
    final r = await _runAdb(<String>['shell', 'cmd', 'uimode', 'night', night]);
    results['night'] = '${r.exitCode}:${r.stdout.toString().trim()}${r.stderr.toString().trim()}';
  }

  final font = params['font'];
  if (font != null && font.isNotEmpty) {
    final r = await _runAdb(<String>['shell', 'settings', 'put', 'system', 'font_scale', font]);
    results['font'] = '${r.exitCode}:${r.stdout.toString().trim()}${r.stderr.toString().trim()}';
  }

  return <String, Object?>{
    'ok': true,
    'results': results,
  };
}

Future<void> _resetDeviceOverrides() async {
  await _runAdb(<String>['shell', 'wm', 'size', 'reset']);
  await _runAdb(<String>['shell', 'wm', 'density', 'reset']);
  await _runAdb(<String>['shell', 'cmd', 'uimode', 'night', 'no']);
  await _runAdb(<String>['shell', 'settings', 'put', 'system', 'font_scale', '1.0']);
}

Future<void> main() async {
  await _ensureDirs();
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, _bridgePort);
  await _runAdb(<String>['reverse', 'tcp:$_bridgePort', 'tcp:$_bridgePort']);

  final subscription = server.listen((HttpRequest request) async {
    try {
      final path = request.uri.path;
      Map<String, Object?> payload;
      if (path == '/capture') {
        final name = request.uri.queryParameters['name'] ?? 'shot';
        payload = await _captureScreen(name);
      } else if (path == '/config') {
        payload = await _applyConfig(request.uri.queryParameters);
      } else if (path == '/logcat') {
        final clear = request.uri.queryParameters['clear'] == 'true';
        if (clear) {
          await _runAdb(<String>['logcat', '-c']);
          payload = <String, Object?>{'ok': true, 'cleared': true};
        } else {
          final r = await _runAdb(<String>['logcat', '-d']);
          final text = r.stdout.toString();
          final lines = const LineSplitter()
              .convert(text)
              .where((line) =>
                  line.contains('FlutterError') ||
                  line.contains('RenderFlex overflowed') ||
                  line.contains('Unable to load asset') ||
                  line.contains('SecurityException') ||
                  line.contains('FATAL EXCEPTION') ||
                  line.contains('ANR in kr.planb.plan_b_trip'))
              .toList();
          payload = <String, Object?>{
            'ok': true,
            'matchCount': lines.length,
            'matches': lines.take(100).toList(),
          };
        }
      } else if (path == '/grant') {
        final r1 = await _runAdb(<String>[
          'shell', 'pm', 'grant', 'kr.planb.plan_b_trip',
          'android.permission.ACCESS_FINE_LOCATION',
        ]);
        final r2 = await _runAdb(<String>[
          'shell', 'pm', 'grant', 'kr.planb.plan_b_trip',
          'android.permission.ACCESS_COARSE_LOCATION',
        ]);
        payload = <String, Object?>{
          'ok': r1.exitCode == 0 && r2.exitCode == 0,
          'out': '${r1.stdout}${r2.stdout}${r1.stderr}${r2.stderr}'.trim(),
        };
      } else if (path == '/key') {
        final code = request.uri.queryParameters['code'] ?? '4';
        final r = await _runAdb(<String>['shell', 'input', 'keyevent', code]);
        payload = <String, Object?>{'ok': r.exitCode == 0};
      } else if (path == '/geo') {
        final lng = request.uri.queryParameters['lng'] ?? '126.4929';
        final lat = request.uri.queryParameters['lat'] ?? '33.5070';
        final r = await _runAdb(<String>['emu', 'geo', 'fix', lng, lat]);
        payload = <String, Object?>{
          'ok': r.exitCode == 0,
          'out': r.stdout.toString().trim(),
        };
      } else if (path == '/reset') {
        await _resetDeviceOverrides();
        payload = <String, Object?>{'ok': true, 'reset': true};
      } else {
        request.response.statusCode = HttpStatus.notFound;
        payload = <String, Object?>{'ok': false, 'error': 'unknown route: $path'};
      }

      request.response.headers.contentType = ContentType.json;
      request.response.write(jsonEncode(payload));
      await request.response.close();
    } catch (e) {
      request.response.statusCode = HttpStatus.internalServerError;
      request.response.write(jsonEncode(<String, Object?>{'ok': false, 'error': '$e'}));
      await request.response.close();
    }
  });

  try {
    await integrationDriver();
  } finally {
    await _resetDeviceOverrides();
    await subscription.cancel();
    await server.close(force: true);
    await _runAdb(<String>['reverse', '--remove', 'tcp:$_bridgePort']);
  }
}
