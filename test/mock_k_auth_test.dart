import 'package:flutter_test/flutter_test.dart';
import 'package:k_auth/k_auth.dart';

void main() {
  group('MockKAuth', () {
    late MockKAuth mockKAuth;

    setUp(() {
      mockKAuth = MockKAuth();
    });

    tearDown(() {
      mockKAuth.dispose();
    });

    group('초기 상태', () {
      test('기본값 확인', () {
        expect(mockKAuth.isInitialized, false);
        expect(mockKAuth.isSignedIn, false);
        expect(mockKAuth.currentUser, null);
        expect(mockKAuth.currentProvider, null);
        expect(mockKAuth.serverToken, null);
      });

      test('configuredProviders 기본값은 모든 Provider', () {
        expect(mockKAuth.configuredProviders, [
          AuthProvider.kakao,
          AuthProvider.naver,
          AuthProvider.google,
          AuthProvider.apple,
        ]);
      });
    });

    group('signedIn factory', () {
      test('이미 로그인된 상태로 생성', () {
        final user = KAuthUser(
          id: 'test_123',
          provider: AuthProvider.kakao,
          email: 'test@example.com',
        );

        final mock = MockKAuth.signedIn(user: user, serverToken: 'jwt_token');

        expect(mock.isInitialized, true);
        expect(mock.isSignedIn, true);
        expect(mock.currentUser, user);
        expect(mock.userId, 'test_123');
        expect(mock.email, 'test@example.com');
        expect(mock.serverToken, 'jwt_token');
        expect(mock.currentProvider, AuthProvider.kakao);

        mock.dispose();
      });
    });

    group('signIn', () {
      test('mockUser가 있으면 성공', () async {
        final user = KAuthUser(
          id: 'user_123',
          provider: AuthProvider.kakao,
          name: 'Test User',
          email: 'test@test.com',
        );
        mockKAuth.mockUser = user;

        final result = await mockKAuth.signIn(AuthProvider.kakao);

        expect(result.success, true);
        expect(result.user?.id, 'user_123');
        expect(result.user?.name, 'Test User');
        expect(mockKAuth.isSignedIn, true);
        expect(mockKAuth.currentUser?.id, 'user_123');
      });

      test('mockFailure가 있으면 실패', () async {
        mockKAuth.mockFailure = const CancelledError(
          code: 'USER_CANCELLED',
          message: '사용자가 로그인을 취소했습니다',
        );

        final result = await mockKAuth.signIn(AuthProvider.naver);

        expect(result.success, false);
        expect(result.errorCode, 'USER_CANCELLED');
        expect(result.errorMessage, '사용자가 로그인을 취소했습니다');
        expect(mockKAuth.isSignedIn, false);
      });

      test('mockUser/mockFailure 없으면 자동 생성된 사용자로 성공', () async {
        final result = await mockKAuth.signIn(AuthProvider.google);

        expect(result.success, true);
        expect(result.user, isNotNull);
        expect(result.user?.provider, AuthProvider.google);
        expect(mockKAuth.isSignedIn, true);
      });

      test('signIn 후 authStateChanges 스트림 발생', () async {
        final user = KAuthUser(id: 'stream_test', provider: AuthProvider.apple);
        mockKAuth.mockUser = user;

        final states = <KAuthUser?>[];
        final subscription = mockKAuth.authStateChanges.listen(states.add);

        await mockKAuth.signIn(AuthProvider.apple);
        await Future.delayed(Duration.zero);

        expect(states.length, 2);
        expect(states.first, isNull);
        expect(states.last?.id, 'stream_test');

        await subscription.cancel();
      });
    });

    group('signOut', () {
      test('로그아웃 성공', () async {
        // 먼저 로그인
        mockKAuth.mockUser =
            KAuthUser(id: 'user', provider: AuthProvider.kakao);
        await mockKAuth.signIn(AuthProvider.kakao);
        expect(mockKAuth.isSignedIn, true);

        // 로그아웃
        final result = await mockKAuth.signOut();

        expect(result.success, true);
        expect(mockKAuth.isSignedIn, false);
        expect(mockKAuth.currentUser, null);
      });

      test('signOutAll 성공', () async {
        // 먼저 로그인
        mockKAuth.mockUser =
            KAuthUser(id: 'user', provider: AuthProvider.kakao);
        await mockKAuth.signIn(AuthProvider.kakao);

        // 전체 로그아웃
        final results = await mockKAuth.signOutAll();

        expect(results.length, 4);
        expect(results.every((r) => r.success), true);
        expect(mockKAuth.isSignedIn, false);
      });
    });

    group('unlink', () {
      test('지원되는 Provider 연결해제 성공', () async {
        mockKAuth.mockUser =
            KAuthUser(id: 'user', provider: AuthProvider.kakao);
        await mockKAuth.signIn(AuthProvider.kakao);

        final result = await mockKAuth.unlink(AuthProvider.kakao);

        expect(result.success, true);
        expect(mockKAuth.isSignedIn, false);
      });

      test('Apple 연결해제 실패', () async {
        final result = await mockKAuth.unlink(AuthProvider.apple);

        expect(result.success, false);
        expect(result.errorCode, 'PROVIDER_NOT_SUPPORTED');
      });
    });

    group('refreshToken', () {
      test('로그인 상태에서 토큰 갱신 성공', () async {
        mockKAuth.mockUser =
            KAuthUser(id: 'user', provider: AuthProvider.kakao);
        await mockKAuth.signIn(AuthProvider.kakao);

        final result = await mockKAuth.refreshToken();

        expect(result.success, true);
        expect(result.accessToken, contains('refreshed'));
      });

      test('미로그인 상태에서 실패', () async {
        final result = await mockKAuth.refreshToken();

        expect(result.success, false);
        expect(result.errorCode, 'REFRESH_FAILED');
      });

      test('Apple 토큰 갱신 미지원', () async {
        mockKAuth.mockUser =
            KAuthUser(id: 'user', provider: AuthProvider.apple);
        await mockKAuth.signIn(AuthProvider.apple);

        final result = await mockKAuth.refreshToken(AuthProvider.apple);

        expect(result.success, false);
        expect(result.errorCode, 'PROVIDER_NOT_SUPPORTED');
      });
    });

    group('편의 getter', () {
      test('userId, name, email, avatar', () async {
        mockKAuth.mockUser = KAuthUser(
          id: 'id_123',
          provider: AuthProvider.kakao,
          name: 'Name',
          email: 'email@test.com',
          avatar: 'https://avatar.url',
        );
        await mockKAuth.signIn(AuthProvider.kakao);

        expect(mockKAuth.userId, 'id_123');
        expect(mockKAuth.name, 'Name');
        expect(mockKAuth.email, 'email@test.com');
        expect(mockKAuth.avatar, 'https://avatar.url');
      });
    });

    group('헬퍼 메서드', () {
      test('setSignedIn', () {
        final user = KAuthUser(id: 'helper_test', provider: AuthProvider.naver);

        mockKAuth.setSignedIn(user, serverToken: 'token');

        expect(mockKAuth.isSignedIn, true);
        expect(mockKAuth.currentUser?.id, 'helper_test');
        expect(mockKAuth.serverToken, 'token');
      });

      test('setSignedOut', () {
        mockKAuth.setSignedIn(
          KAuthUser(id: 'user', provider: AuthProvider.kakao),
        );
        expect(mockKAuth.isSignedIn, true);

        mockKAuth.setSignedOut();

        expect(mockKAuth.isSignedIn, false);
      });

      test('setFailure', () async {
        mockKAuth.setFailure(
          code: 'CUSTOM_ERROR',
          message: 'Custom error message',
        );

        final result = await mockKAuth.signIn(AuthProvider.kakao);

        expect(result.success, false);
        expect(result.errorCode, 'CUSTOM_ERROR');
      });

      test('setCancelled', () async {
        mockKAuth.setCancelled();

        final result = await mockKAuth.signIn(AuthProvider.kakao);

        expect(result.success, false);
        expect(result.errorCode, 'USER_CANCELLED');
      });

      test('setNetworkError', () async {
        mockKAuth.setNetworkError();

        final result = await mockKAuth.signIn(AuthProvider.google);

        expect(result.success, false);
        expect(result.errorCode, 'NETWORK_ERROR');
      });

      test('setTimeout', () async {
        mockKAuth.setTimeout();

        final result = await mockKAuth.signIn(AuthProvider.kakao);

        expect(result.success, false);
        expect(result.errorCode, 'TIMEOUT');
      });

      test('simulateTokenExpiry', () async {
        // 먼저 로그인
        mockKAuth.mockUser =
            KAuthUser(id: 'user', provider: AuthProvider.kakao);
        await mockKAuth.signIn(AuthProvider.kakao);
        expect(mockKAuth.isExpired, false);

        // 토큰 만료 시뮬레이션
        mockKAuth.simulateTokenExpiry();

        expect(mockKAuth.isExpired, true);
        expect(mockKAuth.isSignedIn, true); // 로그인 상태는 유지
      });

      test('simulateAuthStateChange', () async {
        final states = <KAuthUser?>[];
        final subscription = mockKAuth.authStateChanges.listen(states.add);

        final user =
            KAuthUser(id: 'state_change', provider: AuthProvider.naver);
        mockKAuth.simulateAuthStateChange(user);
        await Future.delayed(Duration.zero);

        expect(states.length, 2);
        expect(states.first, isNull);
        expect(states.last?.id, 'state_change');
        expect(mockKAuth.currentUser?.id, 'state_change');

        await subscription.cancel();
      });

      test('reset', () async {
        mockKAuth.mockUser =
            KAuthUser(id: 'user', provider: AuthProvider.kakao);
        await mockKAuth.signIn(AuthProvider.kakao);
        expect(mockKAuth.isSignedIn, true);

        mockKAuth.reset();

        expect(mockKAuth.isInitialized, false);
        expect(mockKAuth.isSignedIn, false);
        expect(mockKAuth.mockUser, null);
        expect(mockKAuth.mockFailure, null);
      });
    });

    group('delay', () {
      test('지연 시간 적용', () async {
        mockKAuth.delay = Duration(milliseconds: 100);

        final stopwatch = Stopwatch()..start();
        await mockKAuth.signIn(AuthProvider.kakao);
        stopwatch.stop();

        expect(stopwatch.elapsedMilliseconds, greaterThanOrEqualTo(100));
      });
    });

    group('호출 카운터', () {
      test('signInCount 및 signInCountFor', () async {
        await mockKAuth.signIn(AuthProvider.kakao);
        await mockKAuth.signIn(AuthProvider.kakao);
        await mockKAuth.signIn(AuthProvider.google);

        expect(mockKAuth.signInCount, 3);
        expect(mockKAuth.signInCountFor(AuthProvider.kakao), 2);
        expect(mockKAuth.signInCountFor(AuthProvider.google), 1);
        expect(mockKAuth.signInCountFor(AuthProvider.naver), 0);
      });

      test('signOutCount 및 signOutCountFor', () async {
        mockKAuth.mockUser =
            KAuthUser(id: 'user', provider: AuthProvider.kakao);
        await mockKAuth.signIn(AuthProvider.kakao);

        await mockKAuth.signOut();
        await mockKAuth.signOut(AuthProvider.naver);

        expect(mockKAuth.signOutCount, 2);
      });

      test('refreshCount', () async {
        mockKAuth.mockUser =
            KAuthUser(id: 'user', provider: AuthProvider.kakao);
        await mockKAuth.signIn(AuthProvider.kakao);

        await mockKAuth.refreshToken();
        await mockKAuth.refreshToken();

        expect(mockKAuth.refreshCount, 2);
      });

      test('unlinkCount', () async {
        await mockKAuth.unlink(AuthProvider.kakao);
        await mockKAuth.unlink(AuthProvider.naver);

        expect(mockKAuth.unlinkCount, 2);
      });

      test('resetCounters', () async {
        await mockKAuth.signIn(AuthProvider.kakao);
        await mockKAuth.signIn(AuthProvider.google);
        expect(mockKAuth.signInCount, 2);

        mockKAuth.resetCounters();

        expect(mockKAuth.signInCount, 0);
        expect(mockKAuth.signInCountFor(AuthProvider.kakao), 0);
        expect(mockKAuth.signOutCount, 0);
        expect(mockKAuth.refreshCount, 0);
        expect(mockKAuth.unlinkCount, 0);
      });
    });

    group('failThenSucceed', () {
      test('N번 실패 후 성공', () async {
        mockKAuth.mockUser =
            KAuthUser(id: 'user', provider: AuthProvider.kakao);
        mockKAuth.failThenSucceed(times: 2);

        final result1 = await mockKAuth.signIn(AuthProvider.kakao);
        expect(result1.success, false);

        final result2 = await mockKAuth.signIn(AuthProvider.kakao);
        expect(result2.success, false);

        final result3 = await mockKAuth.signIn(AuthProvider.kakao);
        expect(result3.success, true);
      });

      test('커스텀 실패 타입 지정', () async {
        mockKAuth.mockUser =
            KAuthUser(id: 'user', provider: AuthProvider.kakao);
        mockKAuth.failThenSucceed(
          times: 1,
          failure: const TokenError(
            code: 'TOKEN_EXPIRED',
            message: '토큰 만료',
          ),
        );

        final result1 = await mockKAuth.signIn(AuthProvider.kakao);
        expect(result1.success, false);
        expect(result1.errorCode, 'TOKEN_EXPIRED');

        final result2 = await mockKAuth.signIn(AuthProvider.kakao);
        expect(result2.success, true);
      });

      test('실패 중에도 호출 카운터 증가', () async {
        mockKAuth.mockUser =
            KAuthUser(id: 'user', provider: AuthProvider.kakao);
        mockKAuth.failThenSucceed(times: 2);

        await mockKAuth.signIn(AuthProvider.kakao);
        await mockKAuth.signIn(AuthProvider.kakao);
        await mockKAuth.signIn(AuthProvider.kakao);

        expect(mockKAuth.signInCount, 3);
        expect(mockKAuth.signInCountFor(AuthProvider.kakao), 3);
      });
    });

    group('토큰 만료 시뮬레이션', () {
      test('expireAfter', () async {
        mockKAuth.mockUser =
            KAuthUser(id: 'user', provider: AuthProvider.kakao);
        await mockKAuth.signIn(AuthProvider.kakao);

        mockKAuth.expireAfter(const Duration(hours: 1));
        expect(mockKAuth.isExpired, false);
        expect(mockKAuth.isExpiringSoon(const Duration(hours: 2)), true);
      });

      test('expireNow', () async {
        mockKAuth.mockUser =
            KAuthUser(id: 'user', provider: AuthProvider.kakao);
        await mockKAuth.signIn(AuthProvider.kakao);
        expect(mockKAuth.isExpired, false);

        mockKAuth.expireNow();
        expect(mockKAuth.isExpired, true);
        expect(mockKAuth.expiresIn, Duration.zero);
      });

      test('expiresAt 반환', () async {
        mockKAuth.mockUser =
            KAuthUser(id: 'user', provider: AuthProvider.kakao);
        await mockKAuth.signIn(AuthProvider.kakao);

        expect(mockKAuth.expiresAt, isNotNull);
      });
    });

    group('demo factory', () {
      test('기본 데모 사용자로 생성', () {
        final mock = MockKAuth.demo();

        expect(mock.isInitialized, true);
        expect(mock.isSignedIn, true);
        expect(mock.currentUser?.id, 'demo_user');
        expect(mock.currentUser?.name, '데모 사용자');
        expect(mock.currentUser?.email, 'demo@example.com');

        mock.dispose();
      });

      test('커스텀 사용자로 생성', () {
        final user = KAuthUser(
          id: 'custom_demo',
          provider: AuthProvider.google,
          name: '커스텀 사용자',
        );
        final mock = MockKAuth.demo(user: user);

        expect(mock.currentUser?.id, 'custom_demo');
        expect(mock.currentUser?.name, '커스텀 사용자');

        mock.dispose();
      });

      test('로그아웃 상태로 시작', () {
        final mock = MockKAuth.demo(signedIn: false);

        expect(mock.isInitialized, true);
        expect(mock.isSignedIn, false);

        mock.dispose();
      });
    });

    group('isConfigured', () {
      test('기본값은 모든 Provider 설정됨', () {
        expect(mockKAuth.isConfigured(AuthProvider.kakao), true);
        expect(mockKAuth.isConfigured(AuthProvider.naver), true);
        expect(mockKAuth.isConfigured(AuthProvider.google), true);
        expect(mockKAuth.isConfigured(AuthProvider.apple), true);
      });

      test('특정 Provider만 설정', () {
        final mock = MockKAuth(
          mockConfiguredProviders: [AuthProvider.kakao],
        );

        expect(mock.isConfigured(AuthProvider.kakao), true);
        expect(mock.isConfigured(AuthProvider.naver), false);

        mock.dispose();
      });
    });
  });
}
