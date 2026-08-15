import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/off/off_write_client.dart';

void main() {
  group('RemoteOffWriteClient.useTestEnvironment', () {
    test('defaults to kDebugMode when not overridden', () {
      const client = RemoteOffWriteClient();

      expect(client.useTestEnvironment, kDebugMode);
    });

    test('constructor override wins over kDebugMode', () {
      const forcedTest = RemoteOffWriteClient(useTestEnvironment: true);
      const forcedProd = RemoteOffWriteClient(useTestEnvironment: false);

      expect(forcedTest.useTestEnvironment, isTrue);
      expect(forcedProd.useTestEnvironment, isFalse);
    });
  });
}
