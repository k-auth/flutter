import 'dart:io';

/// Platforms supported by `dart run k_auth setup`.
const kAuthSetupSupportedPlatforms = {'android', 'ios'};

/// Providers supported by `dart run k_auth setup`.
const kAuthSetupSupportedProviders = {'kakao', 'naver', 'google', 'apple'};

/// Providers previewed when setup is run without explicit provider options.
const kAuthSetupDefaultProviders = {'kakao', 'naver', 'google'};

/// Parses setup CLI arguments into runner options.
KAuthSetupOptions parseKAuthSetupOptions(List<String> args) {
  final isApply = args.contains('--apply');

  return KAuthSetupOptions(
    mode: isApply ? KAuthSetupMode.apply : KAuthSetupMode.dryRun,
    platforms: _parseSetupPlatforms(_readOption(args, const ['--platform'])),
    providers: _parseSetupProviders(args, apply: isApply),
    kakaoAppKey: _readOption(args, const ['--kakao-app-key']),
    naverClientId: _readOption(args, const ['--naver-client-id']),
    naverClientSecret: _readOption(args, const ['--naver-client-secret']),
    naverAppName: _readOption(args, const ['--naver-app-name']),
    naverUrlScheme: _readOption(args, const ['--naver-url-scheme']),
    googleReversedClientId: _readOption(args, const [
      '--google-reversed-client-id',
      '--google-ios-url-scheme',
      '--google-ios-scheme',
    ]),
  );
}

Set<String> _parseSetupPlatforms(String? value) {
  final normalized = value?.trim().toLowerCase();
  if (normalized == null || normalized == 'all') {
    return kAuthSetupSupportedPlatforms;
  }
  return _parseCsvOption(normalized);
}

Set<String> _parseSetupProviders(List<String> args, {required bool apply}) {
  final providersValue = _readOption(args, const ['--providers', '--provider']);
  if (providersValue != null) {
    return _parseCsvOption(providersValue);
  }
  return _defaultSetupProviders(args, apply: apply);
}

Set<String> _defaultSetupProviders(List<String> args, {required bool apply}) {
  if (!apply) return kAuthSetupDefaultProviders;

  final providers = <String>{};
  if (_readOption(args, const ['--kakao-app-key']) != null) {
    providers.add('kakao');
  }
  if (_readOption(args, const ['--naver-client-id']) != null ||
      _readOption(args, const ['--naver-client-secret']) != null ||
      _readOption(args, const ['--naver-app-name']) != null ||
      _readOption(args, const ['--naver-url-scheme']) != null) {
    providers.add('naver');
  }
  if (_readOption(args, const [
        '--google-reversed-client-id',
        '--google-ios-url-scheme',
        '--google-ios-scheme',
      ]) !=
      null) {
    providers.add('google');
  }
  return providers;
}

Set<String> _parseCsvOption(String value) {
  return value
      .split(',')
      .map((p) => p.trim().toLowerCase())
      .where((p) => p.isNotEmpty)
      .toSet();
}

String _joinOptionValues(Iterable<String> values) {
  return values.join(', ');
}

String? _readOption(List<String> args, List<String> names) {
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];

    for (final name in names) {
      if (arg == name && i + 1 < args.length && !args[i + 1].startsWith('--')) {
        return args[i + 1];
      }
      if (arg.startsWith('$name=')) {
        return arg.substring(name.length + 1);
      }
    }
  }
  return null;
}

/// Platform setup mode.
enum KAuthSetupMode {
  /// Report planned changes without writing files.
  dryRun,

  /// Write safe changes to platform files.
  apply,
}

/// Result status for one setup action.
enum KAuthSetupStatus {
  /// The change would be written in dry-run mode.
  pending,

  /// The change was written in apply mode.
  applied,

  /// The target file already contains the needed setting.
  alreadyConfigured,

  /// The step needs manual work outside safe text patching.
  manual,

  /// The change could not be automated.
  skipped,
}

/// Options for the K-Auth platform setup runner.
class KAuthSetupOptions {
  /// Whether to write changes or only preview them.
  final KAuthSetupMode mode;

  /// Target platforms: `android`, `ios`, or both.
  final Set<String> platforms;

  /// Target providers: `kakao`, `naver`, `google`, `apple`.
  final Set<String> providers;

  /// Kakao Native App Key.
  final String? kakaoAppKey;

  /// Naver Client ID.
  final String? naverClientId;

  /// Naver Client Secret.
  final String? naverClientSecret;

  /// Naver app display name.
  final String? naverAppName;

  /// Naver URL scheme configured in the Naver developer console.
  final String? naverUrlScheme;

  /// Google reversed iOS client ID.
  final String? googleReversedClientId;

  const KAuthSetupOptions({
    this.mode = KAuthSetupMode.dryRun,
    this.platforms = const {'android', 'ios'},
    this.providers = const {'kakao', 'naver', 'google'},
    this.kakaoAppKey,
    this.naverClientId,
    this.naverClientSecret,
    this.naverAppName,
    this.naverUrlScheme,
    this.googleReversedClientId,
  });

  /// Whether this setup should modify files.
  bool get shouldApply => mode == KAuthSetupMode.apply;

  /// Whether a platform should be included.
  bool includesPlatform(String platform) => platforms.contains(platform);

  /// Whether a provider should be included.
  bool includesProvider(String provider) => providers.contains(provider);
}

/// One setup action result.
class KAuthSetupChange {
  /// Platform or provider group.
  final String category;

  /// Target file path, relative to the project root when available.
  final String? path;

  /// Human-readable action description.
  final String message;

  /// Action status.
  final KAuthSetupStatus status;

  /// Additional hint for skipped or manual actions.
  final String? hint;

  const KAuthSetupChange({
    required this.category,
    required this.message,
    required this.status,
    this.path,
    this.hint,
  });

  /// JSON representation for automation.
  Map<String, Object?> toJson() => {
        'category': category,
        'message': message,
        'status': status.name,
        if (path != null) 'path': path,
        if (hint != null) 'hint': hint,
      };
}

/// Setup runner result.
class KAuthSetupResult {
  /// All attempted setup actions.
  final List<KAuthSetupChange> changes;

  const KAuthSetupResult(this.changes);

  /// Whether any file was changed.
  bool get changed => changes.any((c) => c.status == KAuthSetupStatus.applied);

  /// Whether dry-run found writable changes.
  bool get hasPending =>
      changes.any((c) => c.status == KAuthSetupStatus.pending);

  /// Whether setup still has manual confirmation steps.
  bool get hasManual => changes.any((c) => c.status == KAuthSetupStatus.manual);

  /// Whether setup produced at least one non-skipped action.
  bool get ok =>
      changes.isNotEmpty &&
      changes.every((c) => c.status != KAuthSetupStatus.skipped);

  /// JSON representation for automation.
  Map<String, Object?> toJson() => {
        'ok': ok,
        'changed': changed,
        'hasPending': hasPending,
        'hasManual': hasManual,
        'changes': changes.map((c) => c.toJson()).toList(),
      };
}

/// Applies or previews K-Auth Android/iOS platform setup.
class KAuthSetupRunner {
  /// Flutter project root.
  final Directory root;

  KAuthSetupRunner({Directory? root}) : root = root ?? Directory.current;

  /// Run setup with [options].
  KAuthSetupResult run(KAuthSetupOptions options) {
    final changes = <KAuthSetupChange>[];

    if (!_file('pubspec.yaml').existsSync()) {
      return const KAuthSetupResult([
        KAuthSetupChange(
          category: '프로젝트',
          message: 'Flutter 프로젝트 폴더에서 실행해주세요',
          status: KAuthSetupStatus.skipped,
          path: 'pubspec.yaml',
          hint: '프로젝트 루트에서 dart run k_auth setup을 실행하세요.',
        ),
      ]);
    }

    final optionIssues = <KAuthSetupChange>[];
    if (options.platforms.isEmpty) {
      optionIssues.add(const KAuthSetupChange(
        category: '옵션',
        message: '설정할 platform이 지정되지 않았습니다',
        status: KAuthSetupStatus.skipped,
        hint: '--platform android, ios 또는 all을 전달하세요.',
      ));
    }
    if (options.providers.isEmpty) {
      optionIssues.add(const KAuthSetupChange(
        category: '옵션',
        message: '설정할 Provider가 지정되지 않았습니다',
        status: KAuthSetupStatus.skipped,
        hint: '--providers kakao,naver,google,apple 또는 provider별 키 옵션을 전달하세요.',
      ));
    }

    final unsupportedPlatforms =
        options.platforms.difference(kAuthSetupSupportedPlatforms);
    if (unsupportedPlatforms.isNotEmpty) {
      optionIssues.add(KAuthSetupChange(
        category: '옵션',
        message: '지원하지 않는 platform: ${_joinOptionValues(unsupportedPlatforms)}',
        status: KAuthSetupStatus.skipped,
        hint: '지원되는 platform: android, ios, all',
      ));
    }

    final unsupportedProviders =
        options.providers.difference(kAuthSetupSupportedProviders);
    if (unsupportedProviders.isNotEmpty) {
      optionIssues.add(KAuthSetupChange(
        category: '옵션',
        message: '지원하지 않는 Provider: ${_joinOptionValues(unsupportedProviders)}',
        status: KAuthSetupStatus.skipped,
        hint: '지원되는 Provider: kakao, naver, google, apple',
      ));
    }

    if (optionIssues.isNotEmpty) {
      return KAuthSetupResult(optionIssues);
    }

    if (options.includesPlatform('android')) {
      if (options.includesProvider('kakao')) {
        _setupKakaoAndroid(options, changes);
      }
      if (options.includesProvider('naver')) {
        _setupNaverAndroid(options, changes);
      }
      if (options.includesProvider('google')) {
        _setupGoogleAndroid(changes);
      }
    }

    if (options.includesPlatform('ios')) {
      if (options.includesProvider('kakao')) {
        _setupKakaoIos(options, changes);
      }
      if (options.includesProvider('naver')) {
        _setupNaverIos(options, changes);
      }
      if (options.includesProvider('google')) {
        _setupGoogleIos(options, changes);
      }
      if (options.includesProvider('apple')) {
        _setupAppleIos(changes);
      }
    }

    if (changes.isEmpty) {
      changes.add(const KAuthSetupChange(
        category: '옵션',
        message: '요청한 platform/provider 조합에 설정 항목이 없습니다',
        status: KAuthSetupStatus.skipped,
        hint: '예: Apple 설정은 iOS에서만 확인할 수 있습니다.',
      ));
    }

    return KAuthSetupResult(changes);
  }

  void _setupKakaoAndroid(
    KAuthSetupOptions options,
    List<KAuthSetupChange> changes,
  ) {
    const path = 'android/app/src/main/AndroidManifest.xml';

    if (_missingValue(options.kakaoAppKey)) {
      changes.add(const KAuthSetupChange(
        category: '카카오 Android',
        path: path,
        message: '카카오 Custom Tabs activity 추가',
        status: KAuthSetupStatus.skipped,
        hint: '--kakao-app-key 값이 필요합니다.',
      ));
      return;
    }

    _changeTextFile(
      path: path,
      category: '카카오 Android',
      message: '카카오 Custom Tabs activity 추가',
      options: options,
      update: (content) {
        final current = content;
        if (current == null) return null;
        final scheme = 'kakao${options.kakaoAppKey!}';

        if (current.contains('AuthCodeCustomTabsActivity')) {
          if (current.contains('android:scheme="${_xml(scheme)}"')) {
            return current;
          }
          return _replaceKakaoAndroidScheme(current, scheme);
        }

        final snippet = '''

        <activity
            android:name="com.kakao.sdk.flutter.AuthCodeCustomTabsActivity"
            android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.VIEW" />
                <category android:name="android.intent.category.DEFAULT" />
                <category android:name="android.intent.category.BROWSABLE" />
                <data android:host="oauth"
                      android:scheme="${_xml(scheme)}" />
            </intent-filter>
        </activity>''';

        return _insertBeforeApplicationClose(current, snippet);
      },
      changes: changes,
    );
  }

  void _setupNaverAndroid(
    KAuthSetupOptions options,
    List<KAuthSetupChange> changes,
  ) {
    const manifestPath = 'android/app/src/main/AndroidManifest.xml';
    const stringsPath = 'android/app/src/main/res/values/strings.xml';

    final missing = <String>[
      if (_missingValue(options.naverClientId)) '--naver-client-id',
      if (_missingValue(options.naverClientSecret)) '--naver-client-secret',
      if (_missingValue(options.naverAppName)) '--naver-app-name',
    ];

    if (missing.isNotEmpty) {
      changes.add(KAuthSetupChange(
        category: '네이버 Android',
        path: stringsPath,
        message: '네이버 Android string 리소스 추가',
        status: KAuthSetupStatus.skipped,
        hint: '${missing.join(', ')} 값이 필요합니다.',
      ));
      changes.add(KAuthSetupChange(
        category: '네이버 Android',
        path: manifestPath,
        message: '네이버 Android metadata 추가',
        status: KAuthSetupStatus.skipped,
        hint: 'string 리소스 값이 준비되면 함께 적용됩니다.',
      ));
      return;
    }

    _changeTextFile(
      path: stringsPath,
      category: '네이버 Android',
      message: '네이버 Android string 리소스 추가',
      options: options,
      createIfMissing: true,
      update: (content) {
        final base = content?.trim().isNotEmpty == true
            ? content!
            : '''<?xml version="1.0" encoding="utf-8"?>
<resources>
</resources>
''';

        return _upsertAndroidString(
          _upsertAndroidString(
            _upsertAndroidString(
              base,
              'client_id',
              options.naverClientId!,
            ),
            'client_secret',
            options.naverClientSecret!,
          ),
          'client_name',
          options.naverAppName!,
        );
      },
      changes: changes,
    );

    _changeTextFile(
      path: manifestPath,
      category: '네이버 Android',
      message: '네이버 Android metadata 추가',
      options: options,
      update: (content) {
        final current = content;
        if (current == null) return null;

        if (current.contains('com.naver.sdk.clientId') &&
            current.contains('com.naver.sdk.clientSecret') &&
            current.contains('com.naver.sdk.clientName')) {
          return current;
        }

        const snippet = '''

        <meta-data
            android:name="com.naver.sdk.clientId"
            android:value="@string/client_id" />
        <meta-data
            android:name="com.naver.sdk.clientSecret"
            android:value="@string/client_secret" />
        <meta-data
            android:name="com.naver.sdk.clientName"
            android:value="@string/client_name" />''';

        return _insertBeforeApplicationClose(current, snippet);
      },
      changes: changes,
    );

    _setupNaverAndroidMainActivity(changes);
  }

  void _setupGoogleAndroid(List<KAuthSetupChange> changes) {
    const path = 'android/app/google-services.json';
    final file = _file(path);
    changes.add(KAuthSetupChange(
      category: '구글 Android',
      path: path,
      message: 'google-services.json 확인',
      status: file.existsSync()
          ? KAuthSetupStatus.alreadyConfigured
          : KAuthSetupStatus.manual,
      hint: file.existsSync()
          ? null
          : 'Firebase Console에서 google-services.json을 내려받아 android/app/에 저장하세요.',
    ));
  }

  void _setupKakaoIos(
    KAuthSetupOptions options,
    List<KAuthSetupChange> changes,
  ) {
    const path = 'ios/Runner/Info.plist';

    _changeTextFile(
      path: path,
      category: '카카오 iOS',
      message: '카카오 앱 호출 query scheme 추가',
      options: options,
      update: (content) => _upsertPlistStringArray(
        content,
        'LSApplicationQueriesSchemes',
        const ['kakaokompassauth', 'kakaolink', 'kakaotalk'],
      ),
      changes: changes,
    );

    if (_missingValue(options.kakaoAppKey)) {
      changes.add(const KAuthSetupChange(
        category: '카카오 iOS',
        path: path,
        message: '카카오 URL scheme 추가',
        status: KAuthSetupStatus.skipped,
        hint: '--kakao-app-key 값이 필요합니다.',
      ));
      return;
    }

    _changeTextFile(
      path: path,
      category: '카카오 iOS',
      message: '카카오 URL scheme 추가',
      options: options,
      update: (content) => _upsertPlistUrlScheme(
        content,
        'kakao${options.kakaoAppKey}',
      ),
      changes: changes,
    );
  }

  void _setupNaverIos(
    KAuthSetupOptions options,
    List<KAuthSetupChange> changes,
  ) {
    const path = 'ios/Runner/Info.plist';

    _changeTextFile(
      path: path,
      category: '네이버 iOS',
      message: '네이버 앱 호출 query scheme 추가',
      options: options,
      update: (content) => _upsertPlistStringArray(
        content,
        'LSApplicationQueriesSchemes',
        const ['naversearchapp', 'naversearchthirdlogin'],
      ),
      changes: changes,
    );

    if (_missingValue(options.naverUrlScheme)) {
      changes.add(const KAuthSetupChange(
        category: '네이버 iOS',
        path: path,
        message: '네이버 URL scheme 추가',
        status: KAuthSetupStatus.skipped,
        hint: '--naver-url-scheme 값이 필요합니다.',
      ));
    } else {
      _changeTextFile(
        path: path,
        category: '네이버 iOS',
        message: '네이버 URL scheme 추가',
        options: options,
        update: (content) => _upsertPlistUrlScheme(
          content,
          options.naverUrlScheme!,
        ),
        changes: changes,
      );
    }

    final missing = <String>[
      if (_missingValue(options.naverClientId)) '--naver-client-id',
      if (_missingValue(options.naverClientSecret)) '--naver-client-secret',
      if (_missingValue(options.naverAppName)) '--naver-app-name',
    ];

    if (missing.isNotEmpty) {
      changes.add(KAuthSetupChange(
        category: '네이버 iOS',
        path: path,
        message: '네이버 Info.plist client 설정 추가',
        status: KAuthSetupStatus.skipped,
        hint: '${missing.join(', ')} 값이 필요합니다.',
      ));
      return;
    }

    _changeTextFile(
      path: path,
      category: '네이버 iOS',
      message: '네이버 Info.plist client 설정 추가',
      options: options,
      update: (content) {
        var next = _upsertPlistScalar(
          content,
          'NidConsumerKey',
          options.naverClientId!,
        );
        next = _upsertPlistScalar(
          next,
          'NidConsumerSecret',
          options.naverClientSecret!,
        );
        next = _upsertPlistScalar(
          next,
          'NidAppName',
          options.naverAppName!,
        );
        return next;
      },
      changes: changes,
    );

    _setupNaverIosAppDelegate(changes);
  }

  void _setupGoogleIos(
    KAuthSetupOptions options,
    List<KAuthSetupChange> changes,
  ) {
    const path = 'ios/Runner/Info.plist';

    if (_missingValue(options.googleReversedClientId)) {
      changes.add(const KAuthSetupChange(
        category: '구글 iOS',
        path: path,
        message: 'Google reversed client ID URL scheme 추가',
        status: KAuthSetupStatus.skipped,
        hint: '--google-reversed-client-id 값이 필요합니다.',
      ));
      return;
    }

    _changeTextFile(
      path: path,
      category: '구글 iOS',
      message: 'Google reversed client ID URL scheme 추가',
      options: options,
      update: (content) => _upsertPlistUrlScheme(
        content,
        options.googleReversedClientId!,
      ),
      changes: changes,
    );
  }

  void _setupAppleIos(List<KAuthSetupChange> changes) {
    changes.add(const KAuthSetupChange(
      category: '애플 iOS',
      message: 'Sign in with Apple capability 확인',
      status: KAuthSetupStatus.manual,
      hint: 'Xcode Signing & Capabilities에서 Sign in with Apple을 추가하세요.',
    ));
  }

  void _setupNaverAndroidMainActivity(List<KAuthSetupChange> changes) {
    final file = _findMainActivity();

    if (file == null) {
      changes.add(const KAuthSetupChange(
        category: '네이버 Android',
        message: 'MainActivity가 FlutterFragmentActivity를 상속하는지 확인',
        status: KAuthSetupStatus.manual,
        hint: 'android/app/src/main/kotlin 또는 java 아래 MainActivity에서 '
            'FlutterActivity를 FlutterFragmentActivity로 바꾸세요.',
      ));
      return;
    }

    final content = file.readAsStringSync();
    final configured = content.contains('FlutterFragmentActivity');
    changes.add(KAuthSetupChange(
      category: '네이버 Android',
      path: _relative(file),
      message: 'MainActivity가 FlutterFragmentActivity를 상속하는지 확인',
      status: configured
          ? KAuthSetupStatus.alreadyConfigured
          : KAuthSetupStatus.manual,
      hint: configured
          ? null
          : 'flutter_naver_login은 FragmentActivity가 필요합니다. '
              'FlutterActivity import/상속을 FlutterFragmentActivity로 바꾸세요.',
    ));
  }

  void _setupNaverIosAppDelegate(List<KAuthSetupChange> changes) {
    final file = _firstExistingFile(const [
      'ios/Runner/AppDelegate.swift',
      'ios/Runner/AppDelegate.m',
      'ios/Runner/AppDelegate.mm',
    ]);

    if (file == null) {
      changes.add(const KAuthSetupChange(
        category: '네이버 iOS',
        message: 'AppDelegate URL handling 추가',
        status: KAuthSetupStatus.manual,
        hint: 'ios/Runner/AppDelegate에서 NidOAuth.shared.handleURL(url)을 '
            'open url 처리에 연결하세요.',
      ));
      return;
    }

    final content = file.readAsStringSync();
    final configured =
        content.contains('NidOAuth') && content.contains('handleURL');
    changes.add(KAuthSetupChange(
      category: '네이버 iOS',
      path: _relative(file),
      message: 'AppDelegate URL handling 추가',
      status: configured
          ? KAuthSetupStatus.alreadyConfigured
          : KAuthSetupStatus.manual,
      hint: configured
          ? null
          : 'NidThirdPartyLogin import 후 application(_:open:options:)에서 '
              'NidOAuth.shared.handleURL(url)을 호출하세요.',
    ));
  }

  void _changeTextFile({
    required String path,
    required String category,
    required String message,
    required KAuthSetupOptions options,
    required String? Function(String? content) update,
    required List<KAuthSetupChange> changes,
    bool createIfMissing = false,
  }) {
    final file = _file(path);

    if (!file.existsSync() && !createIfMissing) {
      changes.add(KAuthSetupChange(
        category: category,
        path: path,
        message: message,
        status: KAuthSetupStatus.skipped,
        hint: '$path 파일을 찾을 수 없습니다.',
      ));
      return;
    }

    final current = file.existsSync() ? file.readAsStringSync() : null;
    final next = update(current);

    if (next == null) {
      changes.add(KAuthSetupChange(
        category: category,
        path: path,
        message: message,
        status: KAuthSetupStatus.skipped,
        hint: '$path 파일 구조를 자동으로 수정할 수 없습니다.',
      ));
      return;
    }

    if (current == next) {
      changes.add(KAuthSetupChange(
        category: category,
        path: path,
        message: message,
        status: KAuthSetupStatus.alreadyConfigured,
      ));
      return;
    }

    if (options.shouldApply) {
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(next);
    }

    changes.add(KAuthSetupChange(
      category: category,
      path: path,
      message: message,
      status: options.shouldApply
          ? KAuthSetupStatus.applied
          : KAuthSetupStatus.pending,
    ));
  }

  File _file(String path) => File('${root.path}/$path');

  File? _findMainActivity() {
    for (final dirPath in const [
      'android/app/src/main/kotlin',
      'android/app/src/main/java',
    ]) {
      final dir = Directory('${root.path}/$dirPath');
      if (!dir.existsSync()) continue;

      for (final entity in dir.listSync(recursive: true)) {
        if (entity is File &&
            (entity.path.endsWith('/MainActivity.kt') ||
                entity.path.endsWith('/MainActivity.java'))) {
          return entity;
        }
      }
    }
    return null;
  }

  File? _firstExistingFile(List<String> paths) {
    for (final path in paths) {
      final file = _file(path);
      if (file.existsSync()) return file;
    }
    return null;
  }

  String _relative(File file) {
    final prefix = '${root.path}/';
    return file.path.startsWith(prefix)
        ? file.path.substring(prefix.length)
        : file.path;
  }
}

bool _missingValue(String? value) => value == null || value.trim().isEmpty;

String _xml(String value) {
  return value
      .replaceAll('&', '&amp;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');
}

String? _insertBeforeApplicationClose(String content, String snippet) {
  const marker = '</application>';
  final index = content.lastIndexOf(marker);
  if (index < 0) return null;
  return '${content.substring(0, index)}$snippet\n    ${content.substring(index)}';
}

String? _replaceKakaoAndroidScheme(String content, String scheme) {
  const activityName = 'com.kakao.sdk.flutter.AuthCodeCustomTabsActivity';
  final nameIndex = content.indexOf(activityName);
  if (nameIndex < 0) return null;

  final start = content.lastIndexOf('<activity', nameIndex);
  final end = content.indexOf('</activity>', nameIndex);
  if (start < 0 || end < 0) return null;

  final closeEnd = end + '</activity>'.length;
  final block = content.substring(start, closeEnd);
  final schemePattern = RegExp(r'android:scheme="[^"]*"');
  if (!schemePattern.hasMatch(block)) return null;

  final nextBlock = block.replaceFirst(
    schemePattern,
    'android:scheme="${_xml(scheme)}"',
  );
  return content.replaceRange(start, closeEnd, nextBlock);
}

String _upsertAndroidString(String content, String name, String value) {
  final escapedValue = _xml(value);
  final pattern = RegExp(
    '<string\\s+name="$name">[^<]*</string>',
    multiLine: true,
  );

  if (pattern.hasMatch(content)) {
    return content.replaceFirst(
      pattern,
      '<string name="$name">$escapedValue</string>',
    );
  }

  const marker = '</resources>';
  final index = content.lastIndexOf(marker);
  if (index < 0) return content;

  return '${content.substring(0, index)}'
      '    <string name="$name">$escapedValue</string>\n'
      '${content.substring(index)}';
}

String? _upsertPlistStringArray(
  String? content,
  String key,
  List<String> values,
) {
  if (content == null) return null;

  final range = _findPlistArrayRange(content, key);

  if (range == null) {
    final entries =
        values.map((v) => '    <string>${_xml(v)}</string>').join('\n');
    return _insertBeforePlistDictClose(
      content,
      '''
    <key>$key</key>
    <array>
$entries
    </array>''',
    );
  }

  var body = content.substring(range.bodyStart, range.bodyEnd);
  var changed = false;
  for (final value in values) {
    if (!body.contains('<string>${_xml(value)}</string>')) {
      body = '$body\n    <string>${_xml(value)}</string>';
      changed = true;
    }
  }

  if (!changed) return content;

  return content.replaceRange(
    range.keyStart,
    range.closeEnd,
    '<key>$key</key>\n    <array>$body\n    </array>',
  );
}

String? _upsertPlistUrlScheme(String? content, String scheme) {
  if (content == null) return null;

  final escapedScheme = _xml(scheme);
  if (content.contains('<string>$escapedScheme</string>')) {
    return content;
  }

  final entry = '''
        <dict>
            <key>CFBundleTypeRole</key>
            <string>Editor</string>
            <key>CFBundleURLSchemes</key>
            <array>
                <string>$escapedScheme</string>
            </array>
        </dict>''';

  final range = _findPlistArrayRange(content, 'CFBundleURLTypes');

  if (range == null) {
    return _insertBeforePlistDictClose(
      content,
      '''
    <key>CFBundleURLTypes</key>
    <array>
$entry
    </array>''',
    );
  }

  final body = content.substring(range.bodyStart, range.bodyEnd);
  return content.replaceRange(
    range.keyStart,
    range.closeEnd,
    '<key>CFBundleURLTypes</key>\n    <array>$body\n$entry\n    </array>',
  );
}

String? _upsertPlistScalar(String? content, String key, String value) {
  if (content == null) return null;

  final escapedValue = _xml(value);
  final pattern =
      RegExp('<key>$key</key>\\s*<string>.*?</string>', dotAll: true);

  if (pattern.hasMatch(content)) {
    return content.replaceFirst(
      pattern,
      '<key>$key</key>\n    <string>$escapedValue</string>',
    );
  }

  return _insertBeforePlistDictClose(
    content,
    '''
    <key>$key</key>
    <string>$escapedValue</string>''',
  );
}

String? _insertBeforePlistDictClose(String content, String snippet) {
  const marker = '</dict>';
  final index = content.lastIndexOf(marker);
  if (index < 0) return null;
  return '${content.substring(0, index)}$snippet\n${content.substring(index)}';
}

_PlistArrayRange? _findPlistArrayRange(String content, String key) {
  final keyPattern = RegExp('<key>$key</key>');
  final keyMatch = keyPattern.firstMatch(content);
  if (keyMatch == null) return null;

  final arrayOpen =
      RegExp('<array>').firstMatch(content.substring(keyMatch.end));
  if (arrayOpen == null) return null;

  final openEnd = keyMatch.end + arrayOpen.end;
  final close = _findMatchingArrayClose(content, openEnd);
  if (close == null) return null;

  return _PlistArrayRange(
    keyStart: keyMatch.start,
    bodyStart: openEnd,
    bodyEnd: close.start,
    closeEnd: close.end,
  );
}

RegExpMatch? _findMatchingArrayClose(String content, int searchStart) {
  final tagPattern = RegExp(r'</?array>');
  var depth = 1;

  for (final match in tagPattern.allMatches(content, searchStart)) {
    final tag = match.group(0)!;
    if (tag == '<array>') {
      depth++;
    } else {
      depth--;
      if (depth == 0) return match;
    }
  }

  return null;
}

class _PlistArrayRange {
  final int keyStart;
  final int bodyStart;
  final int bodyEnd;
  final int closeEnd;

  const _PlistArrayRange({
    required this.keyStart,
    required this.bodyStart,
    required this.bodyEnd,
    required this.closeEnd,
  });
}
