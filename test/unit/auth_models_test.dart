import 'package:aran/core/errors/app_exception.dart';
import 'package:aran/modules/aran/authentication/models/auth_models.dart';
import 'package:aran/modules/aran/authentication/models/registration_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AuthModels', () {
    test('LoginRequest serializes trimmed email and redacts password in toString', () {
      const req = LoginRequest(
        email: '  user@example.com  ',
        password: 'MySecretPassword123',
      );

      expect(req.toJson(), {
        'email': 'user@example.com',
        'password': 'MySecretPassword123',
      });
      expect(req.toString(), isNot(contains('MySecretPassword123')));
      expect(req.toString(), isNot(contains('user@example.com')));
    });

    test('LoginResponse parses valid payload with multiple roles and redacts tokens', () {
      final res = LoginResponse.fromJson({
        'userId': '11111111-1111-1111-1111-111111111111',
        'accessToken': 'jwt-access-secret',
        'tokenType': 'Bearer',
        'expiresAtUtc': '2026-12-02T12:15:00Z',
        'roles': ['normal_user', 'service_provider'],
        'refreshToken': 'mobile.refresh-secret',
        'absoluteExpiresAtUtc': '2027-01-01T12:00:00Z',
      });

      expect(res.userId, '11111111-1111-1111-1111-111111111111');
      expect(res.accessToken, 'jwt-access-secret');
      expect(res.tokenType, 'Bearer');
      expect(res.expiresAtUtc.isUtc, isTrue);
      expect(res.roles, ['normal_user', 'service_provider']);
      expect(res.refreshToken, 'mobile.refresh-secret');
      expect(res.absoluteExpiresAtUtc?.isUtc, isTrue);
      expect(res.toString(), isNot(contains('jwt-access-secret')));
      expect(res.toString(), isNot(contains('mobile.refresh-secret')));
    });

    test('LoginResponse rejects missing or malformed required fields', () {
      expect(
        () => LoginResponse.fromJson('not-a-map'),
        throwsA(isA<MalformedResponseException>()),
      );
      expect(
        () => LoginResponse.fromJson({
          'userId': '',
          'accessToken': 'jwt',
          'tokenType': 'Bearer',
          'expiresAtUtc': '2026-12-02T12:15:00Z',
          'roles': ['normal_user'],
        }),
        throwsA(isA<MalformedResponseException>()),
      );
      expect(
        () => LoginResponse.fromJson({
          'userId': 'u-1',
          'accessToken': 'jwt',
          'tokenType': 'Basic',
          'expiresAtUtc': '2026-12-02T12:15:00Z',
          'roles': ['normal_user'],
        }),
        throwsA(isA<MalformedResponseException>()),
      );
      expect(
        () => LoginResponse.fromJson({
          'userId': 'u-1',
          'accessToken': 'jwt',
          'tokenType': 'Bearer',
          'expiresAtUtc': '2026-12-02T12:15:00Z',
          'roles': [],
        }),
        throwsA(isA<MalformedResponseException>()),
      );
      expect(
        () => LoginResponse.fromJson({
          'userId': 'u-1',
          'accessToken': 'jwt',
          'tokenType': 'Bearer',
          'expiresAtUtc': 'not-a-date',
          'roles': ['normal_user'],
        }),
        throwsA(isA<MalformedResponseException>()),
      );
    });

    test('UserProfile parses valid profile and nullable profileImageUrl', () {
      final profile = UserProfile.fromJson({
        'displayName': 'Kamal Perera',
        'profileImageUrl': null,
        'createdAt': '2026-12-01T08:00:00Z',
        'updatedAt': '2026-12-02T09:30:00Z',
      });

      expect(profile.displayName, 'Kamal Perera');
      expect(profile.profileImageUrl, isNull);
      expect(profile.createdAt.isUtc, isTrue);
      expect(profile.updatedAt.isUtc, isTrue);

      expect(
        () => UserProfile.fromJson({
          'displayName': '   ',
          'createdAt': '2026-12-01T08:00:00Z',
          'updatedAt': '2026-12-02T09:30:00Z',
        }),
        throwsA(isA<MalformedResponseException>()),
      );
    });

    test('RegisterRequest serializes normal_user with exact password and redacts secrets', () {
      const req = RegisterRequest(
        email: '  customer@example.com  ',
        password: '  MySecret123  ',
        displayName: '  Kamal Perera  ',
        mobileNumber: ' 0771234567 ',
        acceptTerms: true,
        acceptPrivacy: false,
      );

      expect(req.toJson(), {
        'email': 'customer@example.com',
        'password': '  MySecret123  ',
        'displayName': 'Kamal Perera',
        'role': 'normal_user',
        'mobileNumber': '0771234567',
        'acceptTerms': true,
        'acceptPrivacy': false,
      });
      expect(req.toString(), isNot(contains('MySecret123')));
      expect(req.toString(), isNot(contains('customer@example.com')));
    });

    test('RegisterResponse and RegistrationMessageResponse parse valid payloads and reject malformed ones', () {
      final reg = RegisterResponse.fromJson({
        'userId': '22222222-2222-2222-2222-222222222222',
        'role': 'normal_user',
        'accountStatus': 'pending',
        'verificationRequired': true,
      });
      expect(reg.userId, '22222222-2222-2222-2222-222222222222');
      expect(reg.role, 'normal_user');
      expect(reg.accountStatus, 'pending');
      expect(reg.verificationRequired, isTrue);

      expect(
        () => RegisterResponse.fromJson({
          'userId': 'u-1',
          'role': 'normal_user',
          'accountStatus': 'pending',
          'verificationRequired': 'true',
        }),
        throwsA(isA<MalformedResponseException>()),
      );

      final msg = RegistrationMessageResponse.fromJson({
        'message': 'Email verified. You can now log in if your account is approved.',
      });
      expect(msg.message, contains('Email verified'));

      const ctx = RegistrationContext(
        userId: 'u-1',
        email: 'kamal@example.com',
        displayName: 'Kamal',
        mobileNumber: '+94771234567',
      );
      expect(ctx.maskedEmail, 'k***l@example.com');
    });
  });
}
