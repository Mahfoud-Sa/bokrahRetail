import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/config/routes.dart';
import 'package:bokrah_retailer/app/features/auth/data/datasources/auth_token_storage.dart';
import 'package:bokrah_retailer/app/features/auth/data/models/auth_session_model.dart';
import 'package:bokrah_retailer/app/features/auth/data/models/country_code_model.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/cubits/auth_state.dart';
import 'package:bokrah_retailer/app/features/store/data/models/store_dto.dart';
import 'package:bokrah_retailer/app/features/store/data/models/store_entity.dart';
import 'package:bokrah_retailer/app/features/store/data/services/store_api_service.dart';
import 'package:bokrah_retailer/app/features/store/data/services/store_service.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/create_store_cubit.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_cubit.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_state.dart';
import 'package:bokrah_retailer/app/features/store/presentation/pages/create_store_page.dart';

AuthState _authState({
  required AuthStatus status,
  List<String> roles = const ['Store'],
}) {
  return AuthState(
    selectedCountry: CountryCodeModel.supportedCountries.first,
    status: status,
    roles: roles,
  );
}

StoreLoaded _storeState({required bool hasStore}) {
  return StoreLoaded(
    store: StoreEntity.defaultStore(),
    hasStore: hasStore,
  );
}

AuthSessionModel _session({
  required String userId,
  required String email,
  String phoneNumber = '+967770000000',
  List<String> roles = const ['Store'],
}) {
  return AuthSessionModel(
    accessToken: 'test-token',
    refreshToken: 'test-refresh',
    userId: userId,
    phoneNumber: phoneNumber,
    email: email,
    roles: roles,
    expiresAt: DateTime(2030, 1, 1),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AppRoutes.evaluateRedirect — Optional Store Onboarding', () {
    test('authenticated user without store on "/" lands on dashboard (not forced to onboarding)', () {
      final result = AppRoutes.evaluateRedirect(
        path: '/',
        authState: _authState(status: AuthStatus.authenticated, roles: ['Store']),
        storeState: _storeState(hasStore: false),
      );
      expect(result, '/store/dashboard');
    });

    test('authenticated user without store leaving /login or /register lands on dashboard', () {
      for (final path in ['/login', '/register']) {
        final result = AppRoutes.evaluateRedirect(
          path: path,
          authState: _authState(status: AuthStatus.authenticated, roles: ['Store']),
          storeState: _storeState(hasStore: false),
        );
        expect(result, '/store/dashboard');
      }
    });

    test('/create-store and /store/create allow authenticated user without store', () {
      for (final path in ['/create-store', '/store/create']) {
        final result = AppRoutes.evaluateRedirect(
          path: path,
          authState: _authState(status: AuthStatus.authenticated),
          storeState: _storeState(hasStore: false),
        );
        expect(result, isNull);
      }
    });

    test('/create-store redirects guest to /login with returnRoute', () {
      final result = AppRoutes.evaluateRedirect(
        path: '/create-store',
        authState: _authState(status: AuthStatus.guest),
        storeState: _storeState(hasStore: false),
      );
      expect(result, '/login?returnRoute=%2Fcreate-store');
    });

    test('/create-store redirects operator who already has a store (single-store invariant)', () {
      final result = AppRoutes.evaluateRedirect(
        path: '/create-store',
        authState: _authState(status: AuthStatus.authenticated, roles: ['Store']),
        storeState: _storeState(hasStore: true),
      );
      expect(result, '/store/dashboard');
    });

    test('/store-info is accessible to authenticated operator with a store', () {
      final result = AppRoutes.evaluateRedirect(
        path: '/store-info',
        authState: _authState(status: AuthStatus.authenticated, roles: ['Store']),
        storeState: _storeState(hasStore: true),
      );
      expect(result, isNull);
    });

    test('/store-info redirects guest to /login with returnRoute', () {
      final result = AppRoutes.evaluateRedirect(
        path: '/store-info',
        authState: _authState(status: AuthStatus.guest),
        storeState: _storeState(hasStore: false),
      );
      expect(result, '/login?returnRoute=%2Fstore-info');
    });
  });

  group('StoreService & StoreCubit — hasStore integrity', () {
    test('hasRegisteredStore does not leak global flag to another user', () async {
      final service = StoreService();
      await service.setHasRegisteredStore(true, 'owner1@example.com');

      expect(await service.hasRegisteredStore('owner1@example.com'), isTrue);
      expect(await service.hasRegisteredStore('newuser@example.com'), isFalse);
    });

    test('loadMyStores keeps hasStore false when API returns empty list', () async {
      final tokenStorage = InMemoryAuthTokenStorage();
      await tokenStorage.saveSession(
        _session(userId: '42', email: 'fresh@example.com'),
      );
      final service = StoreService();
      final api = MockStoreApiService(
        tokenStorage: tokenStorage,
        storeService: service,
        simulatedLatency: Duration.zero,
      )..seedStores(const []);

      final cubit = StoreCubit(service: service, apiService: api);
      await cubit.loadMyStores();

      expect(cubit.state, isA<StoreLoaded>());
      final loaded = cubit.state as StoreLoaded;
      expect(loaded.hasStore, isFalse);
      expect(loaded.accessibleStores, isEmpty);
      await cubit.close();
    });

    test('loadMyStores sets hasStore true when API returns stores', () async {
      final tokenStorage = InMemoryAuthTokenStorage();
      await tokenStorage.saveSession(
        _session(userId: '10', email: 'owner@example.com'),
      );
      final service = StoreService();
      final api = MockStoreApiService(
        tokenStorage: tokenStorage,
        storeService: service,
        simulatedLatency: Duration.zero,
      );

      final cubit = StoreCubit(service: service, apiService: api);
      await cubit.loadMyStores();

      expect(cubit.state, isA<StoreLoaded>());
      final loaded = cubit.state as StoreLoaded;
      expect(loaded.hasStore, isTrue);
      expect(loaded.accessibleStores, isNotEmpty);
      await cubit.close();
    });

    test('CreateStoreCubit.submit updates StoreCubit via markStoreRegistered', () async {
      final tokenStorage = InMemoryAuthTokenStorage();
      await tokenStorage.saveSession(
        _session(userId: '77', email: 'newowner@example.com'),
      );
      final service = StoreService();
      final api = MockStoreApiService(
        tokenStorage: tokenStorage,
        storeService: service,
        simulatedLatency: Duration.zero,
      )..seedStores(const []);

      final storeCubit = StoreCubit(service: service, apiService: api);
      await storeCubit.loadStore('77');

      final createCubit = CreateStoreCubit(
        apiService: api,
        storeCubit: storeCubit,
      );

      final ok = await createCubit.submit(
        const CreateStoreRequest(
          name: 'My Retail Shop',
          nameEn: 'My Retail Shop',
          currencyCode: 'YER',
        ),
      );

      expect(ok, isTrue);
      expect(storeCubit.state, isA<StoreLoaded>());
      final loaded = storeCubit.state as StoreLoaded;
      expect(loaded.hasStore, isTrue);
      expect(loaded.activeStoreId, isNotNull);
      expect(loaded.accessibleStores.any((s) => s.nameEn == 'My Retail Shop'), isTrue);

      await createCubit.close();
      await storeCubit.close();
    });
  });

  group('CreateStorePage widget — Optional Skip Flow', () {
    testWidgets('shows optional notice and allows skipping to /home without creating store', (tester) async {
      final tokenStorage = InMemoryAuthTokenStorage();
      await tokenStorage.saveSession(
        _session(userId: '88', email: 'skip@example.com'),
      );
      final service = StoreService();
      final api = MockStoreApiService(
        tokenStorage: tokenStorage,
        storeService: service,
        simulatedLatency: Duration.zero,
      )..seedStores(const []);
      final storeCubit = StoreCubit(service: service, apiService: api);
      await storeCubit.loadStore('88');

      final router = GoRouter(
        initialLocation: '/create-store',
        routes: [
          GoRoute(
            path: '/create-store',
            builder: (context, state) => CreateStorePage(apiService: api),
          ),
          GoRoute(
            path: '/home',
            builder: (context, state) => const Scaffold(
              body: Text('HOME_LANDING'),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        BlocProvider<StoreCubit>.value(
          value: storeCubit,
          child: MaterialApp.router(
            locale: const Locale('en'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('ar'), Locale('en')],
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('create_store_optional_notice')), findsOneWidget);
      expect(find.byKey(const ValueKey('create_store_skip_button')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('create_store_skip_button')));
      await tester.pumpAndSettle();

      expect(find.text('HOME_LANDING'), findsOneWidget);
      expect((storeCubit.state as StoreLoaded).hasStore, isFalse);

      router.dispose();
      await storeCubit.close();
    });
  });
}
