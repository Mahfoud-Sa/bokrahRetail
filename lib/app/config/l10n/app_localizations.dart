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
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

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
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en')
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
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {


  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar': return AppLocalizationsAr();
    case 'en': return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.'
  );
}
