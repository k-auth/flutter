import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:k_auth/src/cli/setup.dart';

void main() {
  group('parseKAuthSetupOptions', () {
    test('잘못된 platform 값을 all로 바꾸지 않는다', () {
      final options = parseKAuthSetupOptions(const [
        '--platform',
        'andorid',
        '--providers',
        'kakao',
        '--kakao-app-key',
        '123456',
      ]);

      expect(options.platforms, {'andorid'});
      expect(options.providers, {'kakao'});
    });

    test('provider 목록을 정규화한다', () {
      final options = parseKAuthSetupOptions(const [
        '--providers=KAKAO, naver,google',
      ]);

      expect(options.providers, {'kakao', 'naver', 'google'});
    });
  });

  group('KAuthSetupRunner', () {
    late Directory project;

    setUp(() {
      project = Directory.systemTemp.createTempSync('k_auth_setup_test_');
      _writeProjectSkeleton(project);
    });

    tearDown(() {
      if (project.existsSync()) {
        project.deleteSync(recursive: true);
      }
    });

    test('dry-run은 파일을 수정하지 않고 적용 예정 변경만 반환한다', () {
      final manifest =
          _file(project, 'android/app/src/main/AndroidManifest.xml');
      final before = manifest.readAsStringSync();

      final result = KAuthSetupRunner(root: project).run(
        const KAuthSetupOptions(
          providers: {'kakao'},
          kakaoAppKey: '123456',
        ),
      );

      expect(result.hasPending, true);
      expect(result.changed, false);
      expect(
        result.changes.any(
          (c) =>
              c.category == '카카오 Android' &&
              c.status == KAuthSetupStatus.pending,
        ),
        true,
      );
      expect(manifest.readAsStringSync(), before);
    });

    test('apply에서 Provider가 비어 있으면 파일을 수정하지 않는다', () {
      final manifest =
          _file(project, 'android/app/src/main/AndroidManifest.xml');
      final before = manifest.readAsStringSync();

      final result = KAuthSetupRunner(root: project).run(
        const KAuthSetupOptions(
          mode: KAuthSetupMode.apply,
          providers: {},
        ),
      );

      expect(result.ok, false);
      expect(result.changed, false);
      expect(result.changes.single.category, '옵션');
      expect(manifest.readAsStringSync(), before);
    });

    test('지원하지 않는 platform은 파일을 수정하지 않고 실패로 반환한다', () {
      final manifest =
          _file(project, 'android/app/src/main/AndroidManifest.xml');
      final before = manifest.readAsStringSync();

      final result = KAuthSetupRunner(root: project).run(
        const KAuthSetupOptions(
          mode: KAuthSetupMode.apply,
          platforms: {'andorid'},
          providers: {'kakao'},
          kakaoAppKey: '123456',
        ),
      );

      expect(result.ok, false);
      expect(result.changed, false);
      expect(result.changes.single.message, contains('지원하지 않는 platform'));
      expect(manifest.readAsStringSync(), before);
    });

    test('지원하지 않는 Provider는 빈 성공 결과로 처리하지 않는다', () {
      final manifest =
          _file(project, 'android/app/src/main/AndroidManifest.xml');
      final before = manifest.readAsStringSync();

      final result = KAuthSetupRunner(root: project).run(
        const KAuthSetupOptions(
          mode: KAuthSetupMode.apply,
          providers: {'nope'},
        ),
      );

      expect(result.ok, false);
      expect(result.changed, false);
      expect(result.changes.single.message, contains('지원하지 않는 Provider'));
      expect(manifest.readAsStringSync(), before);
    });

    test('설정 항목이 없는 platform/provider 조합은 성공으로 처리하지 않는다', () {
      final result = KAuthSetupRunner(root: project).run(
        const KAuthSetupOptions(
          platforms: {'android'},
          providers: {'apple'},
        ),
      );

      expect(result.ok, false);
      expect(result.changes.single.message, contains('설정 항목이 없습니다'));
    });

    test('카카오 Android/iOS 설정을 적용하고 중복 적용하지 않는다', () {
      final runner = KAuthSetupRunner(root: project);

      final first = runner.run(
        const KAuthSetupOptions(
          mode: KAuthSetupMode.apply,
          providers: {'kakao'},
          kakaoAppKey: '123456',
        ),
      );
      final second = runner.run(
        const KAuthSetupOptions(
          mode: KAuthSetupMode.apply,
          providers: {'kakao'},
          kakaoAppKey: '123456',
        ),
      );

      final manifest =
          _file(project, 'android/app/src/main/AndroidManifest.xml')
              .readAsStringSync();
      final plist = _file(project, 'ios/Runner/Info.plist').readAsStringSync();

      expect(first.changed, true);
      expect(
        second.changes.every(
          (c) => c.status == KAuthSetupStatus.alreadyConfigured,
        ),
        true,
      );
      expect(_count(manifest, 'AuthCodeCustomTabsActivity'), 1);
      expect(manifest, contains('android:scheme="kakao123456"'));
      expect(_count(plist, '<string>kakao123456</string>'), 1);
      expect(_count(plist, '<string>kakaokompassauth</string>'), 1);
    });

    test('기존 카카오 Android activity의 scheme을 앱키로 교체한다', () {
      _file(project, 'android/app/src/main/AndroidManifest.xml')
          .writeAsStringSync('''
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <application android:label="demo">
        <activity
            android:name="com.kakao.sdk.flutter.AuthCodeCustomTabsActivity"
            android:exported="true">
            <intent-filter>
                <data android:host="oauth"
                      android:scheme="kakao{YOUR_NATIVE_APP_KEY}" />
            </intent-filter>
        </activity>
    </application>
</manifest>
''');

      final result = KAuthSetupRunner(root: project).run(
        const KAuthSetupOptions(
          mode: KAuthSetupMode.apply,
          platforms: {'android'},
          providers: {'kakao'},
          kakaoAppKey: '123456',
        ),
      );

      final manifest =
          _file(project, 'android/app/src/main/AndroidManifest.xml')
              .readAsStringSync();

      expect(result.changed, true);
      expect(_count(manifest, 'AuthCodeCustomTabsActivity'), 1);
      expect(manifest, contains('android:scheme="kakao123456"'));
      expect(manifest, isNot(contains('kakao{YOUR_NATIVE_APP_KEY}')));
    });

    test('네이버 Android/iOS 설정을 적용한다', () {
      final result = KAuthSetupRunner(root: project).run(
        const KAuthSetupOptions(
          mode: KAuthSetupMode.apply,
          providers: {'naver'},
          naverClientId: 'naver-id',
          naverClientSecret: 'naver-secret',
          naverAppName: 'Demo App',
          naverUrlScheme: 'demo-naver',
        ),
      );

      final strings =
          _file(project, 'android/app/src/main/res/values/strings.xml')
              .readAsStringSync();
      final manifest =
          _file(project, 'android/app/src/main/AndroidManifest.xml')
              .readAsStringSync();
      final plist = _file(project, 'ios/Runner/Info.plist').readAsStringSync();

      expect(result.changed, true);
      expect(result.hasManual, true);
      expect(strings, contains('<string name="client_id">naver-id</string>'));
      expect(
        strings,
        contains('<string name="client_secret">naver-secret</string>'),
      );
      expect(strings, contains('<string name="client_name">Demo App</string>'));
      expect(manifest, contains('com.naver.sdk.clientId'));
      expect(plist, contains('<string>demo-naver</string>'));
      expect(plist, contains('<key>NidConsumerKey</key>'));
      expect(plist, contains('<string>naver-id</string>'));
      expect(plist, contains('<string>naversearchapp</string>'));
      expect(
        result.changes.any(
          (c) =>
              c.category == '네이버 Android' &&
              c.message.contains('MainActivity') &&
              c.status == KAuthSetupStatus.manual,
        ),
        true,
      );
      expect(
        result.changes.any(
          (c) =>
              c.category == '네이버 iOS' &&
              c.message.contains('AppDelegate') &&
              c.status == KAuthSetupStatus.manual,
        ),
        true,
      );
    });

    test('네이버 수동 단계가 이미 설정되어 있으면 완료로 표시한다', () {
      _file(
        project,
        'android/app/src/main/kotlin/com/example/demo/MainActivity.kt',
      )
        ..parent.createSync(recursive: true)
        ..writeAsStringSync('''
import io.flutter.embedding.android.FlutterFragmentActivity

class MainActivity: FlutterFragmentActivity()
''');

      _file(project, 'ios/Runner/AppDelegate.swift').writeAsStringSync('''
import Flutter
import NidThirdPartyLogin

class AppDelegate: FlutterAppDelegate {
  override func application(
    _ app: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey : Any] = [:]
  ) -> Bool {
    if NidOAuth.shared.handleURL(url) { return true }
    return super.application(app, open: url, options: options)
  }
}
''');

      final result = KAuthSetupRunner(root: project).run(
        const KAuthSetupOptions(
          mode: KAuthSetupMode.apply,
          providers: {'naver'},
          naverClientId: 'naver-id',
          naverClientSecret: 'naver-secret',
          naverAppName: 'Demo App',
          naverUrlScheme: 'demo-naver',
        ),
      );

      expect(
        result.changes.any(
          (c) =>
              c.message.contains('MainActivity') &&
              c.status == KAuthSetupStatus.alreadyConfigured,
        ),
        true,
      );
      expect(
        result.changes.any(
          (c) =>
              c.message.contains('AppDelegate') &&
              c.status == KAuthSetupStatus.alreadyConfigured,
        ),
        true,
      );
    });

    test('구글 iOS URLTypes가 이미 있어도 새 scheme을 보존해서 추가한다', () {
      _file(project, 'ios/Runner/Info.plist').writeAsStringSync('''
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
    <key>CFBundleURLTypes</key>
    <array>
        <dict>
            <key>CFBundleURLSchemes</key>
            <array>
                <string>existing.scheme</string>
            </array>
        </dict>
    </array>
</dict>
</plist>
''');

      final result = KAuthSetupRunner(root: project).run(
        const KAuthSetupOptions(
          mode: KAuthSetupMode.apply,
          providers: {'google'},
          googleReversedClientId: 'com.googleusercontent.apps.123',
        ),
      );

      final plist = _file(project, 'ios/Runner/Info.plist').readAsStringSync();

      expect(result.changed, true);
      expect(plist, contains('<string>existing.scheme</string>'));
      expect(
        plist,
        contains('<string>com.googleusercontent.apps.123</string>'),
      );
      expect(_count(plist, '<key>CFBundleURLTypes</key>'), 1);
    });
  });
}

void _writeProjectSkeleton(Directory project) {
  _file(project, 'pubspec.yaml')
    ..parent.createSync(recursive: true)
    ..writeAsStringSync('name: demo_app\n');

  _file(project, 'android/app/src/main/AndroidManifest.xml')
    ..parent.createSync(recursive: true)
    ..writeAsStringSync('''
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <application android:label="demo">
    </application>
</manifest>
''');

  _file(project, 'ios/Runner/Info.plist')
    ..parent.createSync(recursive: true)
    ..writeAsStringSync('''
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>demo</string>
</dict>
</plist>
''');
}

File _file(Directory root, String path) => File('${root.path}/$path');

int _count(String text, String pattern) {
  return RegExp(RegExp.escape(pattern)).allMatches(text).length;
}
