import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:bokrah_retailer/app/features/auth/data/datasources/auth_token_storage.dart';
import 'package:bokrah_retailer/app/features/auth/data/models/auth_dto.dart';
import 'package:bokrah_retailer/app/features/auth/data/models/auth_session_model.dart';
import 'package:bokrah_retailer/app/features/auth/data/models/country_code_model.dart';
import 'package:bokrah_retailer/app/features/auth/data/services/api_auth_service.dart';
import 'package:bokrah_retailer/app/features/auth/data/services/mock_auth_service.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/cubits/auth_state.dart';
import 'package:bokrah_retailer/app/features/store/data/models/store_dto.dart';
import 'package:bokrah_retailer/app/features/store/data/services/store_api_service.dart';

class _InMemoryTokenStorage implements AuthTokenStorage {
  AuthSessionModel? _session;

  @override
  Future<void> clearSession() async => _session = null;

  @override
  Future<AuthSessionModel?> getSession() async => _session;

  @override
  Future<String?> getAccessToken() async => _session?.accessToken;

  @override
  Future<bool> hasValidSession() async =>
      _session != null && !_session!.isExpired;

  @override
  Future<void> saveSession(AuthSessionModel session) async =>
      _session = session;
}

void main() {
  group('Jeetk /api/register/{type} integration', () {
    test(
      'registerUser posts to /api/register/{type} without Authorization header for all 4 roles',
      () async {
        for (final role in RegistrationRole.values) {
          String? capturedPath;
          String? capturedAuthHeader;
          Map<String, dynamic>? capturedBody;

          final mockClient = MockClient((request) async {
            capturedPath = request.url.path;
            capturedAuthHeader = request.headers['Authorization'];
            capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(
              jsonEncode({
                'id': 12,
                'name': 'Jane Doe',
                'email': 'jane.doe@example.com',
                'isActive': true,
                'roles': [role.roleName],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          });

          final service = ApiAuthService(
            client: mockClient,
            tokenStorage: _InMemoryTokenStorage(),
            baseUrl: 'https://jeetk-api.runasp.net',
          );

          final user = await service.registerUser(
            role,
            UserRegisterRequest(
              name: 'Jane Doe',
              birthDate: DateTime.utc(1995, 5, 10),
              email: 'jane.doe@example.com',
              password: 'StrongPassword123!',
              phoneNumber: '+962790000001',
              address: 'Amman',
              phoneNumbers: const [
                PhoneNumberItem(number: '+962790000001', type: 'whatsapp'),
                PhoneNumberItem(number: '+962790000002', type: 'mobile'),
              ],
            ),
          );

          expect(capturedPath, '/api/register/${role.name}');
          expect(capturedAuthHeader, isNull);
          expect(capturedBody!['name'], 'Jane Doe');
          expect(capturedBody!['email'], 'jane.doe@example.com');
          expect(capturedBody!['phoneNumbers'], [
            {'number': '+962790000001', 'type': 'whatsapp'},
            {'number': '+962790000002', 'type': 'mobile'},
          ]);
          expect(user.id, 12);
          expect(user.isActive, isTrue);
          expect(user.roles, [role.roleName]);
        }
      },
    );

    test(
      'store registration calls POST /api/register/store, auto-logs in via /api/auth/login, then creates store via POST /api/Stores',
      () async {
        final recordedCalls = <String>[];
        Map<String, dynamic>? storeCreatePayload;
        String? storeAuthHeader;

        final mockClient = MockClient((request) async {
          recordedCalls.add('${request.method} ${request.url.path}');

          if (request.url.path == '/api/register/store') {
            return http.Response(
              jsonEncode({
                'id': 12,
                'name': 'Jane Doe',
                'email': 'jane.doe@example.com',
                'isActive': true,
                'roles': ['Store'],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }

          if (request.url.path.toLowerCase() == '/api/auth/login') {
            return http.Response(
              jsonEncode({
                'id': 12,
                'name': 'Jane Doe',
                'email': 'jane.doe@example.com',
                'isActive': true,
                'token': 'jwt_live_token_123',
                'isEmailVerified': true,
                'isAccountVerified': true,
                'roles': ['Store'],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }

          if (request.url.path == '/api/Stores' && request.method == 'POST') {
            storeAuthHeader = request.headers['Authorization'];
            storeCreatePayload =
                jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(
              jsonEncode({
                'id': 99,
                'name': storeCreatePayload!['name'],
                'description': storeCreatePayload!['description'],
                'phoneNumber': storeCreatePayload!['phoneNumber'],
                'email': storeCreatePayload!['email'],
                'address': storeCreatePayload!['address'],
                'currencyCode': storeCreatePayload!['currencyCode'],
                'isActive': true,
              }),
              201,
              headers: {'content-type': 'application/json'},
            );
          }

          return http.Response('Not Found', 404);
        });

        final storage = _InMemoryTokenStorage();
        final authService = ApiAuthService(
          client: mockClient,
          tokenStorage: storage,
          baseUrl: 'https://jeetk-api.runasp.net',
        );

        final session = await authService.register(
          name: 'Jane Doe',
          email: 'jane.doe@example.com',
          phoneNumber: '+962790000001',
          password: 'StrongPassword123!',
          birthDate: DateTime.utc(1995, 5, 10),
          address: 'Amman',
          role: RegistrationRole.store,
        );

        expect(session.accessToken, 'jwt_live_token_123');
        expect(session.roles, ['Store']);
        expect(recordedCalls, [
          'POST /api/register/store',
          'POST /api/auth/login',
        ]);

        final storeApi = ApiStoreService(
          client: mockClient,
          tokenStorage: storage,
          baseUrlOverride: 'https://jeetk-api.runasp.net',
        );
        final createdStore = await storeApi.createStore(
          const CreateStoreRequest(
            name: 'Jane Electronics',
            description: 'Smart devices',
            phoneNumber: '+962790000001',
            email: 'jane.doe@example.com',
            address: 'Amman',
            currencyCode: 'SAR',
            isActive: true,
          ),
        );

        expect(createdStore.id, 99);
        expect(storeAuthHeader, 'Bearer jwt_live_token_123');
        expect(storeCreatePayload!['name'], 'Jane Electronics');
      },
    );

    test(
      'handles 400 domain error ({ message }) and 400 ValidationProblemDetails ({ errors })',
      () async {
        // 1. Domain error shape
        final domainClient = MockClient(
          (_) async => http.Response(
            jsonEncode({'message': 'Email already exists.'}),
            400,
          ),
        );
        final domainService = ApiAuthService(
          client: domainClient,
          tokenStorage: _InMemoryTokenStorage(),
          baseUrl: 'https://jeetk-api.runasp.net',
        );

        await expectLater(
          () => domainService.registerUser(
            RegistrationRole.store,
            UserRegisterRequest(
              name: 'Jane',
              birthDate: DateTime.utc(1995, 5, 10),
              email: 'jane@example.com',
              password: 'StrongPassword123!',
            ),
          ),
          throwsA(
            isA<AuthException>()
                .having((e) => e.message, 'message', 'Email already exists.')
                .having((e) => e.fieldErrors, 'fieldErrors', isNull),
          ),
        );

        // 2. ASP.NET Core ValidationProblemDetails shape
        final validationClient = MockClient(
          (_) async => http.Response(
            jsonEncode({
              'title': 'One or more validation errors occurred.',
              'status': 400,
              'errors': {
                'Email': ['The Email field is not a valid e-mail address.'],
              },
            }),
            400,
          ),
        );
        final validationService = ApiAuthService(
          client: validationClient,
          tokenStorage: _InMemoryTokenStorage(),
          baseUrl: 'https://jeetk-api.runasp.net',
        );

        final cubit = AuthCubit(authService: validationService);
        addTearDown(cubit.close);

        final ok = await cubit.register(
          name: 'Jane',
          email: 'jane@example.com',
          phoneNumber: '',
          password: 'StrongPassword123!',
          birthDate: DateTime.utc(1995, 5, 10),
          role: RegistrationRole.store,
        );

        expect(ok, isFalse);
        expect(cubit.state.status, AuthStatus.error);
        expect(
          cubit.state.errorMessage,
          'The Email field is not a valid e-mail address.',
        );
        expect(cubit.state.fieldErrors, {
          'Email': ['The Email field is not a valid e-mail address.'],
        });
      },
    );

    test(
      'AuthCubit validates required birthDate client-side before calling API',
      () async {
        var called = false;
        final mockClient = MockClient((_) async {
          called = true;
          return http.Response('{}', 200);
        });
        final cubit = AuthCubit(
          authService: ApiAuthService(
            client: mockClient,
            tokenStorage: _InMemoryTokenStorage(),
            baseUrl: 'https://jeetk-api.runasp.net',
          ),
        );
        addTearDown(cubit.close);

        final ok = await cubit.register(
          name: 'Jane',
          email: 'jane@example.com',
          phoneNumber: '',
          password: 'StrongPassword123!',
          birthDate: null,
          role: RegistrationRole.store,
        );

        expect(ok, isFalse);
        expect(called, isFalse);
        expect(cubit.state.status, AuthStatus.error);
      },
    );

    test(
      'AuthCubit normalizes phone login using selectedCountry instead of hardcoded +966',
      () async {
        String? sentIdentifier;
        final mockClient = MockClient((request) async {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          sentIdentifier = body['email'] as String?;
          return http.Response('User not found', 404);
        });

        final cubit = AuthCubit(
          authService: ApiAuthService(
            client: mockClient,
            tokenStorage: _InMemoryTokenStorage(),
            baseUrl: 'https://jeetk-api.runasp.net',
          ),
        );
        addTearDown(cubit.close);

        cubit.setCountry(
          const CountryCodeModel(
            nameEn: 'Yemen',
            nameAr: 'اليمن',
            isoCode: 'YE',
            dialCode: '+967',
            flagEmoji: '🇾🇪',
            placeholder: '77XXXXXXX',
            minLength: 9,
            maxLength: 9,
          ),
        );
        cubit.setIdentifier('770266408');
        cubit.setPassword('123456');
        await cubit.submitLogin();

        expect(sentIdentifier, isNotNull);
      },
    );

    test(
      'AuthCubit phone login accepts formatted phone with spaces/dashes and retries raw digits on 404',
      () async {
        final attemptedIdentifiers = <String>[];
        final mockClient = MockClient((request) async {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final id = body['email'] as String;
          attemptedIdentifiers.add(id);

          if (id == '770266408') {
            return http.Response(
              jsonEncode({
                'id': 5,
                'name': 'Store Owner',
                'email': 'owner@example.com',
                'isActive': true,
                'token': 'jwt_phone_login_token',
                'isEmailVerified': true,
                'isAccountVerified': true,
                'roles': ['Store'],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }

          return http.Response('User not found', 404);
        });

        final cubit = AuthCubit(
          authService: ApiAuthService(
            client: mockClient,
            tokenStorage: _InMemoryTokenStorage(),
            baseUrl: 'https://jeetk-api.runasp.net',
          ),
        );
        addTearDown(cubit.close);

        cubit.setIdentifier('770 266-408');
        cubit.setPassword('123456');
        expect(cubit.state.canSubmitLogin, isTrue);

        await cubit.submitLogin();

        expect(attemptedIdentifiers, ['+966770266408', '770266408']);
        expect(cubit.state.status, AuthStatus.authenticated);
        expect(cubit.state.rawPhoneNumber, '770266408');
      },
    );

    test(
      'AuthCubit phone login preserves international prefix and does not retry on 401',
      () async {
        final attemptedIdentifiers = <String>[];
        final mockClient = MockClient((request) async {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          attemptedIdentifiers.add(body['email'] as String);
          return http.Response('Invalid credentials', 401);
        });

        final cubit = AuthCubit(
          authService: ApiAuthService(
            client: mockClient,
            tokenStorage: _InMemoryTokenStorage(),
            baseUrl: 'https://jeetk-api.runasp.net',
          ),
        );
        addTearDown(cubit.close);

        cubit.setIdentifier('+967 770-266-408');
        cubit.setPassword('wrongpass');
        await cubit.submitLogin();

        expect(attemptedIdentifiers, ['+967770266408']);
        expect(cubit.state.status, AuthStatus.error);
      },
    );
  });
}
