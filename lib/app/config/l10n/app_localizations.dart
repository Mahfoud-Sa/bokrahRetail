import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// The name of the application
  ///
  /// In en, this message translates to:
  /// **'Bokrah'**
  String get appName;

  /// No description provided for @items.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get items;

  /// Label for the required company selector on the item form.
  String get manufacturerCompany;

  /// Validation message shown when no company is selected for a new item.
  String get selectManufacturerCompany;

  /// No description provided for @units.
  ///
  /// In en, this message translates to:
  /// **'Units'**
  String get units;

  /// No description provided for @categories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categories;

  /// No description provided for @warehouses.
  ///
  /// In en, this message translates to:
  /// **'Warehouses'**
  String get warehouses;

  /// No description provided for @users.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get users;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get system;

  String get welcomeHeading;
  String get welcomeSupporting;
  String get phoneNumber;
  String get phoneHint;
  String get countryCode;
  String get searchCountry;
  String get sendVerificationCode;
  String get termsAndPrivacyPrefix;
  String get termsOfService;
  String get and;
  String get privacyPolicy;
  String get invalidPhoneNumber;
  String get verificationTitle;
  String get verificationSubtitle;
  String get editPhone;
  String get verifyAndSignIn;
  String get didntReceiveCode;
  String get resendCode;
  String get resendInSeconds;
  String get invalidOtpError;
  String get expiredOtpError;
  String get rateLimitError;
  String get networkError;
  String get enterCompleteCode;
  String get termsOfServiceTitle;
  String get termsOfServiceContent;
  String get privacyPolicyTitle;
  String get privacyPolicyContent;
  String get close;
  String get switchLanguage;
  String get testCredentialsHint;
  String get signIn;
  String get email;
  String get emailHint;
  String get password;
  String get passwordHint;
  String get invalidEmail;
  String get passwordTooShort;
  String get forgotPassword;
  String get forgotPasswordNotice;
  String get invalidCredentialsError;
  String get signInWithEmail;
  String get signInWithPhone;
  String get demoCredentialsNote;
  String get unitsManagementTitle;
  String get addUnit;
  String get editUnit;
  String get deleteUnit;
  String get unitName;
  String get unitNameHint;
  String get unitNameRequired;
  String get unitNameDuplicate;
  String get conversionFactor;
  String get conversionFactorHint;
  String get conversionFactorInvalid;
  String get unitBarcodes;
  String get searchUnitsHint;
  String get totalUnits;
  String get baseUnits;
  String get packagingUnits;
  String get baseUnitBadge;
  String get factorPrefix;
  String get barcodesCountLabel;
  String get noUnitsTitle;
  String get noUnitsSubtitle;
  String get noMatchingUnits;
  String get tryAnotherSearch;
  String get confirmDeleteUnitTitle;
  String get confirmDeleteUnitMessage;
  String get unitSavedSuccess;
  String get unitUpdatedSuccess;
  String get unitDeletedSuccess;
  String get unitActionFailed;
  String get measurementsLabel;
  String get totalMeasurements;
  String get allMeasurements;
  String get unassignedMeasurement;
  String get addMeasurement;
  String get editMeasurement;
  String get deleteMeasurement;
  String get measurementName;
  String get measurementNameHint;
  String get measurementNameRequired;
  String get measurementDescription;
  String get measurementDescriptionHint;
  String get selectMeasurement;
  String get confirmDeleteMeasurementTitle;
  String get confirmDeleteMeasurementMessage;
  String get measurementSavedSuccess;
  String get measurementUpdatedSuccess;
  String get measurementDeletedSuccess;
  String get unitSymbol;
  String get unitSymbolHint;
  String get isBaseUnitLabel;
  String get manageItemUnitsTitle;
  String get pickSystemUnitTitle;
  String get createCustomUnit;
  String get noSystemUnitsAvailable;
  String get addUnitToItem;
  String get setAsBaseUnit;
  String get unitAlreadyAdded;
  String get noItemUnitsAdded;
  String get switchBaseUnitTitle;
  String get switchBaseUnitWarning;
  String get switchBaseUnitRatioLabel;
  String get switchBaseUnitConfirm;
  String get cannotDeleteUnitAssigned;
  String get cannotDeleteBaseUnitWithDependents;
  String get cannotDeleteMeasurementAssigned;
  String get cannotDeleteMeasurementWithDependents;
  String get itemBaseUnitBadge;
  String get relativeToItemBaseHint;
  String get cancel;
  String get save;
  String get delete;
  String get retry;
  String get departmentsManagementTitle;
  String get addDepartment;
  String get addDepartmentTitle;
  String get editDepartment;
  String get deleteDepartment;
  String get departmentBasicInfo;
  String get departmentAdditionalDetails;
  String get departmentName;
  String get departmentNameHint;
  String get departmentNameRequired;
  String get departmentCode;
  String get departmentCodeHint;
  String get departmentDescription;
  String get departmentDescriptionHint;
  String get searchDepartmentsHint;
  String get saveDepartment;
  String get saveChanges;
  String get departmentAddedSuccess;
  String get departmentUpdatedSuccess;
  String get departmentDeletedSuccess;
  String get departmentSaveError;
  String get departmentDeleteError;
  String get confirmDeleteDepartmentTitle;
  String get confirmDeleteDepartmentMessage;
  String get departmentItemsCountLabel;
  String get noDepartmentsTitle;
  String get noDepartmentsSubtitle;
  String get noMatchingDepartments;
  String get viewDepartmentItems;
  String get addItemInDepartment;
  String get totalDepartments;
  String get linkedItemsCount;
  String get itemColorsSectionTitle;
  String get itemColorsAddLabel;
  String get itemColorsAddHint;
  String get itemColorsAddButton;
  String get itemColorsEmpty;
  String get itemColorsPresetsLabel;
  String get itemColorsSelectedLabel;
  String get itemPopularNamesSectionTitle;
  String get itemPopularNamesAddLabel;
  String get itemPopularNamesAddHint;
  String get itemPopularNamesAddButton;
  String get itemPopularNamesEmpty;
  String get settingsPageTitle;
  String get settingsAppearanceSectionTitle;
  String get settingsThemeLabel;
  String get settingsThemeLight;
  String get settingsThemeDark;
  String get settingsThemeHighContrast;
  String get settingsLanguageLabel;
  String get settingsLanguageArabic;
  String get settingsLanguageEnglish;
  String get customAppIconSectionTitle;
  String get customAppIconSectionSubtitle;
  String get customAppIconDropZoneTitle;
  String get customAppIconDropZoneSubtitle;
  String get customAppIconPreviewLabel;
  String get customAppIconActiveLabel;
  String get customAppIconDefaultLabel;
  String get customAppIconApplyButton;
  String get customAppIconResetButton;
  String get customAppIconReplaceButton;
  String get customAppIconTaskbarNote;
  String get customAppIconConfirmApplyTitle;
  String get customAppIconConfirmApplyMessage;
  String get customAppIconConfirmResetTitle;
  String get customAppIconConfirmResetMessage;
  String get customAppIconConfirmAction;
  String get customAppIconCancelAction;
  String get customAppIconErrorUnsupported;
  String get customAppIconErrorTooLarge;
  String get customAppIconErrorInvalidImage;
  String get customAppIconErrorNotWritable;
  String get customAppIconErrorHelperMissing;
  String get customAppIconErrorPatchFailed;
  String get customAppIconErrorUnknown;
  String get customAppIconSuccessBanner;
  String get customAppIconUpdateReapplyTitle;
  String get customAppIconUpdateReapplyMessage;
  String get customAppIconUpdateReapplyAction;
  String get customAppIconDismissAction;
  String get notifications;
  String get updateAvailable;
  String get updateAvailableTooltip;
  String get myProfile;
  String get storeProfile;
  String get appearance;
  String get appInformation;
  String get signOut;
  String get createAccount;
  String get accountMenuTooltip;
  String get sectionAccounting;
  String get sectionInventory;
  String get sectionSystem;
  String get syncStatusSynced;
  String get syncStatusSyncing;
  String get syncStatusOffline;
  String get syncStatusPending;
  String get syncStatusConflict;
  String get syncStatusGuest;
  String get noNewNotifications;
  String get noNewNotificationsSubtitle;
  String get warehousesManagementTitle;
  String get addWarehouse;
  String get editWarehouse;
  String get deleteWarehouse;
  String get warehouseName;
  String get warehouseNameHint;
  String get warehouseNameRequired;
  String get warehouseCode;
  String get warehouseCodeHint;
  String get warehouseCodeDuplicate;
  String get warehouseTypeLabel;
  String get warehouseTypeMain;
  String get warehouseTypeBranch;
  String get warehouseTypePos;
  String get warehouseTypeStorage;
  String get warehouseAddress;
  String get warehouseAddressHint;
  String get warehouseManager;
  String get warehouseManagerHint;
  String get warehousePhone;
  String get warehousePhoneHint;
  String get warehouseNotes;
  String get warehouseNotesHint;
  String get warehouseIsDefault;
  String get warehouseIsDefaultSubtitle;
  String get warehouseIsActive;
  String get warehouseActiveStatus;
  String get warehouseInactiveStatus;
  String get warehouseDefaultBadge;
  String get setAsDefaultWarehouse;
  String get searchWarehousesHint;
  String get filterAll;
  String get totalWarehouses;
  String get activeWarehouses;
  String get defaultWarehouseLabel;
  String get noWarehousesTitle;
  String get noWarehousesSubtitle;
  String get noMatchingWarehouses;
  String get confirmDeleteWarehouseTitle;
  String get confirmDeleteWarehouseMessage;
  String get warehouseSavedSuccess;
  String get warehouseUpdatedSuccess;
  String get warehouseDeletedSuccess;
  String get warehouseDefaultUpdated;
  String get warehouseActionFailed;
  String get warehouseAdminRequiredTitle;
  String get warehouseAdminRequiredMessage;
  String get warehouseDetailsTitle;
  String get warehouseStatisticsTitle;
  String get warehouseItemsSectionTitle;
  String get warehouseTotalItems;
  String get warehouseTotalQuantity;
  String get warehouseRetailValue;
  String get warehouseCostValue;
  String get warehouseEstimatedProfit;
  String get warehouseStockHealth;
  String get warehouseInStock;
  String get warehouseLowStock;
  String get warehouseOutOfStock;
  String get warehouseSearchItemsHint;
  String get warehouseNoItemsTitle;
  String get warehouseNoItemsSubtitle;
  String get warehouseAssignItems;
  String get warehouseAssignItemsTitle;
  String get warehouseAssignItemsEmpty;
  String get warehouseAssignItemsSuccess;
  String get warehouseRemoveFromWarehouse;
  String get warehouseUnitPriceLabel;
  String get warehouseStockValueLabel;
  String get warehouseQuantityLabel;
  String get posTitle;
  String get posSubtitle;
  String get posSearchHint;
  String get posAllItems;
  String get posInStockOnly;
  String get posCartTitle;
  String get posEmptyCartTitle;
  String get posEmptyCartSubtitle;
  String get posClearCart;
  String get posClearCartConfirmTitle;
  String get posClearCartConfirmMessage;
  String get posSubtotal;
  String get posDiscount;
  String get posDiscountHint;
  String get posTax;
  String get posGrandTotal;
  String get posCheckout;
  String get posCheckoutTitle;
  String get posPaymentMethod;
  String get posPaymentCash;
  String get posAmountReceived;
  String get posExactAmount;
  String get posChangeDue;
  String get posAmountShort;
  String get posCustomerNameOptional;
  String get posNotesOptional;
  String get posCompleteSale;
  String get posSaleCompletedSuccess;
  String get posOutOfStockMessage;
  String get posStockLimitReached;
  String get posBarcodeNotFound;
  String get posInsufficientPayment;
  String get posStockChangedError;
  String get posSaleFailedError;
  String get posNoCatalogItemsTitle;
  String get posNoCatalogItemsSubtitle;
  String get posNoMatchingItems;
  String get posItemsCountLabel;
  String get posStockLeft;
  String get posReceiptTitle;
  String get posReceiptNumber;
  String get posReceiptDate;
  String get posReceiptCashier;
  String get posReceiptCustomer;
  String get posReceiptTaxNumber;
  String get posReceiptCrNumber;
  String get posReceiptNewSale;
  String get salesHistoryTitle;
  String get salesHistorySubtitle;
  String get salesHistorySearchHint;
  String get salesHistoryOpenPos;
  String get salesHistoryTotalSales;
  String get salesHistoryTotalRevenue;
  String get salesHistoryItemsSold;
  String get salesHistoryEmptyTitle;
  String get salesHistoryEmptySubtitle;
  String get salesHistoryNoMatches;
  String get salesHistoryViewReceipt;
  String get purchaseInvoicesTitle;
  String get purchaseInvoicesSubtitle;
  String get purchaseNewInvoice;
  String get purchaseSearchHint;
  String get purchaseTotalInvoices;
  String get purchaseTotalSpent;
  String get purchaseTotalUnits;
  String get purchaseEmptyTitle;
  String get purchaseEmptySubtitle;
  String get purchaseNoMatches;
  String get purchaseViewDetails;
  String get purchaseSupplierSectionTitle;
  String get purchaseSupplierName;
  String get purchaseSupplierNameRequired;
  String get purchaseSupplierPhone;
  String get purchaseSupplierInvoiceNumber;
  String get purchaseTargetWarehouse;
  String get purchaseWarehouseRequired;
  String get purchaseNoWarehousesWarning;
  String get purchasePaymentStatus;
  String get purchaseStatusPaid;
  String get purchaseStatusUnpaid;
  String get purchaseStatusPartial;
  String get purchaseItemsSectionTitle;
  String get purchaseAddItemButton;
  String get purchaseSelectItemTitle;
  String get purchaseNoCatalogItems;
  String get purchaseNoLinesYet;
  String get purchaseQuantityLabel;
  String get purchaseUnitCostLabel;
  String get purchaseSellPriceLabel;
  String get purchaseLineTotalLabel;
  String get purchaseApplyTax;
  String get purchaseSaveInvoice;
  String get purchaseSavedSuccess;
  String get purchaseMissingItemsError;
  String get purchaseInvalidLineError;
  String get purchaseSaveFailedError;
  String get purchaseInvoiceNumberLabel;
  String get purchaseDetailsTitle;
  String get currenciesTitle;
  String get currenciesSubtitle;
  String get currencyPrimaryLabel;
  String get currencySecondaryLabel;
  String get currencyActiveLabel;
  String get currencyInactiveLabel;
  String get currencyExchangeRateLabel;
  String get currencySetPrimary;
  String get currencyEditRate;
  String get currencyAddButton;
  String get currencyAddTitle;
  String get currencyCodeLabel;
  String get currencyNameArLabel;
  String get currencyNameEnLabel;
  String get currencySymbolArLabel;
  String get currencySymbolEnLabel;
  String get currencyRateToBaseLabel;
  String get currencyConverterTitle;
  String get currencyAmountLabel;
  String get currencyFromLabel;
  String get currencyToLabel;
  String get currencyConvertedResult;
  String get currencyResetDefaults;
  String get currencySavedSuccess;
  String get currencyRateUpdatedSuccess;
  String get currencyPrimaryUpdatedSuccess;
  String get currencyInvalidRateError;
  String get currencyInvalidCodeError;
  String get currencySelectLabel;
  String get currencyEquivalentLabel;
  String get currencyMainBadge;
  String get currencyDeleteConfirm;
  String get currencyActiveCountLabel;
  String get purchaseGridItemNameColumn;
  String get purchaseGridUnitColumn;
  String get purchaseGridPriceColumn;
  String get purchaseGridDeleteColumn;
  String get purchaseGridItemHint;
  String get purchaseGridStockLabel;
  String get purchaseGridNoUnits;
  String get purchaseGridShortcutsHint;
  String get purchaseGridAddRow;
  String get purchaseGridMoreDetails;
  String get scanBarcodeTitle;
  String get scanBarcodeDesktopHint;
  String get scanBarcodeConfirm;
  String get suppliersTitle;
  String get suppliersSubtitle;
  String get supplierAddButton;
  String get supplierAddTitle;
  String get supplierEditTitle;
  String get supplierDetailsTitle;
  String get supplierSearchHint;
  String get supplierFilterAll;
  String get supplierFilterActive;
  String get supplierFilterInactive;
  String get supplierTotalCount;
  String get supplierActiveCount;
  String get supplierLinkedInvoicesCount;
  String get supplierEmptyTitle;
  String get supplierEmptySubtitle;
  String get supplierNoMatches;
  String get supplierArabicName;
  String get supplierEnglishName;
  String get supplierNameRequired;
  String get supplierCode;
  String get supplierContactPerson;
  String get supplierPhone;
  String get supplierEmail;
  String get supplierAddress;
  String get supplierTaxNumber;
  String get supplierCommercialReg;
  String get supplierNotes;
  String get supplierStatusActive;
  String get supplierStatusInactive;
  String get supplierActivate;
  String get supplierDeactivate;
  String get supplierDeleteTitle;
  String get supplierDeleteConfirm;
  String get supplierDeleteLinkedWarning;
  String get supplierSavedSuccess;
  String get supplierUpdatedSuccess;
  String get supplierDeletedSuccess;
  String get supplierSaveFailed;
  String get supplierAdminRequiredTitle;
  String get supplierAdminRequiredMessage;
  String get supplierReadOnlyNotice;
  String get supplierPurchaseHistoryTitle;
  String get supplierNoPurchaseHistory;
  String get supplierTotalPurchases;
  String get supplierUnpaidInvoices;
  String get supplierSelectFromDirectory;
  String get supplierClearSelection;
  String get supplierLinkedBadge;
  String get supplierNoActiveSuppliers;
  String get helpMenuTooltip;
  String get keyboardShortcuts;
  String get keyboardShortcutsSubtitle;
  String get shortcutsGroupGeneral;
  String get shortcutsGroupNavigation;
  String get shortcutOpenShortcuts;
  String get shortcutOpenSettings;
  String get shortcutCloseDialog;
  String get shortcutNextField;
  String get shortcutPrevField;
  String get shortcutGoDashboard;
  String get shortcutGoPos;
  String get shortcutGoItems;
  String get shortcutGoPurchases;
  String get purchaseSupplierRequired;
  String get purchaseFilterAllSuppliers;
  String get purchaseSupplierFilterLabel;
  String get coaTitle;
  String get coaSubtitle;
  String get coaSearchHint;
  String get coaAddRootAccount;
  String get coaAddSubAccount;
  String get coaEditAccount;
  String get coaDeleteAccount;
  String get coaDeactivateAccount;
  String get coaActivateAccount;
  String get coaMoveAccount;
  String get coaExpandAll;
  String get coaCollapseAll;
  String get coaShowInactive;
  String get coaFilterAllTypes;
  String get coaTypeAsset;
  String get coaTypeLiability;
  String get coaTypeEquity;
  String get coaTypeRevenue;
  String get coaTypeExpense;
  String get coaNormalDebit;
  String get coaNormalCredit;
  String get coaHeaderBadge;
  String get coaPostingBadge;
  String get coaInactiveBadge;
  String get coaHasTransactionsBadge;
  String get coaCodeLabel;
  String get coaCodeHelper;
  String get coaNameArLabel;
  String get coaNameEnLabel;
  String get coaParentLabel;
  String get coaRootLevelLabel;
  String get coaAccountTypeLabel;
  String get coaNormalBalanceLabel;
  String get coaInheritedFromParent;
  String get coaClassificationLabel;
  String get coaHeaderHint;
  String get coaPostingHint;
  String get coaActiveLabel;
  String get coaNewParentLabel;
  String get coaMoveWarning;
  String get coaDeleteConfirmTitle;
  String get coaDeleteConfirmMessage;
  String get coaNoAccountsFound;
  String get coaAccountCreated;
  String get coaAccountUpdated;
  String get coaAccountDeleted;
  String get coaAccountMoved;
  String get coaErrDuplicateCode;
  String get coaErrEmptyCode;
  String get coaErrEmptyName;
  String get coaErrParentNotFound;
  String get coaErrParentIsPosting;
  String get coaErrAccountNotFound;
  String get coaErrDeleteHasChildren;
  String get coaErrDeleteHasTransactions;
  String get coaErrConvertPostingWithTx;
  String get coaErrConvertHeaderWithChildren;
  String get coaErrConvertRootToPosting;
  String get coaErrReparentCycle;
  String get coaErrReparentCrossRootTx;
  String get coaErrGeneric;
  String get onboardingSkipForNow;
  String get onboardingOptionalStepNotice;
  String get docDesignerTitle;
  String get docDesignerSubtitle;
  String get docDesignerDocType;
  String get docDesignerSalesInvoice;
  String get docDesignerPurchaseInvoice;
  String get docDesignerTemplate;
  String get docDesignerTemplateName;
  String get docDesignerSaveTemplate;
  String get docDesignerSavedSuccess;
  String get docDesignerDuplicate;
  String get docDesignerDuplicatePrompt;
  String get docDesignerSetDefault;
  String get docDesignerDefaultBadge;
  String get docDesignerResetDefaults;
  String get docDesignerDeleteTemplate;
  String get docDesignerTabSections;
  String get docDesignerTabHeader;
  String get docDesignerTabProductName;
  String get docDesignerTabColumns;
  String get docDesignerTabFinancial;
  String get docDesignerTabFooter;
  String get docDesignerTabPrinter;
  String get docDesignerLivePreview;
  String get docDesignerPrint;
  String get docDesignerExportPdf;
  String get docDesignerPdfExported;
  String get docDesignerReadOnlyNotice;
  String get docDesignerSeparator;
  String get docDesignerSelectedFields;
  String get docDesignerAvailableFields;
  String get docDesignerCompactLayout;
  String get docDesignerCustomTitleAr;
  String get docDesignerCustomTitleEn;
  String get docDesignerCustomHeaderNote;
  String get docDesignerCustomFooterNote;
  String get docDesignerWorkstationBinding;
  String get docDesignerWorkstationBindingDesc;
  String get docDesignerPrinterProfile;
  String get docDesignerSystemPrinter;
  String get docDesignerSystemDefaultPrinter;
  String get docDesignerPaperSize;
  String get docDesignerOrientation;
  String get docDesignerPortrait;
  String get docDesignerLandscape;
  String get docDesignerCopies;
  String get docDesignerMargins;
  String get docDesignerSaveWorkstation;
  String get docDesignerWorkstationSaved;
  String get docDesignerAlignStart;
  String get docDesignerAlignCenter;
  String get docDesignerAlignEnd;
  String get docDesignerUnsavedChanges;
  String get docDesignerColumnLabelAr;
  String get docDesignerColumnLabelEn;
  String get docDesignerMarginTop;
  String get docDesignerMarginBottom;
  String get docDesignerMarginLeft;
  String get docDesignerMarginRight;
  String get docDesignerPaperWidthMm;
  String get docDesignerPaperHeightMm;
  String get docDesignerConfirmDeleteTitle;
  String get docDesignerConfirmDeleteMessage;
  String get docDesignerConfirmResetTitle;
  String get docDesignerConfirmResetMessage;
  String get docDesignerPrintFailed;
  String get docDesignerRetry;
  String get docDesignerSpaceSeparator;
  String get docDesignerSectionsOrderHint;
  String get docDesignerHeaderElementsHint;
  String get docDesignerFinancialFieldsHint;
  String get docDesignerFooterElementsHint;
  String get helpMenuOnboarding;
  String get appOnboardingTitle;
  String get appOnboardingSubtitle;
  String get appOnboardingStep;
  String get appOnboardingOf;
  String get appOnboardingPrevious;
  String get appOnboardingNext;
  String get appOnboardingGetStarted;
  String get appOnboardingStep1Title;
  String get appOnboardingStep1Desc;
  String get appOnboardingStep1Bullet1;
  String get appOnboardingStep1Bullet2;
  String get appOnboardingStep1Bullet3;
  String get appOnboardingStep2Title;
  String get appOnboardingStep2Desc;
  String get appOnboardingStep2Bullet1;
  String get appOnboardingStep2Bullet2;
  String get appOnboardingStep2Bullet3;
  String get appOnboardingStep3Title;
  String get appOnboardingStep3Desc;
  String get appOnboardingStep3Bullet1;
  String get appOnboardingStep3Bullet2;
  String get appOnboardingStep3Bullet3;
  String get appOnboardingStep4Title;
  String get appOnboardingStep4Desc;
  String get appOnboardingStep4Bullet1;
  String get appOnboardingStep4Bullet2;
  String get appOnboardingStep4Bullet3;
  String get menuBarHome;
  String get menuBarFile;
  String get menuBarSalesPurchases;
  String get menuBarInventory;
  String get menuBarAccounting;
  String get menuBarView;
  String get menuBarSettings;
  String get menuBarHelp;
  String get menuBarShowSidebar;
  String get menuBarHideSidebar;
  String get menuBarSync;
  String get menuBarCheckUpdates;
  String get menuBarDashboard;
  String get menuBarSalesTransactions;
  String get menuBarJournalEntries;
  String get menuBarInvoices;
  String get menuBarFinancialReports;
  String get menuBarItemsList;
  String get menuBarDepartments;
  String get menuBarCategoryTree;
  String get menuBarCompanies;
  String get menuBarWarehouses;
  String get menuBarUnits;
  String get menuBarBarcodes;
  String get menuBarUserManagement;
  String get shortcutToggleSidebar;
  String get profileRefreshTooltip;
  String get profileLoading;
  String get profileLoadErrorFallback;
  String get profileNoEmail;
  String get profileActiveBadge;
  String get profileBasicInfoTitle;
  String get profileFullNameLabel;
  String get profileFullNameHint;
  String get profileFullNameRequired;
  String get profileEmailLabel;
  String get profileEmailRequired;
  String get profileBirthDateLabel;
  String get profileSelectBirthDateHelp;
  String get profileConfirm;
  String get profileAccountTypeLabel;
  String get profileAccountTypeDefault;
  String get profileSaveButton;
  String get profileSaving;
  String get profileSavedSuccess;
  String get profileSaveError;
  String get profilePhoneNumbersTitle;
  String get profileAddPhone;
  String get profilePrimaryPhoneRequired;
  String get profilePhoneTypeHint;
  String get profilePhoneTypeMobile;
  String get profilePhoneTypeWork;
  String get profilePhoneTypeWhatsApp;
  String get profilePhoneTypeHome;
  String get profileRemovePhoneTooltip;
  String get profileChangePasswordTitle;
  String get profileNewPasswordLabel;
  String get profileNewPasswordHint;
  String get profileNewPasswordRequired;
  String get profileConfirmPasswordLabel;
  String get profileConfirmPasswordHint;
  String get profileConfirmPasswordRequired;
  String get profilePasswordsMismatch;
  String get profileUpdatePasswordButton;
  String get profileUpdatingPassword;
  String get profilePasswordChangedSuccess;
  String get profilePasswordChangeError;
  String get profileChangePhotoTitle;
  String get profilePickFromDeviceTitle;
  String get profilePickFromDeviceSubtitle;
  String get profileEnterPathTitle;
  String get profileEnterPathSubtitle;
  String get profilePathDialogTitle;
  String get profilePathDialogHelper;
  String get profileUploadAction;
  String get profilePhotoUpdatedSuccess;
  String get profilePhotoUploadError;
  String get profilePhotoPathNotFound;
  String get syncPageTitle;
  String get syncCurrentStatusTitle;
  String get syncLastSyncedLabel;
  String get syncNeverSynced;
  String get syncNow;
  String get syncRetryFailed;
  String get syncAutoSyncTitle;
  String get syncAutoSyncSubtitle;
  String get syncGuestNotice;
  String get syncMetricPending;
  String get syncMetricFailed;
  String get syncMetricConflicts;
  String get syncConflictsTitle;
  String get syncKeepServer;
  String get syncKeepLocal;
  String get syncPendingQueueTitle;
  String get syncQueueEmptyTitle;
  String get syncQueueEmptySubtitle;
  String get syncOperationStatusLabel;
  String get syncOpCreate;
  String get syncOpUpdate;
  String get syncOpDelete;
  String get syncOpStatusPending;
  String get syncOpStatusInProgress;
  String get syncOpStatusFailed;
  String get syncOpStatusConflict;
  String get syncEntityDepartment;
  String get syncEntityCategory;
  String get syncEntityCompany;
  String get syncEntityUnit;
  String get syncEntityItem;
  String get syncEntityBarcode;
  String get syncEntityBarcodeLink;
  String get syncEntityWarehouse;
  String get syncEntitySupplier;
  String get syncEntityPurchaseInvoice;
  String get syncEntitySale;
  String get syncBackupSectionTitle;
  String get syncBackupSectionSubtitle;
  String get syncExportBackup;
  String get syncRestoreBackup;
  String get syncBackupExportedSuccess;
  String get syncBackupRestoredSuccess;
  String get syncBackupOperationFailed;
  String get syncConflictLocalLabel;
  String get syncConflictServerLabel;
  String get syncConflictFieldLabel;
  String get syncConflictConfirmDiscardTitle;
  String get syncConflictConfirmDiscardMessage;
  String get syncConflictConfirmDiscardAction;
  String get syncCancelAction;
  String get purchaseImportExcel;
  String get purchaseDownloadTemplate;
  String get purchaseExcelPreviewTitle;
  String get purchaseExcelSummaryTotal;
  String get purchaseExcelSummaryMatched;
  String get purchaseExcelSummaryUnmatched;
  String get purchaseExcelSummaryInvalid;
  String get purchaseExcelFilterAll;
  String get purchaseExcelFilterMatched;
  String get purchaseExcelFilterIssues;
  String get purchaseExcelRowColumn;
  String get purchaseExcelStatusColumn;
  String get purchaseExcelIssueItemNotFound;
  String get purchaseExcelIssueMissingIdentifier;
  String get purchaseExcelIssueInvalidQuantity;
  String get purchaseExcelIssueInvalidCost;
  String get purchaseExcelAppendMode;
  String get purchaseExcelReplaceMode;
  String get purchaseExcelImportAction;
  String get purchaseExcelNoMatchedRows;
  String get purchaseExcelImportedSuccess;
  String get purchaseExcelTemplateSaved;
  String get purchaseExcelTemplateSaveFailed;
  String get purchaseExcelErrorInvalidFile;
  String get purchaseExcelErrorEmptyFile;
  String get purchaseExcelErrorMissingColumns;
  String get purchaseExcelErrorReadFailed;
  String get backstageBackToWorkspace;
  String get backstageBackShort;
  String get backstageAccountTitle;
  String get backstageAccountOverviewSubtitle;
  String get backstageQuickPreferencesTitle;
  String get backstageActiveStoreTitle;
  String get backstageSwitchStoreTitle;
  String get backstageManageStoreAction;
  String get backstageEditProfileAction;
  String get backstageGuestTitle;
  String get backstageGuestReadOnlyBadge;
  String get backstageGuestSubtitle;
  String get backstageAppVersionLabel;
  String get backstageBuildNumberLabel;
  String get backstagePackageNameLabel;
  String get backstageCheckUpdatesAction;
  String get backstageNoStoreTitle;
  String get backstageUpdatesSectionTitle;
  String get backstageOpenSyncAction;
  String get backstageSectionAccount;
  String get backstageSectionAdministration;
  String get backstageSectionWorkstation;
  String get backstageSectionSystemHelp;
  String get backstageSectionApplication;
  String get backstageSessionSummaryTitle;
  String get backstagePrintersTemplatesTab;
  String get backstageUsersRolesTab;
  String get backstageHelpTab;
  String get backstageHelpSubtitle;
  String get backstageHelpOnboardingTitle;
  String get backstageHelpOnboardingSubtitle;
  String get backstageHelpRestartTourAction;
  String get backstageDiagnosticsTitle;
  String get backstageDiagnosticsModeLabel;
  String get backstageDiagnosticsModeMock;
  String get backstageDiagnosticsModeLive;
  String get backstageDiagnosticsApiUrlLabel;
  String get backstageDiagnosticsPlatformLabel;
  String get backstageDiagnosticsStoreIdLabel;
  String get backstageDiagnosticsCopyAction;
  String get backstageDiagnosticsCopied;
  String get backstageOverviewUsersAction;
  String get backstageOverviewPrintersAction;
  String get usersTabStaff;
  String get usersTabRoles;
  String get usersAddAction;
  String get menuBarTools;
  String get toolVatCalculator;
  String get toolProfitMargin;
  String get toolDiscountCalculator;
  String get toolCashDrawerCounter;
  String get toolCurrencyConverter;
  String get toolTapeCalculator;
  String get toolDepreciationBreakEven;
  String get toolReset;
  String get toolCopyResult;
  String get toolCopiedToClipboard;
  String get toolClose;
  String get toolVatSubtitle;
  String get toolVatModeExclusive;
  String get toolVatModeInclusive;
  String get toolVatAmountLabel;
  String get toolVatRateLabel;
  String get toolVatNetAmount;
  String get toolVatTaxAmount;
  String get toolVatGrossAmount;
  String get toolMarginSubtitle;
  String get toolMarginModeFromPrice;
  String get toolMarginModeTargetMargin;
  String get toolMarginModeTargetMarkup;
  String get toolMarginCostPrice;
  String get toolMarginSellingPrice;
  String get toolMarginTargetPercent;
  String get toolMarginQuantity;
  String get toolMarginUnitProfit;
  String get toolMarginPercent;
  String get toolMarkupPercent;
  String get toolMarginTotalProfit;
  String get toolMarginInvalidTarget;
  String get toolDiscountSubtitle;
  String get toolDiscountUnitPrice;
  String get toolDiscountAddStep;
  String get toolDiscountPercentType;
  String get toolDiscountFixedType;
  String get toolDiscountGrossSubtotal;
  String get toolDiscountTotalSaved;
  String get toolDiscountEffectiveRate;
  String get toolDiscountNetBeforeVat;
  String get toolDiscountFinalTotal;
  String get toolCashDrawerSubtitle;
  String get toolCashDrawerExpected;
  String get toolCashDrawerCounted;
  String get toolCashDrawerVariance;
  String get toolCashDrawerPieces;
  String get toolCashDrawerDenomination;
  String get toolCashDrawerCount;
  String get toolCashDrawerSubtotal;
  String get toolCashDrawerBalanced;
  String get toolCashDrawerSurplus;
  String get toolCashDrawerShortage;
  String get toolCurrencySubtitle;
  String get toolCurrencyFrom;
  String get toolCurrencyTo;
  String get toolCurrencySwap;
  String get toolCurrencyExchangeRate;
  String get toolCurrencyUseCustomRate;
  String get toolCurrencyConvertedResult;
  String get toolTapeSubtitle;
  String get toolTapeHistoryTitle;
  String get toolTapeEmpty;
  String get toolTapeClearHistory;
  String get toolTapeCopyAll;
  String get toolDepBeSubtitle;
  String get toolTabDepreciation;
  String get toolTabBreakEven;
  String get toolDepMethodStraightLine;
  String get toolDepMethodDeclining;
  String get toolDepAssetCost;
  String get toolDepSalvageValue;
  String get toolDepUsefulLife;
  String get toolDepBase;
  String get toolDepFirstYear;
  String get toolDepMonthlyAvg;
  String get toolDepYear;
  String get toolDepOpening;
  String get toolDepExpense;
  String get toolDepAccumulated;
  String get toolDepClosing;
  String get toolDepInvalidInput;
  String get toolBeFixedCosts;
  String get toolBeSellingPrice;
  String get toolBeVariableCost;
  String get toolBeTargetProfit;
  String get toolBeContributionMargin;
  String get toolBeUnits;
  String get toolBeRevenue;
  String get toolBeTargetUnits;
  String get toolBeTargetRevenue;
  String get toolBeNotViable;
  String get itemUnitsHelpTooltip;
  String get itemUnitsHelpTitle;
  String get itemUnitsHelpStep1Title;
  String get itemUnitsHelpStep1Body;
  String get itemUnitsHelpStep2Title;
  String get itemUnitsHelpStep2Body;
  String get itemUnitsHelpStep3Title;
  String get itemUnitsHelpStep3Body;
  String get itemUnitsHelpStep4Title;
  String get itemUnitsHelpStep4Body;
  String get itemUnitsHelpExampleTitle;
  String get itemUnitsHelpExampleBody;
  String get aiAutoFillButton;
  String get aiAutoFillLoading;
  String get aiAutoFillEnterNameFirst;
  String get aiAutoFillDialogTitle;
  String get aiAutoFillDialogSubtitle;
  String get aiAutoFillSourceGemini;
  String get aiAutoFillSourceOpenAi;
  String get aiAutoFillSourceOffline;
  String get aiAutoFillFallbackNotice;
  String get aiAutoFillAlreadyFilledHint;
  String get aiAutoFillApplySelected;
  String get aiAutoFillAppliedSuccess;
  String get aiAutoFillUndo;
  String get aiAutoFillUndone;
  String get aiAutoFillSelectEmptyOnly;
  String get aiAutoFillSelectAll;
  String get aiAutoFillFieldSubname;
  String get aiAutoFillFieldUsageStatus;
  String get aiAutoFillFieldPopularNames;
  String get aiAutoFillFieldDepartment;
  String get aiAutoFillFieldCategory;
  String get aiAutoFillFieldCompany;
  String get aiAutoFillFieldBrand;
  String get aiAutoFillFieldYear;
  String get aiAutoFillFieldShortDescription;
  String get aiAutoFillFieldFullDescription;
  String get aiAutoFillFieldUnits;
  String get aiAutoFillFieldColors;
  String get aiAutoFillFieldAdvantages;
  String get aiSettingsSectionTitle;
  String get aiSettingsSectionSubtitle;
  String get aiSettingsProviderLabel;
  String get aiSettingsProviderOffline;
  String get aiSettingsProviderGemini;
  String get aiSettingsProviderOpenAi;
  String get aiSettingsApiKeyLabel;
  String get aiSettingsApiKeyHint;
  String get aiSettingsModelLabel;
  String get aiSettingsBaseUrlLabel;
  String get aiSettingsSavedMessage;
  String get aiSettingsConfigureButton;
  String get aiSettingsSaveFailed;
  String get itemImportBannerTitle;
  String get itemImportBannerSubtitle;
  String get itemImportFromFileButton;
  String get itemImportPasteButton;
  String get itemImportFromExistingButton;
  String get itemImportDownloadTemplateButton;
  String get itemImportTemplateExcel;
  String get itemImportTemplateCsv;
  String get itemImportTemplateJson;
  String get itemImportTemplateSaved;
  String get itemImportTemplateSaveFailed;
  String get itemImportErrorReadFailed;
  String get itemImportErrorInvalidFile;
  String get itemImportErrorEmptyFile;
  String get itemImportErrorMissingColumns;
  String get itemImportPreviewTitle;
  String get itemImportSummaryTotal;
  String get itemImportSummaryReady;
  String get itemImportSummaryIssues;
  String get itemImportFilterAll;
  String get itemImportFilterReady;
  String get itemImportFilterIssues;
  String get itemImportFillFormButton;
  String get itemImportBulkSaveButton;
  String get itemImportIssueMissingName;
  String get itemImportIssueInvalidYear;
  String get itemImportIssueInvalidPrice;
  String get itemImportFormFilledSuccess;
  String get itemImportFormFilledUndone;
  String get itemImportBulkSuccessPrefix;
  String get itemImportBulkFailed;
  String get itemImportPasteTitle;
  String get itemImportPasteSubtitle;
  String get itemImportPasteHint;
  String get itemImportPasteAnalyzeButton;
  String get itemImportExistingTitle;
  String get itemImportExistingSearchHint;
  String get itemImportExistingEmpty;
  String get itemEditorAddTitle;
  String get itemEditorEditTitle;
  String get itemEditorSectionBasic;
  String get itemEditorSectionPopularNames;
  String get itemEditorSectionClassification;
  String get itemEditorSectionMedia;
  String get itemEditorSectionCompany;
  String get itemEditorSectionDescriptions;
  String get itemEditorSectionUnits;
  String get itemEditorSectionColors;
  String get itemEditorSectionAdvantages;
  String get itemEditorSectionBarcodes;
  String get itemEditorSave;
  String get itemEditorSaveChanges;
  String get saveAndNew;
  String get settingsExcelSectionTitle;
  String get settingsExcelSectionSubtitle;
  String get settingsItemsExcelTemplateTitle;
  String get settingsItemsExcelTemplateSubtitle;
  String get settingsPurchaseExcelTemplateTitle;
  String get settingsPurchaseExcelTemplateSubtitle;
  String get settingsExcelDownload;
  String get settingsExcelTemplateSaved;
  String get settingsExcelTemplateSaveFailed;
  String get dashboardTitle;
  String get dashboardLoadFailed;
  String get dashboardPeriodToday;
  String get dashboardPeriod7Days;
  String get dashboardPeriodThisMonth;
  String get dashboardPeriodAllTime;
  String get dashboardRefresh;
  String get dashboardSalesTotal;
  String get dashboardPurchaseTotal;
  String get dashboardUnitsSold;
  String get dashboardUnitsSoldNote;
  String get dashboardRecordedSalesNote;
  String get dashboardRecordedPurchasesNote;
  String get dashboardInventoryCostEstimate;
  String get dashboardInventoryEstimateNote;
  String get dashboardStockAlerts;
  String get dashboardLowStockItems;
  String get dashboardOutOfStockItems;
  String get dashboardAccountingDisclaimer;
  String get dashboardDateLabel;
  String get dashboardNoCurrentAlerts;
  String get dashboardOutOfStockAlert;
  String dashboardLowStockAlert(int quantity);
  String get dashboardRecentOperations;
  String get dashboardNoRecentOperations;
  String dashboardSaleOperation(String reference);
  String dashboardPurchaseOperation(String reference);
  String get dashboardWalkInCustomer;
  String get dashboardTodayNote;
  String dashboardNoteOutOfStock(int count);
  String dashboardNoteLowStock(int count);
  String get dashboardNoteHealthyStock;
  String get homePageTitle;
  String get homePageSubtitle;
  String get homeQuickAccessTitle;
  String get sectionHome;
  String get homeOverviewDisclaimer;
  String get homePublicInformationTitle;
  String get homeWeatherLabel;
  String get homeNextHolidayLabel;
  String get homeStoreLocationLabel;
  String get homeInformationUnavailable;
  String get homeNoUpcomingHoliday;
  String get homeWeatherClear;
  String get homeWeatherCloudy;
  String get homeWeatherFog;
  String get homeWeatherRain;
  String get homeWeatherSnow;
  String get homeWeatherThunderstorm;
  String get homeExchangeRateDisclaimer;
  String get homePublicInformationSources;
  String get homeCalendarTitle;
  String get homeCalendarPreviousMonth;
  String get homeCalendarNextMonth;
  String get toolCalendar;
  String calendarNotesForDate(String date);
  String get calendarNoteHint;
  String get calendarAddNote;
  String get calendarNoNotes;
  String get calendarDeleteNote;
  String get calendarNoteSaveError;
  String homeConfiguredExchangeRateLabel(String from, String to);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
