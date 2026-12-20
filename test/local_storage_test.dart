import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bheeshma/data/local_storage.dart';
import 'package:bheeshma/state/tutor_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  final secureStore = <String, String>{};
  final calls = <MethodCall>[];

  setUp(() {
    secureStore.clear();
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      final args = (call.arguments as Map<dynamic, dynamic>?) ??
          const <dynamic, dynamic>{};
      switch (call.method) {
        case 'read':
          return secureStore[args['key']];
        case 'write':
          secureStore[args['key'] as String] = args['value'] as String;
          return null;
        case 'delete':
          secureStore.remove(args['key']);
          return null;
        case 'deleteAll':
          secureStore.clear();
          return null;
        case 'containsKey':
          return secureStore.containsKey(args['key']);
        case 'readAll':
          return Map<String, String>.from(secureStore);
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('setApiKey stores the key only in secure storage', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = LocalStorage();

    await storage.setApiKey('AIza-test-key');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('gemini_api_key'), isNull);
    expect(secureStore['gemini_api_key'], 'AIza-test-key');
    expect(await storage.getApiKey(), 'AIza-test-key');
  });

  test('getApiKey migrates a legacy SharedPreferences key', () async {
    SharedPreferences.setMockInitialValues({
      'gemini_api_key': 'legacy-key',
    });
    final storage = LocalStorage();

    expect(await storage.getApiKey(), 'legacy-key');

    expect(secureStore['gemini_api_key'], 'legacy-key');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('gemini_api_key'), isNull);

    // Second read comes from secure storage.
    expect(await storage.getApiKey(), 'legacy-key');
  });

  test('getApiKey prefers secure storage and removes legacy copy', () async {
    secureStore['gemini_api_key'] = 'secure-key';
    SharedPreferences.setMockInitialValues({
      'gemini_api_key': 'stale-legacy-key',
    });
    final storage = LocalStorage();

    expect(await storage.getApiKey(), 'secure-key');
    expect(secureStore['gemini_api_key'], 'secure-key');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('gemini_api_key'), isNull);
  });

  test('getApiKey returns empty string when no key is stored', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await LocalStorage().getApiKey(), '');
  });

  test('setApiKey with empty value deletes from secure storage', () async {
    secureStore['gemini_api_key'] = 'old-key';
    SharedPreferences.setMockInitialValues({
      'gemini_api_key': 'legacy-key',
    });
    final storage = LocalStorage();

    await storage.setApiKey('');

    expect(secureStore, isEmpty);
    expect(
      calls.any((call) => call.method == 'delete'),
      isTrue,
      reason: 'clearing must delete from secure storage, not write empty',
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('gemini_api_key'), isNull);
    expect(await storage.getApiKey(), '');
  });

  test('deleteApiKey removes the key from secure storage', () async {
    secureStore['gemini_api_key'] = 'old-key';
    SharedPreferences.setMockInitialValues({});
    final storage = LocalStorage();

    await storage.deleteApiKey();

    expect(secureStore, isEmpty);
    expect(await storage.getApiKey(), '');
  });

  test('TutorController migrates on init and clears from secure storage',
      () async {
    SharedPreferences.setMockInitialValues({
      'gemini_api_key': 'legacy-controller-key',
    });
    final controller = TutorController(storage: LocalStorage());

    await controller.init();

    expect(controller.apiKey, 'legacy-controller-key');
    expect(secureStore['gemini_api_key'], 'legacy-controller-key');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('gemini_api_key'), isNull);

    await controller.clearApiKey();

    expect(controller.hasApiKey, isFalse);
    expect(secureStore, isEmpty);
    expect(
      calls.any((call) => call.method == 'delete'),
      isTrue,
    );
  });
}
