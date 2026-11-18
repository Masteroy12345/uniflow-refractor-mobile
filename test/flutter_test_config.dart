import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter_test/flutter_test.dart';

class _UnitTestFirebaseCoreHostApi implements TestFirebaseCoreHostApi {
  final CoreFirebaseOptions _options = CoreFirebaseOptions(
    apiKey: 'unit-test-api-key',
    appId: '1:0:android:unit-test',
    messagingSenderId: '0',
    projectId: 'uniflow-unit-test',
  );

  @override
  Future<CoreInitializeResponse> initializeApp(String appName, CoreFirebaseOptions options) async {
    return CoreInitializeResponse(name: appName, options: options, pluginConstants: <String, Object?>{});
  }

  @override
  Future<List<CoreInitializeResponse>> initializeCore() async {
    return [
      CoreInitializeResponse(
        name: defaultFirebaseAppName,
        options: _options,
        pluginConstants: <String, Object?>{},
      ),
    ];
  }

  @override
  Future<CoreFirebaseOptions> optionsFromResource() async => _options;
}

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestFirebaseCoreHostApi.setUp(_UnitTestFirebaseCoreHostApi());
  await Firebase.initializeApp();
  await testMain();
}
