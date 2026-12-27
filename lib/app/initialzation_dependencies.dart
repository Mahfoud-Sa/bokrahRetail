import 'package:bokrah_retailer/app/core/database/app_database.dart';
import 'package:bokrah_retailer/app/core/network/authenticated_http_client.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Auth Feature Dependencies
import 'features/auth/data/datasources/auth_token_storage.dart';
import 'features/auth/data/services/api_auth_service.dart';
import 'features/auth/data/services/auth_service.dart';
import 'features/auth/data/services/mock_auth_service.dart';
import 'features/auth/presentation/cubits/auth_cubit.dart';

// Auto-Update Feature Dependencies
import 'features/autoUpdate/data/datasources/github_release_datasource.dart';
import 'features/autoUpdate/data/datasources/update_preferences_datasource.dart';
import 'features/autoUpdate/data/repositories/app_update_repository_impl.dart';
import 'features/autoUpdate/domain/repositories/app_update_repository.dart';
import 'features/autoUpdate/presentation/cubits/app_update_cubit.dart';

// Settings & Custom App Icon Dependencies
import 'features/settings/data/services/desktop_icon_host.dart';
import 'features/settings/presentation/cubits/app_icon_cubit.dart';

// App Onboarding Feature Dependencies
import 'features/onboarding/onboarding.dart';

// Document Designer & Template Management Dependencies
import 'features/document_designer/data/datasources/document_template_local_datasource.dart';
import 'features/document_designer/data/datasources/workstation_printer_local_datasource.dart';
import 'features/document_designer/data/repositories/document_template_repository_impl.dart';
import 'features/document_designer/data/repositories/workstation_printer_repository_impl.dart';
import 'features/document_designer/data/services/pdf_document_renderer.dart';
import 'features/document_designer/data/services/windows_print_service.dart';
import 'features/document_designer/domain/repositories/document_template_repository.dart';
import 'features/document_designer/domain/repositories/workstation_printer_repository.dart';
import 'features/document_designer/domain/services/document_resolution_service.dart';
import 'features/document_designer/presentation/cubits/document_designer_cubit.dart';

// Users, Roles & Session Dependencies
import 'features/users/data/services/profile_service.dart';
import 'features/users/data/services/roles_service.dart';
import 'features/users/data/services/users_service.dart';
import 'features/users/data/services/working_days_service.dart';
import 'features/users/presentation/cubits/roles_cubit.dart';
import 'features/users/presentation/cubits/session_cubit.dart';

// Store Feature Dependencies
import 'features/store/data/services/store_api_service.dart';
import 'features/store/data/services/store_service.dart';
import 'features/store/presentation/cubits/store_cubit.dart';
import 'features/store/presentation/cubits/store_rbac_cubit.dart';
import 'features/companies/data/datasources/companies_drift_datasource.dart';
import 'features/companies/data/datasources/companies_local_datasource.dart';
import 'features/companies/data/services/companies_service.dart';
import 'features/companies/data/repositories/companies_repository_impl.dart';
import 'features/companies/domain/repositories/companies_repository.dart';
import 'features/companies/domain/usecases/company_usecases.dart';
import 'features/companies/presentation/bloc/companies_cubit.dart';
import 'features/categories/data/datasources/categories_local_datasource.dart';
import 'features/categories/data/services/categories_service.dart';
import 'features/categories/data/repositories/categories_repository_impl.dart';
import 'features/categories/domain/repositories/categories_repository.dart';
import 'features/categories/domain/usecases/category_usecases.dart';
import 'features/categories/presentation/bloc/categories_cubit.dart';
import 'features/departments/data/datasources/departments_drift_datasource.dart';
import 'features/departments/data/datasources/departments_local_datasource.dart';
import 'features/departments/data/repositories/departments_repository_impl.dart';
import 'features/departments/data/services/departments_service.dart';
import 'features/departments/domain/repositories/departments_repository.dart';
import 'features/items/data/services/item_ai_autofill_service.dart';
import 'features/items/data/services/items_service.dart';
import 'features/sync/data/datasources/catalog_sync_remote_datasource.dart';
import 'features/sync/data/datasources/sync_outbox_drift_datasource.dart';
import 'features/sync/data/datasources/sync_outbox_local_datasource.dart';
import 'features/sync/data/services/catalog_local_cache_store.dart';
import 'features/sync/data/services/local_backup_service.dart';
import 'features/sync/data/services/sync_engine.dart';
import 'features/sync/domain/repositories/sync_repository.dart';
import 'features/sync/presentation/cubits/sync_cubit.dart';
import 'features/units/data/datasources/unit_local_datasource.dart';
import 'features/units/data/repositories/unit_repository_impl.dart';
import 'features/units/domain/repositories/unit_repository.dart';
import 'features/units/domain/usecases/unit_usecases.dart';
import 'features/units/presentation/cubits/unit_cubit.dart';
import 'features/warehouses/data/datasources/warehouse_local_datasource.dart';
import 'features/warehouses/data/repositories/warehouse_repository_impl.dart';
import 'features/warehouses/domain/repositories/warehouse_repository.dart';
import 'features/warehouses/domain/usecases/warehouse_usecases.dart';
import 'features/warehouses/presentation/cubits/warehouse_cubit.dart';
import 'features/sales/data/datasources/sales_local_datasource.dart';
import 'features/sales/data/repositories/sales_repository_impl.dart';
import 'features/sales/domain/repositories/sales_repository.dart';
import 'features/sales/domain/usecases/sale_usecases.dart';
import 'features/sales/presentation/cubits/pos_cubit.dart';
import 'features/sales/presentation/cubits/sales_history_cubit.dart';
import 'features/purchases/data/datasources/purchase_invoices_local_datasource.dart';
import 'features/purchases/data/repositories/purchase_invoices_repository_impl.dart';
import 'features/purchases/domain/repositories/purchase_invoices_repository.dart';
import 'features/purchases/domain/usecases/purchase_invoice_usecases.dart';
import 'features/purchases/presentation/cubits/purchase_invoices_cubit.dart';
import 'features/currencies/data/datasources/currency_local_datasource.dart';
import 'features/currencies/data/repositories/currency_repository_impl.dart';
import 'features/currencies/domain/repositories/currency_repository.dart';
import 'features/currencies/domain/usecases/currency_usecases.dart';
import 'features/currencies/presentation/cubits/currency_cubit.dart';
import 'features/suppliers/data/datasources/suppliers_local_datasource.dart';
import 'features/suppliers/data/repositories/suppliers_repository_impl.dart';
import 'features/suppliers/domain/repositories/suppliers_repository.dart';
import 'features/suppliers/domain/usecases/supplier_usecases.dart';
import 'features/suppliers/presentation/cubits/suppliers_cubit.dart';
import 'features/chart_of_accounts/data/datasources/chart_of_accounts_local_datasource.dart';
import 'features/chart_of_accounts/data/repositories/chart_of_accounts_repository_impl.dart';
import 'features/chart_of_accounts/domain/repositories/chart_of_accounts_repository.dart';
import 'features/chart_of_accounts/domain/usecases/chart_of_accounts_usecases.dart';
import 'features/chart_of_accounts/presentation/cubits/chart_of_accounts_cubit.dart';

/// Global service locator instance (GetIt).
///
/// Provides single-point access to registered repositories, data sources,
/// services, and BLoC/Cubit state holders throughout the app.
final singelton = GetIt.instance;

/// Registers and initializes all core dependencies for the application.
///
/// This includes local storage, API/mock services, repositories, and cubits.
/// Called during app startup before launching the widget tree.
Future<void> initializationDependencies() async {
  // Shared Preferences: persistent key-value storage for settings, tokens & cache
  final prefs = await SharedPreferences.getInstance();

  // ---------------------------------------------------------------------------
  // 1. Authentication Layer
  // ---------------------------------------------------------------------------
  if (!singelton.isRegistered<AuthTokenStorage>()) {
    // Token persistence storage backed by SharedPreferences
    final storage = SharedPrefsAuthTokenStorage(prefs: prefs);
    singelton.registerSingleton<AuthTokenStorage>(storage);

    // Use real API auth service by default (opt into mock via --dart-define=USE_MOCK_AUTH=true)
    const useMock = bool.fromEnvironment('USE_MOCK_AUTH', defaultValue: false);
    final authService = useMock
        ? MockAuthService(tokenStorage: storage)
        : ApiAuthService(tokenStorage: storage);
    singelton.registerSingleton<AuthService>(authService);
  }

  // ---------------------------------------------------------------------------
  // 2. Application Auto-Update
  // ---------------------------------------------------------------------------
  if (!singelton.isRegistered<AppUpdateRepository>()) {
    // Data source for checking GitHub release tags and download URLs
    final releaseDatasource = HttpGithubReleaseDatasource();

    // Data source for storing update check timestamps and user preferences
    final prefsDatasource = SharedPrefsUpdatePreferencesDatasource(
      prefs: prefs,
    );

    final repository = AppUpdateRepositoryImpl(
      releaseDatasource: releaseDatasource,
      preferencesDatasource: prefsDatasource,
    );
    singelton.registerSingleton<AppUpdateRepository>(repository);

    // Cubit for managing update check, download, and prompt states
    singelton.registerLazySingleton<AppUpdateCubit>(
      () => AppUpdateCubit(repository: repository),
    );
  }

  // ---------------------------------------------------------------------------
  // 3. User & Session Management
  // ---------------------------------------------------------------------------
  if (!singelton.isRegistered<UsersService>()) {
    final usersService = UsersService();
    singelton.registerSingleton<UsersService>(usersService);

    // Cubit to maintain current active user profile and session state
    singelton.registerLazySingleton<SessionCubit>(
      () => SessionCubit(usersService: usersService),
    );
  }

  if (!singelton.isRegistered<ProfileService>()) {
    final storage = singelton<AuthTokenStorage>();
    singelton.registerSingleton<ProfileService>(
      ApiProfileService(tokenStorage: storage),
    );
  }

  if (!singelton.isRegistered<RolesService>()) {
    final storage = singelton<AuthTokenStorage>();
    final rolesService = ApiRolesService(tokenStorage: storage);
    singelton.registerSingleton<RolesService>(rolesService);

    singelton.registerLazySingleton<RolesCubit>(
      () => RolesCubit(rolesService: rolesService)..loadRolesAndPermissions(),
    );
  }

  if (!singelton.isRegistered<WorkingDaysService>()) {
    final storage = singelton<AuthTokenStorage>();
    singelton.registerSingleton<WorkingDaysService>(
      ApiWorkingDaysService(tokenStorage: storage),
    );
  }

  // ---------------------------------------------------------------------------
  // 4. Store Feature (Local and Remote Services)
  // ---------------------------------------------------------------------------
  if (!singelton.isRegistered<StoreService>()) {
    final storeService = StoreService();
    singelton.registerSingleton<StoreService>(storeService);
  }

  if (!singelton.isRegistered<StoreApiService>()) {
    const useMock = bool.fromEnvironment('USE_MOCK_AUTH', defaultValue: false);
    final storage = singelton<AuthTokenStorage>();
    final storeService = singelton<StoreService>();

    // Provides store API integration, using mock data or backend service
    final apiService = useMock
        ? MockStoreApiService(tokenStorage: storage, storeService: storeService)
        : ApiStoreService(tokenStorage: storage, storeService: storeService);
    singelton.registerSingleton<StoreApiService>(apiService);
  }

  // ---------------------------------------------------------------------------
  // 5. Store State Management
  // ---------------------------------------------------------------------------
  if (!singelton.isRegistered<StoreRbacCubit>()) {
    final api = singelton<StoreApiService>();
    singelton.registerLazySingleton<StoreRbacCubit>(
      () => StoreRbacCubit(apiService: api),
    );
  }

  if (!singelton.isRegistered<StoreCubit>()) {
    final service = singelton<StoreService>();
    final api = singelton.isRegistered<StoreApiService>()
        ? singelton<StoreApiService>()
        : null;
    final rbac = singelton.isRegistered<StoreRbacCubit>()
        ? singelton<StoreRbacCubit>()
        : null;

    singelton.registerLazySingleton<StoreCubit>(
      () => StoreCubit(service: service, apiService: api, rbacCubit: rbac),
    );
  }

  // ---------------------------------------------------------------------------
  // 6. Auth Cubit & Startup Auth Verification
  // ---------------------------------------------------------------------------
  if (!singelton.isRegistered<AuthCubit>()) {
    final authCubit = AuthCubit(authService: singelton<AuthService>());
    singelton.registerSingleton<AuthCubit>(authCubit);

    // Eagerly verify if a previously saved session/token is still valid
    await authCubit.checkAuthStatus();
  }

  // ---------------------------------------------------------------------------
  // 7. Local Drift Database, Companies & Brands
  // ---------------------------------------------------------------------------
  if (!singelton.isRegistered<AppDatabase>()) {
    singelton.registerSingleton<AppDatabase>(AppDatabase.open());
  }

  if (!singelton.isRegistered<CompaniesLocalDataSource>()) {
    singelton.registerSingleton<CompaniesLocalDataSource>(
      CompaniesDriftDataSource(
        database: singelton<AppDatabase>(),
        prefs: prefs,
      ),
    );
  }

  if (!singelton.isRegistered<CompaniesRepository>()) {
    singelton.registerSingleton<CompaniesRepository>(
      CompaniesRepositoryImpl(
        localDataSource: singelton<CompaniesLocalDataSource>(),
      ),
    );
  }

  if (!singelton.isRegistered<CompaniesService>()) {
    singelton.registerSingleton<CompaniesService>(
      CompaniesService(repository: singelton<CompaniesRepository>()),
    );
  }

  if (!singelton.isRegistered<ItemsService>()) {
    singelton.registerSingleton<ItemsService>(ItemsService());
  }

  if (!singelton.isRegistered<CompaniesCubit>()) {
    singelton.registerFactory<CompaniesCubit>(
      () => CompaniesCubit(
        getAllCompanies: GetAllCompaniesUseCase(
          singelton<CompaniesRepository>(),
        ),
        getCompanyById: GetCompanyByIdUseCase(singelton<CompaniesRepository>()),
        saveCompany: SaveCompanyUseCase(singelton<CompaniesRepository>()),
        updateCompany: UpdateCompanyUseCase(singelton<CompaniesRepository>()),
        deleteCompany: DeleteCompanyUseCase(singelton<CompaniesRepository>()),
        itemsService: singelton<ItemsService>(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Categories Feature Dependencies
  // ---------------------------------------------------------------------------
  if (!singelton.isRegistered<CategoriesLocalDataSource>()) {
    singelton.registerSingleton<CategoriesLocalDataSource>(
      CategoriesLocalDataSourceImpl(prefs: prefs),
    );
  }

  if (!singelton.isRegistered<CategoriesRepository>()) {
    singelton.registerSingleton<CategoriesRepository>(
      CategoriesRepositoryImpl(
        localDataSource: singelton<CategoriesLocalDataSource>(),
      ),
    );
  }

  if (!singelton.isRegistered<CategoriesService>()) {
    singelton.registerSingleton<CategoriesService>(
      CategoriesService(repository: singelton<CategoriesRepository>()),
    );
  }

  if (!singelton.isRegistered<CategoriesCubit>()) {
    singelton.registerFactory<CategoriesCubit>(
      () => CategoriesCubit(
        getAllCategories: GetAllCategoriesUseCase(
          singelton<CategoriesRepository>(),
        ),
        getCategoryById: GetCategoryByIdUseCase(
          singelton<CategoriesRepository>(),
        ),
        saveCategory: SaveCategoryUseCase(singelton<CategoriesRepository>()),
        updateCategory: UpdateCategoryUseCase(
          singelton<CategoriesRepository>(),
        ),
        deleteCategory: DeleteCategoryUseCase(
          singelton<CategoriesRepository>(),
        ),
        repository: singelton<CategoriesRepository>(),
        itemsService: singelton<ItemsService>(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Departments Feature Dependencies (Drift / SQLite)
  // ---------------------------------------------------------------------------
  if (!singelton.isRegistered<DepartmentsLocalDataSource>()) {
    singelton.registerSingleton<DepartmentsLocalDataSource>(
      DepartmentsDriftDataSource(
        database: singelton<AppDatabase>(),
        prefs: prefs,
      ),
    );
  }

  if (!singelton.isRegistered<DepartmentsRepository>()) {
    singelton.registerSingleton<DepartmentsRepository>(
      DepartmentsRepositoryImpl(
        localDataSource: singelton<DepartmentsLocalDataSource>(),
      ),
    );
  }

  if (!singelton.isRegistered<DepartmentsService>()) {
    singelton.registerSingleton<DepartmentsService>(
      DepartmentsService(repository: singelton<DepartmentsRepository>()),
    );
  }

  // ---------------------------------------------------------------------------
  // Units of Measurement Feature Dependencies
  // ---------------------------------------------------------------------------
  if (!singelton.isRegistered<UnitLocalDataSource>()) {
    singelton.registerSingleton<UnitLocalDataSource>(
      UnitLocalDataSourceImpl(sharedPreferences: prefs),
    );
  }

  if (!singelton.isRegistered<UnitRepository>()) {
    singelton.registerSingleton<UnitRepository>(
      UnitRepositoryImpl(localDataSource: singelton<UnitLocalDataSource>()),
    );
  }

  if (!singelton.isRegistered<UnitCubit>()) {
    singelton.registerFactory<UnitCubit>(
      () => UnitCubit(
        getAllMeasurementsUseCase: GetAllMeasurementsUseCase(
          singelton<UnitRepository>(),
        ),
        saveMeasurementUseCase: SaveMeasurementUseCase(
          singelton<UnitRepository>(),
        ),
        updateMeasurementUseCase: UpdateMeasurementUseCase(
          singelton<UnitRepository>(),
        ),
        deleteMeasurementUseCase: DeleteMeasurementUseCase(
          singelton<UnitRepository>(),
        ),
        checkCanDeleteMeasurementUseCase: CheckCanDeleteMeasurementUseCase(
          singelton<UnitRepository>(),
        ),
        getAllUnitsUseCase: GetAllUnitsUseCase(singelton<UnitRepository>()),
        getUnitsByItemIdUseCase: GetUnitsByItemIdUseCase(
          singelton<UnitRepository>(),
        ),
        saveUnitUseCase: SaveUnitUseCase(singelton<UnitRepository>()),
        updateUnitUseCase: UpdateUnitUseCase(singelton<UnitRepository>()),
        deleteUnitUseCase: DeleteUnitUseCase(singelton<UnitRepository>()),
        checkCanDeleteUnitUseCase: CheckCanDeleteUnitUseCase(
          singelton<UnitRepository>(),
        ),
        switchMeasurementBaseUnitUseCase: SwitchMeasurementBaseUnitUseCase(
          singelton<UnitRepository>(),
        ),
        saveUnitsUseCase: SaveUnitsUseCase(singelton<UnitRepository>()),
        deleteUnitsByItemIdUseCase: DeleteUnitsByItemIdUseCase(
          singelton<UnitRepository>(),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Warehouses Feature Dependencies
  // ---------------------------------------------------------------------------
  if (!singelton.isRegistered<WarehouseLocalDataSource>()) {
    singelton.registerSingleton<WarehouseLocalDataSource>(
      WarehouseLocalDataSourceImpl(sharedPreferences: prefs),
    );
  }

  if (!singelton.isRegistered<WarehouseRepository>()) {
    singelton.registerSingleton<WarehouseRepository>(
      WarehouseRepositoryImpl(
        localDataSource: singelton<WarehouseLocalDataSource>(),
      ),
    );
  }

  if (!singelton.isRegistered<WarehouseCubit>()) {
    singelton.registerFactory<WarehouseCubit>(
      () => WarehouseCubit(
        getAllWarehousesUseCase: GetAllWarehousesUseCase(
          singelton<WarehouseRepository>(),
        ),
        saveWarehouseUseCase: SaveWarehouseUseCase(
          singelton<WarehouseRepository>(),
        ),
        updateWarehouseUseCase: UpdateWarehouseUseCase(
          singelton<WarehouseRepository>(),
        ),
        deleteWarehouseUseCase: DeleteWarehouseUseCase(
          singelton<WarehouseRepository>(),
        ),
        setDefaultWarehouseUseCase: SetDefaultWarehouseUseCase(
          singelton<WarehouseRepository>(),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 8. Store Data Synchronization (Offline-First Outbox & Sync Engine)
  // ---------------------------------------------------------------------------
  if (!singelton.isRegistered<AuthenticatedHttpClient>()) {
    singelton.registerSingleton<AuthenticatedHttpClient>(
      AuthenticatedHttpClient(
        tokenStorage: singelton<AuthTokenStorage>(),
        storeService: singelton<StoreService>(),
      ),
    );
  }

  if (!singelton.isRegistered<CatalogLocalCacheStore>()) {
    final companiesDs = singelton<CompaniesLocalDataSource>();
    final departmentsDs = singelton<DepartmentsLocalDataSource>();
    singelton.registerSingleton<CatalogLocalCacheStore>(
      CatalogLocalCacheStore(
        prefs: prefs,
        companiesDriftDataSource: companiesDs is CompaniesDriftDataSource
            ? companiesDs
            : null,
        departmentsDriftDataSource: departmentsDs is DepartmentsDriftDataSource
            ? departmentsDs
            : null,
      ),
    );
  }

  if (!singelton.isRegistered<LocalBackupService>()) {
    singelton.registerSingleton<LocalBackupService>(
      LocalBackupService(cacheStore: singelton<CatalogLocalCacheStore>()),
    );
  }

  if (!singelton.isRegistered<SyncRepository>()) {
    // Backend catalog sync endpoints are not live yet; default to local mock
    // remote until the server implements docs/api/sync-api.md. Opt into the
    // real HTTP datasource with --dart-define=USE_MOCK_SYNC=false.
    const useMockAuth = bool.fromEnvironment(
      'USE_MOCK_AUTH',
      defaultValue: false,
    );
    const useMockSync = bool.fromEnvironment(
      'USE_MOCK_SYNC',
      defaultValue: true,
    );
    final SyncOutboxLocalDataSource outbox = SyncOutboxDriftDataSource(
      database: singelton<AppDatabase>(),
      prefs: prefs,
    );
    final cacheStore = singelton<CatalogLocalCacheStore>();
    final CatalogSyncRemoteDataSource remote = (useMockAuth || useMockSync)
        ? MockCatalogSyncRemoteDataSource(prefs: prefs)
        : ApiCatalogSyncRemoteDataSource(
            httpClient: singelton<AuthenticatedHttpClient>(),
          );

    singelton.registerSingleton<SyncRepository>(
      SyncEngine(outbox: outbox, remote: remote, cacheStore: cacheStore),
    );
  }

  if (!singelton.isRegistered<SyncCubit>()) {
    singelton.registerLazySingleton<SyncCubit>(
      () => SyncCubit(repository: singelton<SyncRepository>()),
    );
  }

  // ---------------------------------------------------------------------------
  // 9. Settings & Custom App Icon (Windows Desktop Personalization)
  // ---------------------------------------------------------------------------
  if (!singelton.isRegistered<DesktopIconHost>()) {
    singelton.registerSingleton<DesktopIconHost>(
      const WindowsDesktopIconHost(),
    );
  }

  if (!singelton.isRegistered<AppIconCubit>()) {
    singelton.registerLazySingleton<AppIconCubit>(
      () => AppIconCubit(host: singelton<DesktopIconHost>()),
    );
  }

  // ---------------------------------------------------------------------------
  // 10. Point of Sale & Sales History Feature Dependencies
  // ---------------------------------------------------------------------------
  if (!singelton.isRegistered<SalesLocalDataSource>()) {
    singelton.registerSingleton<SalesLocalDataSource>(
      SalesLocalDataSourceImpl(prefs: prefs),
    );
  }

  if (!singelton.isRegistered<SalesRepository>()) {
    singelton.registerSingleton<SalesRepository>(
      SalesRepositoryImpl(localDataSource: singelton<SalesLocalDataSource>()),
    );
  }

  if (!singelton.isRegistered<CompleteSaleUseCase>()) {
    singelton.registerSingleton<CompleteSaleUseCase>(
      CompleteSaleUseCase(
        salesRepository: singelton<SalesRepository>(),
        itemsService: singelton<ItemsService>(),
      ),
    );
  }

  if (!singelton.isRegistered<GetAllSalesUseCase>()) {
    singelton.registerSingleton<GetAllSalesUseCase>(
      GetAllSalesUseCase(singelton<SalesRepository>()),
    );
  }

  if (!singelton.isRegistered<PosCubit>()) {
    singelton.registerFactory<PosCubit>(
      () => PosCubit(
        itemsService: singelton<ItemsService>(),
        completeSaleUseCase: singelton<CompleteSaleUseCase>(),
      ),
    );
  }

  if (!singelton.isRegistered<SalesHistoryCubit>()) {
    singelton.registerFactory<SalesHistoryCubit>(
      () => SalesHistoryCubit(
        getAllSalesUseCase: singelton<GetAllSalesUseCase>(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 11. Purchase Invoices Feature Dependencies
  // ---------------------------------------------------------------------------
  if (!singelton.isRegistered<PurchaseInvoicesLocalDataSource>()) {
    singelton.registerSingleton<PurchaseInvoicesLocalDataSource>(
      PurchaseInvoicesLocalDataSourceImpl(prefs: prefs),
    );
  }

  if (!singelton.isRegistered<PurchaseInvoicesRepository>()) {
    singelton.registerSingleton<PurchaseInvoicesRepository>(
      PurchaseInvoicesRepositoryImpl(
        localDataSource: singelton<PurchaseInvoicesLocalDataSource>(),
      ),
    );
  }

  if (!singelton.isRegistered<GetAllPurchaseInvoicesUseCase>()) {
    singelton.registerSingleton<GetAllPurchaseInvoicesUseCase>(
      GetAllPurchaseInvoicesUseCase(singelton<PurchaseInvoicesRepository>()),
    );
  }

  if (!singelton.isRegistered<CreatePurchaseInvoiceUseCase>()) {
    singelton.registerSingleton<CreatePurchaseInvoiceUseCase>(
      CreatePurchaseInvoiceUseCase(
        repository: singelton<PurchaseInvoicesRepository>(),
        itemsService: singelton<ItemsService>(),
      ),
    );
  }

  if (!singelton.isRegistered<PurchaseInvoicesCubit>()) {
    singelton.registerFactory<PurchaseInvoicesCubit>(
      () => PurchaseInvoicesCubit(
        getAllPurchaseInvoices: singelton<GetAllPurchaseInvoicesUseCase>(),
        createPurchaseInvoice: singelton<CreatePurchaseInvoiceUseCase>(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 12. Currencies & Exchange Rates Feature Dependencies
  // ---------------------------------------------------------------------------
  if (!singelton.isRegistered<CurrencyLocalDataSource>()) {
    singelton.registerSingleton<CurrencyLocalDataSource>(
      CurrencyLocalDataSourceImpl(sharedPreferences: prefs),
    );
  }

  if (!singelton.isRegistered<CurrencyRepository>()) {
    singelton.registerSingleton<CurrencyRepository>(
      CurrencyRepositoryImpl(
        localDataSource: singelton<CurrencyLocalDataSource>(),
      ),
    );
  }

  if (!singelton.isRegistered<CurrencyCubit>()) {
    final repo = singelton<CurrencyRepository>();
    singelton.registerLazySingleton<CurrencyCubit>(
      () => CurrencyCubit(
        getAllCurrenciesUseCase: GetAllCurrenciesUseCase(repo),
        saveCurrencyUseCase: SaveCurrencyUseCase(repo),
        updateCurrencyUseCase: UpdateCurrencyUseCase(repo),
        deleteCurrencyUseCase: DeleteCurrencyUseCase(repo),
        setPrimaryCurrencyUseCase: SetPrimaryCurrencyUseCase(repo),
        updateExchangeRateUseCase: UpdateExchangeRateUseCase(repo),
        resetCurrenciesUseCase: ResetCurrenciesUseCase(repo),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 13. Suppliers Management Feature Dependencies
  // ---------------------------------------------------------------------------
  if (!singelton.isRegistered<SuppliersLocalDataSource>()) {
    singelton.registerSingleton<SuppliersLocalDataSource>(
      SuppliersLocalDataSourceImpl(prefs: prefs),
    );
  }

  if (!singelton.isRegistered<SuppliersRepository>()) {
    singelton.registerSingleton<SuppliersRepository>(
      SuppliersRepositoryImpl(
        localDataSource: singelton<SuppliersLocalDataSource>(),
      ),
    );
  }

  if (!singelton.isRegistered<GetAllSuppliersUseCase>()) {
    singelton.registerSingleton<GetAllSuppliersUseCase>(
      GetAllSuppliersUseCase(singelton<SuppliersRepository>()),
    );
  }

  if (!singelton.isRegistered<SaveSupplierUseCase>()) {
    singelton.registerSingleton<SaveSupplierUseCase>(
      SaveSupplierUseCase(singelton<SuppliersRepository>()),
    );
  }

  if (!singelton.isRegistered<UpdateSupplierUseCase>()) {
    singelton.registerSingleton<UpdateSupplierUseCase>(
      UpdateSupplierUseCase(singelton<SuppliersRepository>()),
    );
  }

  if (!singelton.isRegistered<DeleteSupplierUseCase>()) {
    singelton.registerSingleton<DeleteSupplierUseCase>(
      DeleteSupplierUseCase(singelton<SuppliersRepository>()),
    );
  }

  if (!singelton.isRegistered<ToggleSupplierStatusUseCase>()) {
    singelton.registerSingleton<ToggleSupplierStatusUseCase>(
      ToggleSupplierStatusUseCase(singelton<SuppliersRepository>()),
    );
  }

  if (!singelton.isRegistered<SuppliersCubit>()) {
    singelton.registerFactory<SuppliersCubit>(
      () => SuppliersCubit(
        getAllSuppliers: singelton<GetAllSuppliersUseCase>(),
        saveSupplier: singelton<SaveSupplierUseCase>(),
        updateSupplier: singelton<UpdateSupplierUseCase>(),
        deleteSupplier: singelton<DeleteSupplierUseCase>(),
        toggleSupplierStatus: singelton<ToggleSupplierStatusUseCase>(),
        getAllPurchaseInvoices:
            singelton.isRegistered<GetAllPurchaseInvoicesUseCase>()
            ? singelton<GetAllPurchaseInvoicesUseCase>()
            : null,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 14. Chart of Accounts Feature Dependencies
  // ---------------------------------------------------------------------------
  if (!singelton.isRegistered<ChartOfAccountsLocalDataSource>()) {
    singelton.registerSingleton<ChartOfAccountsLocalDataSource>(
      ChartOfAccountsLocalDataSourceImpl(prefs: prefs),
    );
  }

  if (!singelton.isRegistered<ChartOfAccountsRepository>()) {
    singelton.registerSingleton<ChartOfAccountsRepository>(
      ChartOfAccountsRepositoryImpl(
        localDataSource: singelton<ChartOfAccountsLocalDataSource>(),
      ),
    );
  }

  if (!singelton.isRegistered<ChartOfAccountsCubit>()) {
    final repo = singelton<ChartOfAccountsRepository>();
    singelton.registerFactory<ChartOfAccountsCubit>(
      () => ChartOfAccountsCubit(
        getAllAccounts: GetAllAccountsUseCase(repo),
        suggestNextCode: SuggestNextAccountCodeUseCase(repo),
        createAccount: CreateAccountUseCase(repo),
        updateAccount: UpdateAccountUseCase(repo),
        deleteAccount: DeleteAccountUseCase(repo),
        toggleAccountActive: ToggleAccountActiveUseCase(repo),
        reparentAccount: ReparentAccountUseCase(repo),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 15. Document Designer & Template Management Dependencies
  // ---------------------------------------------------------------------------
  if (!singelton.isRegistered<DocumentTemplateLocalDataSource>()) {
    singelton.registerSingleton<DocumentTemplateLocalDataSource>(
      DocumentTemplateLocalDataSource(prefs),
    );
  }

  if (!singelton.isRegistered<WorkstationPrinterLocalDataSource>()) {
    singelton.registerSingleton<WorkstationPrinterLocalDataSource>(
      WorkstationPrinterLocalDataSource(prefs),
    );
  }

  if (!singelton.isRegistered<DocumentTemplateRepository>()) {
    singelton.registerSingleton<DocumentTemplateRepository>(
      DocumentTemplateRepositoryImpl(
        singelton<DocumentTemplateLocalDataSource>(),
      ),
    );
  }

  if (!singelton.isRegistered<WorkstationPrinterRepository>()) {
    singelton.registerSingleton<WorkstationPrinterRepository>(
      WorkstationPrinterRepositoryImpl(
        singelton<WorkstationPrinterLocalDataSource>(),
      ),
    );
  }

  if (!singelton.isRegistered<DocumentResolutionService>()) {
    singelton.registerSingleton<DocumentResolutionService>(
      DocumentResolutionService(
        templateRepository: singelton<DocumentTemplateRepository>(),
        printerRepository: singelton<WorkstationPrinterRepository>(),
      ),
    );
  }

  if (!singelton.isRegistered<PdfDocumentRenderer>()) {
    singelton.registerSingleton<PdfDocumentRenderer>(PdfDocumentRenderer());
  }

  if (!singelton.isRegistered<WindowsPrintService>()) {
    singelton.registerSingleton<WindowsPrintService>(
      WindowsPrintService(singelton<PdfDocumentRenderer>()),
    );
  }

  if (!singelton.isRegistered<DocumentDesignerCubit>()) {
    singelton.registerFactory<DocumentDesignerCubit>(
      () => DocumentDesignerCubit(
        templateRepository: singelton<DocumentTemplateRepository>(),
        printerRepository: singelton<WorkstationPrinterRepository>(),
        loadOsPrinters: singelton<WindowsPrintService>().listAvailablePrinters,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 16. App Onboarding Feature Dependencies
  // ---------------------------------------------------------------------------
  if (!singelton.isRegistered<OnboardingLocalDataSource>()) {
    singelton.registerSingleton<OnboardingLocalDataSource>(
      OnboardingLocalDataSourceImpl(sharedPreferences: prefs),
    );
  }

  // ---------------------------------------------------------------------------
  // 17. Item AI Auto-Fill Service
  // ---------------------------------------------------------------------------
  if (!singelton.isRegistered<ItemAiAutofillService>()) {
    singelton.registerLazySingleton<ItemAiAutofillService>(
      () => ItemAiAutofillService(),
    );
  }
}
