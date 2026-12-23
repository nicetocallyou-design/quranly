import 'dart:io';
import 'package:integration_test/integration_test_driver_extended.dart';

/// Saves the screenshots taken by the integration test into shots/.
Future<void> main() => integrationDriver(onScreenshot: (name, bytes, [args]) async {
      await (await File('shots/$name.png').create(recursive: true)).writeAsBytes(bytes);
      return true;
    });
