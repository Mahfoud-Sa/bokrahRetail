import 'package:bokrah_retailer/app/features/auth/data/datasources/auth_token_storage.dart';
import 'package:bokrah_retailer/app/features/auth/data/services/mock_auth_service.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/cubits/auth_state.dart';
import 'package:bokrah_retailer/app/features/store/data/models/store_entity.dart';
import 'package:bokrah_retailer/app/features/store/data/services/store_service.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_cubit.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_state.dart';
import 'package:bokrah_retailer/app/initialzation_dependencies.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Auth account isolation on logout & registration', () {
    late StoreService storeService;
    late StoreCubit storeCubit;
    late AuthTokenStorage tokenStorage;
    late MockAuthService authService;
    late AuthCubit authCubit;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      storeService = StoreService();
      storeCubit = StoreCubit(service: storeService);
      tokenStorage = SharedPrefsAuthTokenStorage(prefs: prefs);
      authService = MockAuthService(
        tokenStorage: tokenStorage,
        simulatedLatency: Duration.zero,
      );
      authCubit = AuthCubit(authService: authService);

      if (singelton.isRegistered<StoreService>()) {
        singelton.unregister<StoreService>();
      }
      if (singelton.isRegistered<StoreCubit>()) {
        singelton.unregister<StoreCubit>();
      }
      singelton.registerSingleton<StoreService>(storeService);
      singelton.registerSingleton<StoreCubit>(storeCubit);
    });

    tearDown(() async {
      await authCubit.close();
      await storeCubit.close();
      if (singelton.isRegistered<StoreCubit>()) {
        singelton.unregister<StoreCubit>();
      }
      if (singelton.isRegistered<StoreService>()) {
        singelton.unregister<StoreService>();
      }
    });

    test(
      'registering a new account does not inherit the previous account or store',
      () async {
        // Account 1 logs in and registers Store A
        final firstRegistered = await authCubit.register(
          name: 'First Owner',
          email: 'first@bokrah.app',
          phoneNumber: '+967771111111',
          password: 'password123',
          birthDate: DateTime(1992, 1, 1),
        );
        expect(firstRegistered, isTrue);
        expect(authCubit.state.userName, 'First Owner');

        await storeCubit.markStoreRegistered(
          StoreEntity.defaultStore().copyWith(
            id: '42',
            nameAr: 'متجر الحساب الأول',
            nameEn: 'First Account Store',
            taxNumber: 'TAX-FIRST-42',
          ),
          authCubit.state.userId,
        );
        expect((storeCubit.state as StoreLoaded).hasStore, isTrue);
        expect((storeCubit.state as StoreLoaded).activeStoreId, 42);

        // Log out Account 1
        await authCubit.logout();
        expect(authCubit.state.status, AuthStatus.idle);
        expect(await tokenStorage.getSession(), isNull);
        expect(storeCubit.state, isA<StoreInitial>());
        expect(await storeService.getActiveStoreId(), isNull);

        // Register Account 2
        final secondRegistered = await authCubit.register(
          name: 'Second Owner',
          email: 'second@bokrah.app',
          phoneNumber: '+967772222222',
          password: 'password456',
          birthDate: DateTime(1995, 5, 5),
        );
        expect(secondRegistered, isTrue);

        // Auth state must belong strictly to Account 2
        expect(authCubit.state.status, AuthStatus.authenticated);
        expect(authCubit.state.userName, 'Second Owner');
        expect(authCubit.state.email, 'second@bokrah.app');

        final savedSession = await tokenStorage.getSession();
        expect(savedSession, isNotNull);
        expect(savedSession!.name, 'Second Owner');
        expect(savedSession.email, 'second@bokrah.app');

        // Store state must NOT inherit Account 1's store
        final secondStoreState = storeCubit.state as StoreLoaded;
        expect(secondStoreState.hasStore, isFalse);
        expect(secondStoreState.activeStoreId, isNull);
        expect(secondStoreState.accessibleStores, isEmpty);
        expect(secondStoreState.store.taxNumber, isNot('TAX-FIRST-42'));
      },
    );
  });
}
