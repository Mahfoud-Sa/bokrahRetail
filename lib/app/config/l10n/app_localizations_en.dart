// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Bokrah';

  @override
  String get items => 'Items';

  @override
  String get manufacturerCompany => 'Manufacturer company *';

  @override
  String get selectManufacturerCompany =>
      'Please select a manufacturer company';

  @override
  String get units => 'Units';

  @override
  String get categories => 'Categories';

  @override
  String get warehouses => 'Warehouses';

  @override
  String get users => 'Users';

  @override
  String get profile => 'Profile';

  @override
  String get settings => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get theme => 'Theme';

  @override
  String get dark => 'Dark';

  @override
  String get light => 'Light';

  @override
  String get system => 'System';

  @override
  String get welcomeHeading => 'Welcome! Hungry for something delicious?';

  @override
  String get welcomeSupporting => 'Sign in to order your favorite meals.';

  @override
  String get phoneNumber => 'Phone Number';

  @override
  String get phoneHint => '50 123 4567';

  @override
  String get countryCode => 'Country';

  @override
  String get searchCountry => 'Search country or code...';

  @override
  String get sendVerificationCode => 'Send verification code';

  @override
  String get termsAndPrivacyPrefix => 'By continuing, you agree to our ';

  @override
  String get termsOfService => 'Terms of Service';

  @override
  String get and => ' and ';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get invalidPhoneNumber => 'Please enter a valid phone number';

  @override
  String get verificationTitle => 'Verification Code';

  @override
  String get verificationSubtitle => 'We have sent a one-time code to';

  @override
  String get editPhone => 'Edit';

  @override
  String get verifyAndSignIn => 'Verify & sign in';

  @override
  String get didntReceiveCode => "Didn't receive the code?";

  @override
  String get resendCode => 'Resend code';

  @override
  String get resendInSeconds => 'Resend code in';

  @override
  String get invalidOtpError => 'Invalid verification code. Please try again.';

  @override
  String get expiredOtpError =>
      'Verification code has expired. Please request a new one.';

  @override
  String get rateLimitError =>
      'Too many attempts. Please wait before trying again.';

  @override
  String get networkError => 'Network error. Please check your connection.';

  @override
  String get enterCompleteCode => 'Please enter the complete verification code';

  @override
  String get termsOfServiceTitle => 'Terms of Service';

  @override
  String get termsOfServiceContent =>
      'Welcome to Bokrah Retail! By using our store point-of-sale and inventory management platform, you agree to accurate transaction processing, compliance with our store policies, and respectful interaction with all customer service features.';

  @override
  String get privacyPolicyTitle => 'Privacy Policy';

  @override
  String get privacyPolicyContent =>
      'We value your privacy. Your phone number is strictly used for authentication and real-time delivery status notifications.';

  @override
  String get close => 'Close';

  @override
  String get switchLanguage => 'العربية';

  @override
  String get testCredentialsHint =>
      'Demo Mode: Use code 123456 to sign in. Test codes: 000000 (invalid), 111111 (expired).';

  @override
  String get signIn => 'Sign In';

  @override
  String get email => 'Email';

  @override
  String get emailHint => 'you@example.com';

  @override
  String get password => 'Password';

  @override
  String get passwordHint => 'Enter your password';

  @override
  String get invalidEmail => 'Please enter a valid email address';

  @override
  String get passwordTooShort => 'Password must be at least 6 characters';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get forgotPasswordNotice =>
      'If an account exists, instructions have been sent.';

  @override
  String get invalidCredentialsError =>
      'Invalid credentials. Please verify your details.';

  @override
  String get signInWithEmail => 'Email';

  @override
  String get signInWithPhone => 'Phone Number';

  @override
  String get demoCredentialsNote =>
      'Demo: Any valid email/phone with password (min 6 chars) will succeed.';

  @override
  String get unitsManagementTitle => 'Units of Measurement';

  @override
  String get addUnit => 'Add Unit';

  @override
  String get editUnit => 'Edit Unit';

  @override
  String get deleteUnit => 'Delete Unit';

  @override
  String get unitName => 'Unit Name *';

  @override
  String get unitNameHint => 'e.g. Piece, Box, Kg';

  @override
  String get unitNameRequired => 'Please enter a unit name';

  @override
  String get unitNameDuplicate => 'A unit with this name already exists';

  @override
  String get conversionFactor => 'Conversion Factor *';

  @override
  String get conversionFactorHint => '1.0 for base unit';

  @override
  String get conversionFactorInvalid => 'Please enter a number greater than 0';

  @override
  String get unitBarcodes => 'Barcodes (optional, comma-separated)';

  @override
  String get searchUnitsHint => 'Search units by name, factor, or barcode...';

  @override
  String get totalUnits => 'Total Units';

  @override
  String get baseUnits => 'Base Units';

  @override
  String get packagingUnits => 'Packaging Units';

  @override
  String get baseUnitBadge => 'Base Unit';

  @override
  String get factorPrefix => 'Factor:';

  @override
  String get barcodesCountLabel => 'barcodes';

  @override
  String get noUnitsTitle => 'No units of measurement yet';

  @override
  String get noUnitsSubtitle =>
      'Add units (e.g. Piece, Box, Kg) to organize packaging and conversions';

  @override
  String get noMatchingUnits => 'No matching units found';

  @override
  String get tryAnotherSearch => 'Try a different search term';

  @override
  String get confirmDeleteUnitTitle => 'Confirm Delete Unit';

  @override
  String get confirmDeleteUnitMessage =>
      'Are you sure you want to delete this unit?';

  @override
  String get unitSavedSuccess => 'Unit saved successfully';

  @override
  String get unitUpdatedSuccess => 'Unit updated successfully';

  @override
  String get unitDeletedSuccess => 'Unit deleted successfully';

  @override
  String get unitActionFailed => 'Operation failed. Please try again.';

  @override
  String get measurementsLabel => 'Measurements';

  @override
  String get totalMeasurements => 'Measurements';

  @override
  String get allMeasurements => 'All';

  @override
  String get unassignedMeasurement => 'General';

  @override
  String get addMeasurement => 'Add Measurement';

  @override
  String get editMeasurement => 'Edit Measurement';

  @override
  String get deleteMeasurement => 'Delete Measurement';

  @override
  String get measurementName => 'Measurement Name *';

  @override
  String get measurementNameHint => 'e.g. Weight, Volume, Length, Count';

  @override
  String get measurementNameRequired => 'Please enter a measurement name';

  @override
  String get measurementDescription => 'Description (optional)';

  @override
  String get measurementDescriptionHint => 'e.g. Units for weighing bulk goods';

  @override
  String get selectMeasurement => 'Measurement';

  @override
  String get confirmDeleteMeasurementTitle => 'Confirm Delete Measurement';

  @override
  String get confirmDeleteMeasurementMessage =>
      'Are you sure you want to delete this measurement? Linked units will remain unassigned.';

  @override
  String get measurementSavedSuccess => 'Measurement saved successfully';

  @override
  String get measurementUpdatedSuccess => 'Measurement updated successfully';

  @override
  String get measurementDeletedSuccess => 'Measurement deleted successfully';

  @override
  String get unitSymbol => 'Symbol (optional)';

  @override
  String get unitSymbolHint => 'e.g. kg, g, L, m, pcs';

  @override
  String get isBaseUnitLabel => 'Base unit for this measurement (factor = 1)';

  @override
  String get manageItemUnitsTitle => 'Manage Item Units';

  @override
  String get pickSystemUnitTitle => 'Select from System Units';

  @override
  String get createCustomUnit => 'Create New Unit';

  @override
  String get noSystemUnitsAvailable => 'No system units defined yet';

  @override
  String get addUnitToItem => 'Add to Item';

  @override
  String get setAsBaseUnit => 'Set as Base';

  @override
  String get unitAlreadyAdded => 'This unit is already added to the item';

  @override
  String get noItemUnitsAdded => 'No units added yet';

  @override
  String get switchBaseUnitTitle => 'Switch Base Unit?';

  @override
  String get switchBaseUnitWarning =>
      "Another unit is already the base unit for this measurement. Switching will recalculate all sibling units' conversion factors so only this unit has factor = 1.";

  @override
  String get switchBaseUnitRatioLabel =>
      'How many of the current base unit equal 1 of this new base unit?';

  @override
  String get switchBaseUnitConfirm => 'Switch & Recalculate';

  @override
  String get cannotDeleteUnitAssigned =>
      'Cannot delete this unit because it is currently assigned to one or more items.';

  @override
  String get cannotDeleteBaseUnitWithDependents =>
      'Cannot delete this base unit while other units in the same measurement depend on it. Switch the base unit or delete dependent units first.';

  @override
  String get cannotDeleteMeasurementAssigned =>
      'Cannot delete this measurement because its units are currently assigned to one or more items.';

  @override
  String get cannotDeleteMeasurementWithDependents =>
      'Cannot delete this measurement while it has a base unit with dependent units. Remove dependent units first.';

  @override
  String get itemBaseUnitBadge => 'Item Base Unit';

  @override
  String get relativeToItemBaseHint => 'Factor relative to item base unit';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get retry => 'Retry';

  @override
  String get departmentsManagementTitle => 'Departments Management';

  @override
  String get addDepartment => 'Add Department';

  @override
  String get addDepartmentTitle => 'Add New Department';

  @override
  String get editDepartment => 'Edit Department';

  @override
  String get deleteDepartment => 'Delete Department';

  @override
  String get departmentBasicInfo => 'Basic Information (Required)';

  @override
  String get departmentAdditionalDetails => 'Description & Additional Details';

  @override
  String get departmentName => 'Department Name *';

  @override
  String get departmentNameHint => 'e.g. Electronics, Clothing, Groceries';

  @override
  String get departmentNameRequired => 'Please enter a department name';

  @override
  String get departmentCode => 'Department Code (Optional)';

  @override
  String get departmentCodeHint => 'e.g. DEPT-ELEC or PHONE';

  @override
  String get departmentDescription => 'Department Description (Optional)';

  @override
  String get departmentDescriptionHint =>
      'Description of products and items in this department';

  @override
  String get searchDepartmentsHint => 'Search departments by name or code...';

  @override
  String get saveDepartment => 'Save Department';

  @override
  String get saveChanges => 'Save Changes';

  @override
  String get departmentAddedSuccess => 'Department added successfully';

  @override
  String get departmentUpdatedSuccess => 'Department updated successfully';

  @override
  String get departmentDeletedSuccess => 'Department deleted successfully';

  @override
  String get departmentSaveError => 'Error saving department';

  @override
  String get departmentDeleteError => 'Error deleting department';

  @override
  String get confirmDeleteDepartmentTitle => 'Confirm Delete Department';

  @override
  String get confirmDeleteDepartmentMessage =>
      'Are you sure you want to delete this department?';

  @override
  String get departmentItemsCountLabel => 'items';

  @override
  String get noDepartmentsTitle => 'No departments registered yet';

  @override
  String get noDepartmentsSubtitle =>
      'Create departments to classify and organize items accurately';

  @override
  String get noMatchingDepartments => 'No matching departments found';

  @override
  String get viewDepartmentItems => 'View Items';

  @override
  String get addItemInDepartment => 'Add Item in Department';

  @override
  String get totalDepartments => 'Total Departments';

  @override
  String get linkedItemsCount => 'Linked Items';

  @override
  String get itemColorsSectionTitle => 'Available Colors';

  @override
  String get itemColorsAddLabel => 'Add a color';

  @override
  String get itemColorsAddHint => 'e.g. Black, Silver, Navy Blue';

  @override
  String get itemColorsAddButton => 'Add';

  @override
  String get itemColorsEmpty => 'No colors added yet';

  @override
  String get itemColorsPresetsLabel => 'Common colors:';

  @override
  String get itemColorsSelectedLabel => 'Selected colors:';

  @override
  String get itemPopularNamesSectionTitle => 'Popular / Public Names';

  @override
  String get itemPopularNamesAddLabel => 'Add a popular name';

  @override
  String get itemPopularNamesAddHint =>
      'e.g. Fast charger, Type-C cable, Original adapter';

  @override
  String get itemPopularNamesAddButton => 'Add';

  @override
  String get itemPopularNamesEmpty => 'No popular names added yet';

  @override
  String get settingsPageTitle => 'Settings & Appearance';

  @override
  String get settingsAppearanceSectionTitle => 'Appearance & Language';

  @override
  String get settingsThemeLabel => 'Theme';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsThemeHighContrast => 'High Contrast';

  @override
  String get settingsLanguageLabel => 'Language';

  @override
  String get settingsLanguageArabic => 'العربية';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get customAppIconSectionTitle => 'Custom App Icon';

  @override
  String get customAppIconSectionSubtitle =>
      'Personalize the Windows application icon for this workstation across the Taskbar, Desktop, Start Menu, and File Explorer.';

  @override
  String get customAppIconDropZoneTitle =>
      'Drag & drop an image here, or click to browse';

  @override
  String get customAppIconDropZoneSubtitle =>
      'Supported formats: PNG, JPG, JPEG, ICO (max 10 MB)';

  @override
  String get customAppIconPreviewLabel => 'Live Square Preview';

  @override
  String get customAppIconActiveLabel => 'Active Custom Icon';

  @override
  String get customAppIconDefaultLabel => 'Default Bokrah Icon';

  @override
  String get customAppIconApplyButton => 'Apply Icon';

  @override
  String get customAppIconResetButton => 'Reset to Default';

  @override
  String get customAppIconReplaceButton => 'Choose Another Image';

  @override
  String get customAppIconTaskbarNote =>
      'Note: If Bokrah Retail is already pinned to the Windows Taskbar, you may need to unpin and repin it for Windows to refresh the cached taskbar icon.';

  @override
  String get customAppIconConfirmApplyTitle => 'Restart Required';

  @override
  String get customAppIconConfirmApplyMessage =>
      'Bokrah Retail needs to close briefly to update the Windows executable icon and refresh the icon cache, then it will reopen automatically.';

  @override
  String get customAppIconConfirmResetTitle => 'Reset to Default Icon';

  @override
  String get customAppIconConfirmResetMessage =>
      'Bokrah Retail will restore the original default icon and restart automatically.';

  @override
  String get customAppIconConfirmAction => 'Confirm & Restart';

  @override
  String get customAppIconCancelAction => 'Cancel';

  @override
  String get customAppIconErrorUnsupported =>
      'Unsupported file format. Please choose a PNG, JPG, JPEG, or ICO image.';

  @override
  String get customAppIconErrorTooLarge =>
      'The selected image exceeds the 10 MB size limit.';

  @override
  String get customAppIconErrorInvalidImage =>
      'Could not read the selected image file. Please try another file.';

  @override
  String get customAppIconErrorNotWritable =>
      'Cannot update the application icon because the install folder is read-only. Reinstall in a user-writable folder or run as Administrator.';

  @override
  String get customAppIconErrorHelperMissing =>
      'The Windows icon updater helper was not found next to the application executable.';

  @override
  String get customAppIconErrorPatchFailed =>
      'Failed to update the application icon. The original executable was restored.';

  @override
  String get customAppIconErrorUnknown =>
      'An unexpected error occurred while updating the application icon.';

  @override
  String get customAppIconSuccessBanner =>
      'Application icon updated successfully.';

  @override
  String get customAppIconUpdateReapplyTitle =>
      'Custom App Icon Reset by App Update';

  @override
  String get customAppIconUpdateReapplyMessage =>
      'Your saved custom icon was replaced during the latest App Update. Would you like to re-apply it now?';

  @override
  String get customAppIconUpdateReapplyAction => 'Re-apply & Restart';

  @override
  String get customAppIconDismissAction => 'Dismiss';

  @override
  String get notifications => 'Notifications';

  @override
  String get updateAvailable => 'Update Available';

  @override
  String get updateAvailableTooltip => 'New version available';

  @override
  String get myProfile => 'My Profile';

  @override
  String get storeProfile => 'Store Profile';

  @override
  String get appearance => 'Appearance';

  @override
  String get appInformation => 'App Information';

  @override
  String get signOut => 'Sign Out';

  @override
  String get createAccount => 'Create Account';

  @override
  String get accountMenuTooltip => 'Account menu';

  @override
  String get sectionAccounting => 'Accounting & Finance';

  @override
  String get sectionInventory => 'Inventory & Operations';

  @override
  String get sectionSystem => 'System & Settings';

  @override
  String get syncStatusSynced => 'Synced';

  @override
  String get syncStatusSyncing => 'Syncing...';

  @override
  String get syncStatusOffline => 'Offline';

  @override
  String get syncStatusPending => 'Pending';

  @override
  String get syncStatusConflict => 'Conflict';

  @override
  String get syncStatusGuest => 'Guest Mode';

  @override
  String get noNewNotifications => 'No new notifications';

  @override
  String get noNewNotificationsSubtitle =>
      "You're all caught up. Important store alerts and updates will appear here.";

  @override
  String get warehousesManagementTitle => 'Warehouses Management';

  @override
  String get addWarehouse => 'Add Warehouse';

  @override
  String get editWarehouse => 'Edit Warehouse';

  @override
  String get deleteWarehouse => 'Delete Warehouse';

  @override
  String get warehouseName => 'Warehouse Name *';

  @override
  String get warehouseNameHint => 'e.g. Main Warehouse, Branch Store, Showroom';

  @override
  String get warehouseNameRequired => 'Please enter a warehouse name';

  @override
  String get warehouseCode => 'Warehouse Code (Optional)';

  @override
  String get warehouseCodeHint => 'e.g. WH-001';

  @override
  String get warehouseCodeDuplicate =>
      'A warehouse with this code already exists';

  @override
  String get warehouseTypeLabel => 'Warehouse Type';

  @override
  String get warehouseTypeMain => 'Main';

  @override
  String get warehouseTypeBranch => 'Branch';

  @override
  String get warehouseTypePos => 'Point of Sale';

  @override
  String get warehouseTypeStorage => 'Storage';

  @override
  String get warehouseAddress => 'Location / Address';

  @override
  String get warehouseAddressHint => 'Street, district, floor, or aisle';

  @override
  String get warehouseManager => 'Warehouse Manager';

  @override
  String get warehouseManagerHint => 'Responsible staff member name';

  @override
  String get warehousePhone => 'Contact Phone';

  @override
  String get warehousePhoneHint => 'e.g. 050 123 4567';

  @override
  String get warehouseNotes => 'Notes (Optional)';

  @override
  String get warehouseNotesHint =>
      'Additional details or operating instructions';

  @override
  String get warehouseIsDefault => 'Set as Default Warehouse';

  @override
  String get warehouseIsDefaultSubtitle =>
      'Used as the primary location for sales and inventory';

  @override
  String get warehouseIsActive => 'Active';

  @override
  String get warehouseActiveStatus => 'Active';

  @override
  String get warehouseInactiveStatus => 'Inactive';

  @override
  String get warehouseDefaultBadge => 'Default';

  @override
  String get setAsDefaultWarehouse => 'Set as Default';

  @override
  String get searchWarehousesHint =>
      'Search warehouses by name, code, manager, or address...';

  @override
  String get filterAll => 'All';

  @override
  String get totalWarehouses => 'Total Warehouses';

  @override
  String get activeWarehouses => 'Active Warehouses';

  @override
  String get defaultWarehouseLabel => 'Default Warehouse';

  @override
  String get noWarehousesTitle => 'No warehouses defined yet';

  @override
  String get noWarehousesSubtitle =>
      'Define your main and branch warehouses to organize stock locations';

  @override
  String get noMatchingWarehouses => 'No matching warehouses found';

  @override
  String get confirmDeleteWarehouseTitle => 'Confirm Delete Warehouse';

  @override
  String get confirmDeleteWarehouseMessage =>
      'Are you sure you want to delete this warehouse?';

  @override
  String get warehouseSavedSuccess => 'Warehouse saved successfully';

  @override
  String get warehouseUpdatedSuccess => 'Warehouse updated successfully';

  @override
  String get warehouseDeletedSuccess => 'Warehouse deleted successfully';

  @override
  String get warehouseDefaultUpdated => 'Default warehouse updated';

  @override
  String get warehouseActionFailed => 'Operation failed. Please try again.';

  @override
  String get warehouseAdminRequiredTitle => 'Admin Permission Required';

  @override
  String get warehouseAdminRequiredMessage =>
      'Only administrators or store owners with warehouse management permission can define, edit, or delete warehouses.';

  @override
  String get warehouseDetailsTitle => 'Warehouse Details';

  @override
  String get warehouseStatisticsTitle => 'Inventory Statistics';

  @override
  String get warehouseItemsSectionTitle => 'Items in Warehouse';

  @override
  String get warehouseTotalItems => 'Total Items';

  @override
  String get warehouseTotalQuantity => 'Total Units';

  @override
  String get warehouseRetailValue => 'Retail Value';

  @override
  String get warehouseCostValue => 'Cost Value';

  @override
  String get warehouseEstimatedProfit => 'Est. Profit';

  @override
  String get warehouseStockHealth => 'Stock Health';

  @override
  String get warehouseInStock => 'In Stock';

  @override
  String get warehouseLowStock => 'Low Stock';

  @override
  String get warehouseOutOfStock => 'Out of Stock';

  @override
  String get warehouseSearchItemsHint =>
      'Search items by name, brand, or barcode...';

  @override
  String get warehouseNoItemsTitle => 'No items in this warehouse yet';

  @override
  String get warehouseNoItemsSubtitle =>
      'Assign items to this warehouse to track quantities and stock value here';

  @override
  String get warehouseAssignItems => 'Assign Items';

  @override
  String get warehouseAssignItemsTitle => 'Assign Items to Warehouse';

  @override
  String get warehouseAssignItemsEmpty =>
      'All catalog items are already assigned to this warehouse';

  @override
  String get warehouseAssignItemsSuccess =>
      'Items assigned to warehouse successfully';

  @override
  String get warehouseRemoveFromWarehouse => 'Remove from warehouse';

  @override
  String get warehouseUnitPriceLabel => 'Unit Price';

  @override
  String get warehouseStockValueLabel => 'Stock Value';

  @override
  String get warehouseQuantityLabel => 'Qty';

  @override
  String get posTitle => 'Point of Sale';

  @override
  String get posSubtitle =>
      'Sell items, scan barcodes, and issue retail tax receipts';

  @override
  String get posSearchHint => 'Search items by name, brand, or scan barcode...';

  @override
  String get posAllItems => 'All';

  @override
  String get posInStockOnly => 'In Stock';

  @override
  String get posCartTitle => 'Current Sale';

  @override
  String get posEmptyCartTitle => 'Cart is empty';

  @override
  String get posEmptyCartSubtitle =>
      'Select items from the catalog or scan a barcode to start a sale';

  @override
  String get posClearCart => 'Clear Cart';

  @override
  String get posClearCartConfirmTitle => 'Clear Cart?';

  @override
  String get posClearCartConfirmMessage =>
      'Remove all items from the current sale?';

  @override
  String get posSubtotal => 'Subtotal';

  @override
  String get posDiscount => 'Discount';

  @override
  String get posDiscountHint => '0.00';

  @override
  String get posTax => 'VAT';

  @override
  String get posGrandTotal => 'Total';

  @override
  String get posCheckout => 'Checkout';

  @override
  String get posCheckoutTitle => 'Cash Checkout';

  @override
  String get posPaymentMethod => 'Payment Method';

  @override
  String get posPaymentCash => 'Cash';

  @override
  String get posAmountReceived => 'Cash Received';

  @override
  String get posExactAmount => 'Exact';

  @override
  String get posChangeDue => 'Change Due';

  @override
  String get posAmountShort => 'Amount Short';

  @override
  String get posCustomerNameOptional => 'Customer Name (Optional)';

  @override
  String get posNotesOptional => 'Notes (Optional)';

  @override
  String get posCompleteSale => 'Complete Sale';

  @override
  String get posSaleCompletedSuccess => 'Sale completed successfully';

  @override
  String get posOutOfStockMessage => 'This item is out of stock';

  @override
  String get posStockLimitReached => 'Maximum available stock reached';

  @override
  String get posBarcodeNotFound => 'No item found for this barcode';

  @override
  String get posInsufficientPayment =>
      'Cash received must cover the total amount';

  @override
  String get posStockChangedError =>
      'Insufficient stock available for one or more items';

  @override
  String get posSaleFailedError =>
      'Could not complete the sale. Please try again.';

  @override
  String get posNoCatalogItemsTitle => 'No items in catalog';

  @override
  String get posNoCatalogItemsSubtitle =>
      'Add items to your inventory first to start selling';

  @override
  String get posNoMatchingItems => 'No matching items found';

  @override
  String get posItemsCountLabel => 'Items';

  @override
  String get posStockLeft => 'In stock';

  @override
  String get posReceiptTitle => 'Retail Tax Receipt';

  @override
  String get posReceiptNumber => 'Receipt #';

  @override
  String get posReceiptDate => 'Date';

  @override
  String get posReceiptCashier => 'Operator';

  @override
  String get posReceiptCustomer => 'Customer';

  @override
  String get posReceiptTaxNumber => 'VAT No.';

  @override
  String get posReceiptCrNumber => 'CR No.';

  @override
  String get posReceiptNewSale => 'New Sale';

  @override
  String get salesHistoryTitle => 'Sales & Transactions';

  @override
  String get salesHistorySubtitle =>
      'Review completed retail sales and tax receipts';

  @override
  String get salesHistorySearchHint =>
      'Search by receipt #, customer, or item...';

  @override
  String get salesHistoryOpenPos => 'New Sale (POS)';

  @override
  String get salesHistoryTotalSales => 'Completed Sales';

  @override
  String get salesHistoryTotalRevenue => 'Total Revenue';

  @override
  String get salesHistoryItemsSold => 'Units Sold';

  @override
  String get salesHistoryEmptyTitle => 'No sales recorded yet';

  @override
  String get salesHistoryEmptySubtitle =>
      'Completed sales from Point of Sale will appear here';

  @override
  String get salesHistoryNoMatches => 'No matching sales found';

  @override
  String get salesHistoryViewReceipt => 'View Receipt';

  @override
  String get purchaseInvoicesTitle => 'Purchase Invoices';

  @override
  String get purchaseInvoicesSubtitle =>
      'Receive inventory from suppliers into your warehouses';

  @override
  String get purchaseNewInvoice => 'New Purchase Invoice';

  @override
  String get purchaseSearchHint =>
      'Search by invoice #, supplier, warehouse, or item...';

  @override
  String get purchaseTotalInvoices => 'Purchase Invoices';

  @override
  String get purchaseTotalSpent => 'Total Purchases';

  @override
  String get purchaseTotalUnits => 'Units Received';

  @override
  String get purchaseEmptyTitle => 'No purchase invoices yet';

  @override
  String get purchaseEmptySubtitle =>
      'Create a purchase invoice to receive stock from suppliers and update item costs';

  @override
  String get purchaseNoMatches => 'No matching purchase invoices found';

  @override
  String get purchaseViewDetails => 'View Invoice';

  @override
  String get purchaseSupplierSectionTitle => 'Supplier & Warehouse';

  @override
  String get purchaseSupplierName => 'Supplier Name';

  @override
  String get purchaseSupplierNameRequired => 'Supplier name is required';

  @override
  String get purchaseSupplierPhone => 'Supplier Phone (Optional)';

  @override
  String get purchaseSupplierInvoiceNumber => 'Supplier Invoice # (Optional)';

  @override
  String get purchaseTargetWarehouse => 'Target Warehouse';

  @override
  String get purchaseWarehouseRequired => 'Select a target warehouse';

  @override
  String get purchaseNoWarehousesWarning =>
      'No active warehouses found. Create a warehouse first to receive stock.';

  @override
  String get purchasePaymentStatus => 'Payment Status';

  @override
  String get purchaseStatusPaid => 'Paid';

  @override
  String get purchaseStatusUnpaid => 'Unpaid';

  @override
  String get purchaseStatusPartial => 'Partial';

  @override
  String get purchaseItemsSectionTitle => 'Purchased Items';

  @override
  String get purchaseAddItemButton => 'Add Item';

  @override
  String get purchaseSelectItemTitle => 'Select Catalog Item';

  @override
  String get purchaseNoCatalogItems =>
      'No catalog items available. Add items to the catalog first.';

  @override
  String get purchaseNoLinesYet =>
      'No items added yet. Tap Add Item to select products for this invoice.';

  @override
  String get purchaseQuantityLabel => 'Qty';

  @override
  String get purchaseUnitCostLabel => 'Unit Cost';

  @override
  String get purchaseSellPriceLabel => 'Sell Price (Optional)';

  @override
  String get purchaseLineTotalLabel => 'Line Total';

  @override
  String get purchaseApplyTax => 'Apply VAT';

  @override
  String get purchaseSaveInvoice => 'Save Purchase Invoice';

  @override
  String get purchaseSavedSuccess => 'Purchase invoice saved and stock updated';

  @override
  String get purchaseMissingItemsError =>
      'Add at least one item with quantity greater than 0';

  @override
  String get purchaseInvalidLineError =>
      'Please enter valid quantity and unit cost for all items';

  @override
  String get purchaseSaveFailedError =>
      'Could not save purchase invoice. Please try again.';

  @override
  String get purchaseInvoiceNumberLabel => 'Invoice #';

  @override
  String get purchaseDetailsTitle => 'Purchase Invoice Details';

  @override
  String get currenciesTitle => 'Currencies';

  @override
  String get currenciesSubtitle =>
      'Manage main currencies and exchange rates (Yemeni & Saudi Riyal)';

  @override
  String get currencyPrimaryLabel => 'Primary Currency';

  @override
  String get currencySecondaryLabel => 'Secondary Currency';

  @override
  String get currencyActiveLabel => 'Active';

  @override
  String get currencyInactiveLabel => 'Inactive';

  @override
  String get currencyExchangeRateLabel => 'Exchange Rate';

  @override
  String get currencySetPrimary => 'Set as Primary';

  @override
  String get currencyEditRate => 'Edit Exchange Rate';

  @override
  String get currencyAddButton => 'Add Currency';

  @override
  String get currencyAddTitle => 'Add New Currency';

  @override
  String get currencyCodeLabel => 'Currency Code (ISO)';

  @override
  String get currencyNameArLabel => 'Arabic Name';

  @override
  String get currencyNameEnLabel => 'English Name';

  @override
  String get currencySymbolArLabel => 'Arabic Symbol';

  @override
  String get currencySymbolEnLabel => 'English Symbol';

  @override
  String get currencyRateToBaseLabel => 'Exchange Rate to Primary';

  @override
  String get currencyConverterTitle => 'Quick Currency Converter';

  @override
  String get currencyAmountLabel => 'Amount';

  @override
  String get currencyFromLabel => 'From';

  @override
  String get currencyToLabel => 'To';

  @override
  String get currencyConvertedResult => 'Converted Result';

  @override
  String get currencyResetDefaults => 'Reset Defaults';

  @override
  String get currencySavedSuccess => 'Currency saved successfully';

  @override
  String get currencyRateUpdatedSuccess => 'Exchange rate updated successfully';

  @override
  String get currencyPrimaryUpdatedSuccess =>
      'Primary currency updated successfully';

  @override
  String get currencyInvalidRateError =>
      'Please enter a valid exchange rate greater than 0';

  @override
  String get currencyInvalidCodeError =>
      'Please enter a valid currency code (e.g. USD)';

  @override
  String get currencySelectLabel => 'Currency';

  @override
  String get currencyEquivalentLabel => 'Equivalent';

  @override
  String get currencyMainBadge => 'Main Currency';

  @override
  String get currencyDeleteConfirm => 'Delete this currency?';

  @override
  String get currencyActiveCountLabel => 'Active Currencies';

  @override
  String get purchaseGridItemNameColumn => 'Item Name';

  @override
  String get purchaseGridUnitColumn => 'Unit';

  @override
  String get purchaseGridPriceColumn => 'Purchase Price';

  @override
  String get purchaseGridDeleteColumn => 'Delete';

  @override
  String get purchaseGridItemHint => 'Search item or scan barcode...';

  @override
  String get purchaseGridStockLabel => 'Stock';

  @override
  String get purchaseGridNoUnits => 'Base';

  @override
  String get purchaseGridShortcutsHint =>
      'Enter: Next row · Tab: Next field · Ctrl+Backspace: Delete row · Ctrl+S: Save';

  @override
  String get purchaseGridAddRow => 'Add Row';

  @override
  String get purchaseGridMoreDetails => 'More Details';

  @override
  String get scanBarcodeTitle => 'Scan Barcode';

  @override
  String get scanBarcodeDesktopHint =>
      'Scan with a USB barcode scanner or type the code and press Enter';

  @override
  String get scanBarcodeConfirm => 'Apply';

  @override
  String get suppliersTitle => 'Suppliers';

  @override
  String get suppliersSubtitle =>
      'Manage store suppliers, contact details, tax info, and purchase history';

  @override
  String get supplierAddButton => 'Add Supplier';

  @override
  String get supplierAddTitle => 'Add New Supplier';

  @override
  String get supplierEditTitle => 'Edit Supplier';

  @override
  String get supplierDetailsTitle => 'Supplier Details';

  @override
  String get supplierSearchHint =>
      'Search by name, code, phone, email, or tax #...';

  @override
  String get supplierFilterAll => 'All';

  @override
  String get supplierFilterActive => 'Active';

  @override
  String get supplierFilterInactive => 'Inactive';

  @override
  String get supplierTotalCount => 'Total Suppliers';

  @override
  String get supplierActiveCount => 'Active Suppliers';

  @override
  String get supplierLinkedInvoicesCount => 'Linked Invoices';

  @override
  String get supplierEmptyTitle => 'No suppliers yet';

  @override
  String get supplierEmptySubtitle =>
      'Add your suppliers so you can link them to purchase invoices and track procurement history';

  @override
  String get supplierNoMatches => 'No suppliers match your search or filter';

  @override
  String get supplierArabicName => 'Arabic Name';

  @override
  String get supplierEnglishName => 'English Name';

  @override
  String get supplierNameRequired => 'Please enter at least one supplier name';

  @override
  String get supplierCode => 'Supplier Code';

  @override
  String get supplierContactPerson => 'Contact Person';

  @override
  String get supplierPhone => 'Phone';

  @override
  String get supplierEmail => 'Email';

  @override
  String get supplierAddress => 'Address';

  @override
  String get supplierTaxNumber => 'Tax / VAT Number';

  @override
  String get supplierCommercialReg => 'Commercial Registration (CR)';

  @override
  String get supplierNotes => 'Notes';

  @override
  String get supplierStatusActive => 'Active';

  @override
  String get supplierStatusInactive => 'Inactive';

  @override
  String get supplierActivate => 'Activate';

  @override
  String get supplierDeactivate => 'Deactivate';

  @override
  String get supplierDeleteTitle => 'Delete Supplier';

  @override
  String get supplierDeleteConfirm =>
      'Are you sure you want to permanently delete this supplier?';

  @override
  String get supplierDeleteLinkedWarning =>
      'This supplier has linked purchase invoices. Deleting the supplier will keep existing invoices intact.';

  @override
  String get supplierSavedSuccess => 'Supplier saved successfully';

  @override
  String get supplierUpdatedSuccess => 'Supplier updated successfully';

  @override
  String get supplierDeletedSuccess => 'Supplier deleted successfully';

  @override
  String get supplierSaveFailed => 'Failed to save supplier';

  @override
  String get supplierAdminRequiredTitle => 'Admin Permission Required';

  @override
  String get supplierAdminRequiredMessage =>
      'Only a System Admin or Store Owner can add, edit, or delete suppliers.';

  @override
  String get supplierReadOnlyNotice =>
      'View-only mode: Admin access is required to manage suppliers';

  @override
  String get supplierPurchaseHistoryTitle => 'Purchase History';

  @override
  String get supplierNoPurchaseHistory =>
      'No purchase invoices recorded for this supplier yet';

  @override
  String get supplierTotalPurchases => 'Total Purchases';

  @override
  String get supplierUnpaidInvoices => 'Unpaid / Partial';

  @override
  String get supplierSelectFromDirectory => 'Select from Suppliers';

  @override
  String get supplierClearSelection => 'Clear linked supplier';

  @override
  String get supplierLinkedBadge => 'Linked Supplier';

  @override
  String get supplierNoActiveSuppliers => 'No active suppliers in directory';

  @override
  String get helpMenuTooltip => 'Help';

  @override
  String get keyboardShortcuts => 'Keyboard Shortcuts';

  @override
  String get keyboardShortcutsSubtitle =>
      'Quickly navigate and control Bokrah Retail using your keyboard';

  @override
  String get shortcutsGroupGeneral => 'General';

  @override
  String get shortcutsGroupNavigation => 'Navigation';

  @override
  String get shortcutOpenShortcuts => 'Show keyboard shortcuts';

  @override
  String get shortcutOpenSettings => 'Open settings';

  @override
  String get shortcutCloseDialog => 'Close dialog or menu';

  @override
  String get shortcutNextField => 'Move to next field';

  @override
  String get shortcutPrevField => 'Move to previous field';

  @override
  String get shortcutGoDashboard => 'Go to Dashboard';

  @override
  String get shortcutGoPos => 'Go to Point of Sale (POS)';

  @override
  String get shortcutGoItems => 'Go to Items Catalogue';

  @override
  String get shortcutGoPurchases => 'Go to Purchase Invoices';

  @override
  String get purchaseSupplierRequired => 'Please select a supplier';

  @override
  String get purchaseFilterAllSuppliers => 'All Suppliers';

  @override
  String get purchaseSupplierFilterLabel => 'Supplier';

  @override
  String get coaTitle => 'Chart of Accounts';

  @override
  String get coaSubtitle =>
      'Manage hierarchical accounting structure, header groups, and posting accounts';

  @override
  String get coaSearchHint =>
      'Search by account code or name (Arabic / English)...';

  @override
  String get coaAddRootAccount => 'Add Root Account';

  @override
  String get coaAddSubAccount => 'Add Sub-account';

  @override
  String get coaEditAccount => 'Edit Account';

  @override
  String get coaDeleteAccount => 'Delete Account';

  @override
  String get coaDeactivateAccount => 'Deactivate Account';

  @override
  String get coaActivateAccount => 'Activate Account';

  @override
  String get coaMoveAccount => 'Move / Re-parent';

  @override
  String get coaExpandAll => 'Expand All';

  @override
  String get coaCollapseAll => 'Collapse All';

  @override
  String get coaShowInactive => 'Show Inactive';

  @override
  String get coaFilterAllTypes => 'All Categories';

  @override
  String get coaTypeAsset => 'Assets';

  @override
  String get coaTypeLiability => 'Liabilities';

  @override
  String get coaTypeEquity => 'Equity';

  @override
  String get coaTypeRevenue => 'Revenues';

  @override
  String get coaTypeExpense => 'Expenses';

  @override
  String get coaNormalDebit => 'Debit';

  @override
  String get coaNormalCredit => 'Credit';

  @override
  String get coaHeaderBadge => 'Header';

  @override
  String get coaPostingBadge => 'Posting';

  @override
  String get coaInactiveBadge => 'Inactive';

  @override
  String get coaHasTransactionsBadge => 'Has Entries';

  @override
  String get coaCodeLabel => 'Account Code';

  @override
  String get coaCodeHelper => 'Auto-suggested sequentially from parent account';

  @override
  String get coaNameArLabel => 'Account Name (Arabic)';

  @override
  String get coaNameEnLabel => 'Account Name (English)';

  @override
  String get coaParentLabel => 'Parent Account';

  @override
  String get coaRootLevelLabel => 'Root Category (Level 1)';

  @override
  String get coaAccountTypeLabel => 'Account Category';

  @override
  String get coaNormalBalanceLabel => 'Normal Balance';

  @override
  String get coaInheritedFromParent => 'Automatically inherited from parent';

  @override
  String get coaClassificationLabel => 'Account Classification';

  @override
  String get coaHeaderHint =>
      'Cannot receive direct journal entries — groups sub-accounts';

  @override
  String get coaPostingHint =>
      'Accepts direct journal entries and financial postings';

  @override
  String get coaActiveLabel => 'Account Active';

  @override
  String get coaNewParentLabel => 'Select New Parent Account';

  @override
  String get coaMoveWarning =>
      'The account and its sub-accounts will be moved, updating levels and inherited classification.';

  @override
  String get coaDeleteConfirmTitle => 'Confirm Account Deletion';

  @override
  String get coaDeleteConfirmMessage =>
      'Are you sure you want to permanently delete this account? This action cannot be undone.';

  @override
  String get coaNoAccountsFound => 'No accounts match your search or filter';

  @override
  String get coaAccountCreated => 'Account created successfully';

  @override
  String get coaAccountUpdated => 'Account updated successfully';

  @override
  String get coaAccountDeleted => 'Account deleted successfully';

  @override
  String get coaAccountMoved => 'Account moved successfully';

  @override
  String get coaErrDuplicateCode =>
      'Account code already exists. Please use a unique code.';

  @override
  String get coaErrEmptyCode => 'Please enter an account code.';

  @override
  String get coaErrEmptyName =>
      'Please enter an account name in Arabic or English.';

  @override
  String get coaErrParentNotFound => 'Parent account was not found.';

  @override
  String get coaErrParentIsPosting =>
      'Cannot add a sub-account under a Posting account. Choose a Header account.';

  @override
  String get coaErrAccountNotFound => 'Account was not found.';

  @override
  String get coaErrDeleteHasChildren =>
      'Cannot delete an account that has child accounts.';

  @override
  String get coaErrDeleteHasTransactions =>
      'Cannot delete an account with linked journal entries. Deactivate it instead.';

  @override
  String get coaErrConvertPostingWithTx =>
      'Cannot convert a Posting account with existing transactions into a Header account.';

  @override
  String get coaErrConvertHeaderWithChildren =>
      'Cannot convert a Header account with child accounts into a Posting account.';

  @override
  String get coaErrConvertRootToPosting =>
      'Root accounts must remain Header accounts.';

  @override
  String get coaErrReparentCycle =>
      'Cannot move an account into itself or one of its descendants.';

  @override
  String get coaErrReparentCrossRootTx =>
      'Cannot move an account with transactions across different root categories.';

  @override
  String get coaErrGeneric =>
      'An unexpected error occurred while processing the account.';

  @override
  String get onboardingSkipForNow => 'Skip for now';

  @override
  String get onboardingOptionalStepNotice =>
      'This step is optional. You can explore the app now and add your store details later from the dashboard.';

  @override
  String get docDesignerTitle => 'Document Designer & Templates';

  @override
  String get docDesignerSubtitle =>
      'Customize invoice layouts, product name composition, and workstation printer bindings';

  @override
  String get docDesignerDocType => 'Document Type';

  @override
  String get docDesignerSalesInvoice => 'Sales Invoice / Tax Receipt';

  @override
  String get docDesignerPurchaseInvoice => 'Purchase Invoice';

  @override
  String get docDesignerTemplate => 'Template';

  @override
  String get docDesignerTemplateName => 'Template Name';

  @override
  String get docDesignerSaveTemplate => 'Save Template';

  @override
  String get docDesignerSavedSuccess => 'Template saved successfully';

  @override
  String get docDesignerDuplicate => 'Duplicate';

  @override
  String get docDesignerDuplicatePrompt => 'New template name';

  @override
  String get docDesignerSetDefault => 'Set as Store Default';

  @override
  String get docDesignerDefaultBadge => 'Default';

  @override
  String get docDesignerResetDefaults => 'Reset Defaults';

  @override
  String get docDesignerDeleteTemplate => 'Delete Template';

  @override
  String get docDesignerTabSections => 'Sections';

  @override
  String get docDesignerTabHeader => 'Header';

  @override
  String get docDesignerTabProductName => 'Product Name';

  @override
  String get docDesignerTabColumns => 'Columns';

  @override
  String get docDesignerTabFinancial => 'Financials';

  @override
  String get docDesignerTabFooter => 'Footer';

  @override
  String get docDesignerTabPrinter => 'Printer & PC';

  @override
  String get docDesignerLivePreview => 'Live Preview';

  @override
  String get docDesignerPrint => 'Print';

  @override
  String get docDesignerExportPdf => 'Export PDF';

  @override
  String get docDesignerPdfExported => 'PDF exported successfully';

  @override
  String get docDesignerReadOnlyNotice =>
      'View-only mode: Store Owner or Admin permission is required to edit templates';

  @override
  String get docDesignerSeparator => 'Field Separator';

  @override
  String get docDesignerSelectedFields => 'Selected Fields (drag to reorder)';

  @override
  String get docDesignerAvailableFields => 'Available Fields to Add';

  @override
  String get docDesignerCompactLayout =>
      'Compact layout (ideal for thermal receipts)';

  @override
  String get docDesignerCustomTitleAr => 'Custom Document Title (Arabic)';

  @override
  String get docDesignerCustomTitleEn => 'Custom Document Title (English)';

  @override
  String get docDesignerCustomHeaderNote => 'Custom Header Note';

  @override
  String get docDesignerCustomFooterNote => 'Custom Footer Note';

  @override
  String get docDesignerWorkstationBinding =>
      'This Computer (Workstation) Binding';

  @override
  String get docDesignerWorkstationBindingDesc =>
      'Choose which template and printer profile this specific workstation uses for this document type';

  @override
  String get docDesignerPrinterProfile => 'Printer Profile';

  @override
  String get docDesignerSystemPrinter => 'Installed OS Printer';

  @override
  String get docDesignerSystemDefaultPrinter => 'System Print Dialog';

  @override
  String get docDesignerPaperSize => 'Paper Size';

  @override
  String get docDesignerOrientation => 'Orientation';

  @override
  String get docDesignerPortrait => 'Portrait';

  @override
  String get docDesignerLandscape => 'Landscape';

  @override
  String get docDesignerCopies => 'Copies';

  @override
  String get docDesignerMargins => 'Margins (mm)';

  @override
  String get docDesignerSaveWorkstation => 'Save Workstation Settings';

  @override
  String get docDesignerWorkstationSaved =>
      'Workstation template & printer settings saved';

  @override
  String get docDesignerAlignStart => 'Start';

  @override
  String get docDesignerAlignCenter => 'Center';

  @override
  String get docDesignerAlignEnd => 'End';

  @override
  String get docDesignerUnsavedChanges => 'Unsaved changes';

  @override
  String get docDesignerColumnLabelAr => 'Column Label (Arabic)';

  @override
  String get docDesignerColumnLabelEn => 'Column Label (English)';

  @override
  String get docDesignerMarginTop => 'Top';

  @override
  String get docDesignerMarginBottom => 'Bottom';

  @override
  String get docDesignerMarginLeft => 'Left';

  @override
  String get docDesignerMarginRight => 'Right';

  @override
  String get docDesignerPaperWidthMm => 'Paper Width (mm)';

  @override
  String get docDesignerPaperHeightMm => 'Paper Height (mm)';

  @override
  String get docDesignerConfirmDeleteTitle => 'Delete template?';

  @override
  String get docDesignerConfirmDeleteMessage =>
      'Are you sure you want to permanently delete this template? This action cannot be undone.';

  @override
  String get docDesignerConfirmResetTitle => 'Reset to defaults?';

  @override
  String get docDesignerConfirmResetMessage =>
      'Templates for this document type will be reset to their built-in defaults.';

  @override
  String get docDesignerPrintFailed => 'Could not complete printing or export';

  @override
  String get docDesignerRetry => 'Retry';

  @override
  String get docDesignerSpaceSeparator => 'Space';

  @override
  String get docDesignerSectionsOrderHint =>
      'Drag to reorder document sections or toggle visibility';

  @override
  String get docDesignerHeaderElementsHint =>
      'Arrange and toggle header and party information elements';

  @override
  String get docDesignerFinancialFieldsHint =>
      'Select and order financial summary rows';

  @override
  String get docDesignerFooterElementsHint =>
      'Select footer notes and store policies printed at the bottom';

  @override
  String get helpMenuOnboarding => 'Quick Start Guide';

  @override
  String get appOnboardingTitle => 'Welcome to Bokrah Retail';

  @override
  String get appOnboardingSubtitle =>
      'A quick tour of the core workspace features';

  @override
  String get appOnboardingStep => 'Step';

  @override
  String get appOnboardingOf => 'of';

  @override
  String get appOnboardingPrevious => 'Previous';

  @override
  String get appOnboardingNext => 'Next';

  @override
  String get appOnboardingGetStarted => 'Get Started';

  @override
  String get appOnboardingStep1Title => 'Set Up Your Store & Team';

  @override
  String get appOnboardingStep1Desc =>
      'Configure your store profile, warehouses, currencies, and role-based permissions before starting daily operations.';

  @override
  String get appOnboardingStep1Bullet1 =>
      'Complete your store details, warranty, and return policies';

  @override
  String get appOnboardingStep1Bullet2 =>
      'Define warehouses and manage primary & secondary currencies';

  @override
  String get appOnboardingStep1Bullet3 =>
      'Assign Admin, Cashier, or Accountant roles to your team';

  @override
  String get appOnboardingStep2Title => 'Catalog, Inventory & Purchases';

  @override
  String get appOnboardingStep2Desc =>
      'Organize your products cleanly and record stock increases through documented purchase invoices.';

  @override
  String get appOnboardingStep2Bullet1 =>
      'Structure items by departments, categories, companies, and units';

  @override
  String get appOnboardingStep2Bullet2 =>
      'Link multiple barcodes to items for instant scanning';

  @override
  String get appOnboardingStep2Bullet3 =>
      'Create purchase invoices to stock warehouses and update prices';

  @override
  String get appOnboardingStep3Title => 'Fast Point of Sale (POS)';

  @override
  String get appOnboardingStep3Desc =>
      'Serve customers quickly with barcode lookup, live stock protection, discounts, and multi-currency cash checkout.';

  @override
  String get appOnboardingStep3Bullet1 =>
      'Search by name or scan barcodes to add items directly to the cart';

  @override
  String get appOnboardingStep3Bullet2 =>
      'Automatic stock validation prevents overselling out-of-stock items';

  @override
  String get appOnboardingStep3Bullet3 =>
      'Review completed transactions and reprint receipts in Sales History';

  @override
  String get appOnboardingStep4Title => 'Document Designer & Printing';

  @override
  String get appOnboardingStep4Desc =>
      'Tailor receipts and invoices to match your brand and bind each workstation to its preferred printer.';

  @override
  String get appOnboardingStep4Bullet1 =>
      'Build custom 80mm thermal receipt and A4 invoice templates';

  @override
  String get appOnboardingStep4Bullet2 =>
      'Reorder sections, columns, and choose how product names appear';

  @override
  String get appOnboardingStep4Bullet3 =>
      'Export PDFs or print directly with per-workstation printer settings';

  @override
  String get menuBarHome => 'Home';

  @override
  String get menuBarFile => 'File';

  @override
  String get menuBarSalesPurchases => 'Sales & Purchases';

  @override
  String get menuBarInventory => 'Inventory';

  @override
  String get menuBarAccounting => 'Accounting';

  @override
  String get menuBarView => 'View';

  @override
  String get menuBarSettings => 'Settings';

  @override
  String get menuBarHelp => 'Help';

  @override
  String get menuBarShowSidebar => 'Show Sidebar';

  @override
  String get menuBarHideSidebar => 'Hide Sidebar';

  @override
  String get menuBarSync => 'Synchronization';

  @override
  String get menuBarCheckUpdates => 'Check for Updates';

  @override
  String get menuBarDashboard => 'Accounting Dashboard';

  @override
  String get menuBarSalesTransactions => 'Sales & Transactions';

  @override
  String get menuBarJournalEntries => 'Journal Entries';

  @override
  String get menuBarInvoices => 'Invoice Management';

  @override
  String get menuBarFinancialReports => 'Financial Reports';

  @override
  String get menuBarItemsList => 'Items List';

  @override
  String get menuBarDepartments => 'Departments';

  @override
  String get menuBarCategoryTree => 'Category Tree';

  @override
  String get menuBarCompanies => 'Companies & Brands';

  @override
  String get menuBarWarehouses => 'Warehouses';

  @override
  String get menuBarUnits => 'Units of Measure';

  @override
  String get menuBarBarcodes => 'Barcodes';

  @override
  String get menuBarUserManagement => 'User Management';

  @override
  String get shortcutToggleSidebar => 'Show or hide sidebar';

  @override
  String get profileRefreshTooltip => 'Refresh profile';

  @override
  String get profileLoading => 'Loading profile details...';

  @override
  String get profileLoadErrorFallback => 'Could not load profile from server';

  @override
  String get profileNoEmail => 'No email address registered';

  @override
  String get profileActiveBadge => 'Active & Verified';

  @override
  String get profileBasicInfoTitle => 'Basic Information';

  @override
  String get profileFullNameLabel => 'Full Name *';

  @override
  String get profileFullNameHint => 'Enter full name';

  @override
  String get profileFullNameRequired => 'Full name is required';

  @override
  String get profileEmailLabel => 'Email *';

  @override
  String get profileEmailRequired => 'Email is required';

  @override
  String get profileBirthDateLabel => 'Birth Date';

  @override
  String get profileSelectBirthDateHelp => 'Select birth date';

  @override
  String get profileConfirm => 'Confirm';

  @override
  String get profileAccountTypeLabel => 'Account Type';

  @override
  String get profileAccountTypeDefault => 'Store Owner / Manager';

  @override
  String get profileSaveButton => 'Save Personal Details';

  @override
  String get profileSaving => 'Saving...';

  @override
  String get profileSavedSuccess => 'Profile updated successfully';

  @override
  String get profileSaveError => 'Failed to save profile';

  @override
  String get profilePhoneNumbersTitle => 'Phone Numbers';

  @override
  String get profileAddPhone => 'Add Number';

  @override
  String get profilePrimaryPhoneRequired => 'Primary phone number is required';

  @override
  String get profilePhoneTypeHint => 'Type';

  @override
  String get profilePhoneTypeMobile => 'Mobile';

  @override
  String get profilePhoneTypeWork => 'Work';

  @override
  String get profilePhoneTypeWhatsApp => 'WhatsApp';

  @override
  String get profilePhoneTypeHome => 'Home';

  @override
  String get profileRemovePhoneTooltip => 'Remove number';

  @override
  String get profileChangePasswordTitle => 'Change Password';

  @override
  String get profileNewPasswordLabel => 'New Password *';

  @override
  String get profileNewPasswordHint => 'Enter new password';

  @override
  String get profileNewPasswordRequired => 'New password is required';

  @override
  String get profileConfirmPasswordLabel => 'Confirm New Password *';

  @override
  String get profileConfirmPasswordHint => 'Re-enter new password';

  @override
  String get profileConfirmPasswordRequired => 'Please confirm your password';

  @override
  String get profilePasswordsMismatch => 'Passwords do not match';

  @override
  String get profileUpdatePasswordButton => 'Update Password';

  @override
  String get profileUpdatingPassword => 'Updating...';

  @override
  String get profilePasswordChangedSuccess => 'Password changed successfully';

  @override
  String get profilePasswordChangeError => 'Failed to change password';

  @override
  String get profileChangePhotoTitle => 'Change Profile Photo';

  @override
  String get profilePickFromDeviceTitle => 'Choose image from device';

  @override
  String get profilePickFromDeviceSubtitle =>
      'Browse an image file (PNG, JPG, WebP)';

  @override
  String get profileEnterPathTitle => 'Enter local file path';

  @override
  String get profileEnterPathSubtitle => 'Type the image path on your computer';

  @override
  String get profilePathDialogTitle => 'Enter Image File Path';

  @override
  String get profilePathDialogHelper =>
      'Enter the full path to the image file on your device:';

  @override
  String get profileUploadAction => 'Upload';

  @override
  String get profilePhotoUpdatedSuccess => 'Profile photo updated successfully';

  @override
  String get profilePhotoUploadError => 'Failed to upload photo';

  @override
  String get profilePhotoPathNotFound =>
      'Could not find the file at the specified path';

  @override
  String get syncPageTitle => 'Store Synchronization';

  @override
  String get syncCurrentStatusTitle => 'Current Sync Status';

  @override
  String get syncLastSyncedLabel => 'Last synced';

  @override
  String get syncNeverSynced => 'Not synced yet in this session.';

  @override
  String get syncNow => 'Sync Now';

  @override
  String get syncRetryFailed => 'Retry Failed';

  @override
  String get syncAutoSyncTitle => 'Background Auto-Sync';

  @override
  String get syncAutoSyncSubtitle =>
      'Automatically push and pull store updates in the background';

  @override
  String get syncGuestNotice =>
      'Guest mode is read-only. Sign in to enable store synchronization.';

  @override
  String get syncMetricPending => 'Pending Queue';

  @override
  String get syncMetricFailed => 'Failed';

  @override
  String get syncMetricConflicts => 'Conflicts';

  @override
  String get syncConflictsTitle => 'Sync Conflicts';

  @override
  String get syncKeepServer => 'Keep Server Version';

  @override
  String get syncKeepLocal => 'Keep Local Version';

  @override
  String get syncPendingQueueTitle => 'Pending Outbox Queue';

  @override
  String get syncQueueEmptyTitle => 'All caught up';

  @override
  String get syncQueueEmptySubtitle =>
      'No pending operations. All local store data is synchronized.';

  @override
  String get syncOperationStatusLabel => 'Status';

  @override
  String get syncOpCreate => 'Create';

  @override
  String get syncOpUpdate => 'Update';

  @override
  String get syncOpDelete => 'Delete';

  @override
  String get syncOpStatusPending => 'Pending';

  @override
  String get syncOpStatusInProgress => 'In Progress';

  @override
  String get syncOpStatusFailed => 'Failed';

  @override
  String get syncOpStatusConflict => 'Conflict';

  @override
  String get syncEntityDepartment => 'Department';

  @override
  String get syncEntityCategory => 'Category';

  @override
  String get syncEntityCompany => 'Company';

  @override
  String get syncEntityUnit => 'Unit';

  @override
  String get syncEntityItem => 'Item';

  @override
  String get syncEntityBarcode => 'Barcode';

  @override
  String get syncEntityBarcodeLink => 'Barcode Link';

  @override
  String get syncEntityWarehouse => 'Warehouse';

  @override
  String get syncEntitySupplier => 'Supplier';

  @override
  String get syncEntityPurchaseInvoice => 'Purchase Invoice';

  @override
  String get syncEntitySale => 'Sale';

  @override
  String get syncBackupSectionTitle => 'Local Backup & Restore';

  @override
  String get syncBackupSectionSubtitle =>
      'Save a JSON snapshot of your store data anytime or restore it without deleting existing local records.';

  @override
  String get syncExportBackup => 'Export Backup';

  @override
  String get syncRestoreBackup => 'Restore Backup';

  @override
  String get syncBackupExportedSuccess => 'Backup exported successfully.';

  @override
  String get syncBackupRestoredSuccess => 'Backup restored and merged safely.';

  @override
  String get syncBackupOperationFailed =>
      'Backup operation failed. Please check the file and try again.';

  @override
  String get syncConflictLocalLabel => 'Local';

  @override
  String get syncConflictServerLabel => 'Server';

  @override
  String get syncConflictFieldLabel => 'Field';

  @override
  String get syncConflictConfirmDiscardTitle => 'Discard local changes?';

  @override
  String get syncConflictConfirmDiscardMessage =>
      'Keeping the server version will overwrite your local edits for this record.';

  @override
  String get syncConflictConfirmDiscardAction => 'Keep Server';

  @override
  String get syncCancelAction => 'Cancel';

  @override
  String get purchaseImportExcel => 'Import Excel';

  @override
  String get purchaseDownloadTemplate => 'Excel Template';

  @override
  String get purchaseExcelPreviewTitle => 'Excel Import Preview';

  @override
  String get purchaseExcelSummaryTotal => 'Total Rows';

  @override
  String get purchaseExcelSummaryMatched => 'Matched';

  @override
  String get purchaseExcelSummaryUnmatched => 'Unmatched';

  @override
  String get purchaseExcelSummaryInvalid => 'Invalid';

  @override
  String get purchaseExcelFilterAll => 'All';

  @override
  String get purchaseExcelFilterMatched => 'Matched';

  @override
  String get purchaseExcelFilterIssues => 'Issues';

  @override
  String get purchaseExcelRowColumn => 'Row';

  @override
  String get purchaseExcelStatusColumn => 'Status';

  @override
  String get purchaseExcelIssueItemNotFound => 'Item not found in catalog';

  @override
  String get purchaseExcelIssueMissingIdentifier =>
      'Missing barcode and item name';

  @override
  String get purchaseExcelIssueInvalidQuantity =>
      'Quantity must be a positive whole number';

  @override
  String get purchaseExcelIssueInvalidCost => 'Invalid unit cost';

  @override
  String get purchaseExcelAppendMode => 'Append to existing rows';

  @override
  String get purchaseExcelReplaceMode => 'Replace existing rows';

  @override
  String get purchaseExcelImportAction => 'Import Items';

  @override
  String get purchaseExcelNoMatchedRows => 'No matched items to import';

  @override
  String get purchaseExcelImportedSuccess =>
      'Excel items imported into invoice';

  @override
  String get purchaseExcelTemplateSaved => 'Excel template saved successfully';

  @override
  String get purchaseExcelTemplateSaveFailed => 'Could not save Excel template';

  @override
  String get purchaseExcelErrorInvalidFile =>
      'Could not read Excel file. Make sure it is a valid .xlsx file.';

  @override
  String get purchaseExcelErrorEmptyFile =>
      'The selected Excel file has no item rows.';

  @override
  String get purchaseExcelErrorMissingColumns =>
      'Could not find required columns (Barcode or Item Name). Download the template for the expected format.';

  @override
  String get purchaseExcelErrorReadFailed =>
      'Could not open the selected file.';

  @override
  String get backstageBackToWorkspace => 'Back to Workspace';

  @override
  String get backstageBackShort => 'Back';

  @override
  String get backstageAccountTitle => 'Account';

  @override
  String get backstageAccountOverviewSubtitle =>
      'Manage your operator account, active store, and app preferences without leaving your workspace.';

  @override
  String get backstageQuickPreferencesTitle => 'Quick Preferences';

  @override
  String get backstageActiveStoreTitle => 'Active Store';

  @override
  String get backstageSwitchStoreTitle => 'Switch Store';

  @override
  String get backstageManageStoreAction => 'Manage Store Profile';

  @override
  String get backstageEditProfileAction => 'Edit Profile';

  @override
  String get backstageGuestTitle => 'Guest Mode';

  @override
  String get backstageGuestReadOnlyBadge => 'Read-Only';

  @override
  String get backstageGuestSubtitle =>
      'You are browsing in read-only guest mode. Sign in or create an account for full store management access.';

  @override
  String get backstageAppVersionLabel => 'Version';

  @override
  String get backstageBuildNumberLabel => 'Build';

  @override
  String get backstagePackageNameLabel => 'Package';

  @override
  String get backstageCheckUpdatesAction => 'Check for Updates';

  @override
  String get backstageNoStoreTitle => 'No Store Configured Yet';

  @override
  String get backstageUpdatesSectionTitle => 'App Updates';

  @override
  String get backstageOpenSyncAction => 'Open Sync Details';

  @override
  String get backstageSectionAccount => 'Account & Store';

  @override
  String get backstageSectionAdministration => 'Administration';

  @override
  String get backstageSectionWorkstation => 'Workstation & Data';

  @override
  String get backstageSectionSystemHelp => 'System & Help';

  @override
  String get backstageSectionApplication => 'Application';

  @override
  String get backstageSessionSummaryTitle => 'Session & Application';

  @override
  String get backstagePrintersTemplatesTab => 'Printers & Templates';

  @override
  String get backstageUsersRolesTab => 'Users & Roles';

  @override
  String get backstageHelpTab => 'Help & Shortcuts';

  @override
  String get backstageHelpSubtitle =>
      'Keyboard shortcuts, interactive walkthrough, and support resources for your workstation.';

  @override
  String get backstageHelpOnboardingTitle => 'Interactive Guided Tour';

  @override
  String get backstageHelpOnboardingSubtitle =>
      'Walk through Point of Sale, Purchase Invoices, Items, and the Account Backstage.';

  @override
  String get backstageHelpRestartTourAction => 'Start Guided Tour';

  @override
  String get backstageDiagnosticsTitle => 'Diagnostics & Environment';

  @override
  String get backstageDiagnosticsModeLabel => 'Connection Mode';

  @override
  String get backstageDiagnosticsModeMock => 'Offline Mock Mode';

  @override
  String get backstageDiagnosticsModeLive => 'Live API';

  @override
  String get backstageDiagnosticsApiUrlLabel => 'API Endpoint';

  @override
  String get backstageDiagnosticsPlatformLabel => 'Platform';

  @override
  String get backstageDiagnosticsStoreIdLabel => 'Active Store ID';

  @override
  String get backstageDiagnosticsCopyAction => 'Copy Diagnostics';

  @override
  String get backstageDiagnosticsCopied =>
      'Diagnostic summary copied to clipboard';

  @override
  String get backstageOverviewUsersAction => 'Users & Roles';

  @override
  String get backstageOverviewPrintersAction => 'Printers & Templates';

  @override
  String get usersTabStaff => 'Staff & Users';

  @override
  String get usersTabRoles => 'Roles & Permissions';

  @override
  String get usersAddAction => 'Add User';

  @override
  String get menuBarTools => 'Tools';

  @override
  String get toolVatCalculator => 'VAT / Tax Calculator';

  @override
  String get toolProfitMargin => 'Profit Margin & Markup';

  @override
  String get toolDiscountCalculator => 'Discount & Net Price';

  @override
  String get toolCashDrawerCounter => 'Cash Drawer Counter';

  @override
  String get toolCurrencyConverter => 'Currency Converter';

  @override
  String get toolTapeCalculator => 'Accounting Calculator';

  @override
  String get toolDepreciationBreakEven => 'Depreciation & Break-Even';

  @override
  String get toolReset => 'Reset';

  @override
  String get toolCopyResult => 'Copy Result';

  @override
  String get toolCopiedToClipboard => 'Copied to clipboard';

  @override
  String get toolClose => 'Close';

  @override
  String get toolVatSubtitle =>
      'Calculate tax-exclusive or tax-inclusive VAT amounts (ZATCA 15% default)';

  @override
  String get toolVatModeExclusive => 'Add VAT (Exclusive)';

  @override
  String get toolVatModeInclusive => 'Extract VAT (Inclusive)';

  @override
  String get toolVatAmountLabel => 'Amount';

  @override
  String get toolVatRateLabel => 'VAT Rate (%)';

  @override
  String get toolVatNetAmount => 'Net Amount (Excl. VAT)';

  @override
  String get toolVatTaxAmount => 'VAT Amount';

  @override
  String get toolVatGrossAmount => 'Total (Incl. VAT)';

  @override
  String get toolMarginSubtitle =>
      'Compute profit, gross margin %, markup %, or target selling price';

  @override
  String get toolMarginModeFromPrice => 'Cost & Price';

  @override
  String get toolMarginModeTargetMargin => 'Target Margin %';

  @override
  String get toolMarginModeTargetMarkup => 'Target Markup %';

  @override
  String get toolMarginCostPrice => 'Cost Price';

  @override
  String get toolMarginSellingPrice => 'Selling Price';

  @override
  String get toolMarginTargetPercent => 'Target Percentage (%)';

  @override
  String get toolMarginQuantity => 'Quantity';

  @override
  String get toolMarginUnitProfit => 'Unit Profit';

  @override
  String get toolMarginPercent => 'Profit Margin';

  @override
  String get toolMarkupPercent => 'Markup';

  @override
  String get toolMarginTotalProfit => 'Total Profit';

  @override
  String get toolMarginInvalidTarget => 'Target margin must be less than 100%';

  @override
  String get toolDiscountSubtitle =>
      'Apply stacked percentage or fixed discounts with optional VAT';

  @override
  String get toolDiscountUnitPrice => 'Original Price';

  @override
  String get toolDiscountAddStep => 'Add Discount';

  @override
  String get toolDiscountPercentType => 'Percentage (%)';

  @override
  String get toolDiscountFixedType => 'Fixed Amount';

  @override
  String get toolDiscountGrossSubtotal => 'Subtotal Before Discount';

  @override
  String get toolDiscountTotalSaved => 'Total Discount';

  @override
  String get toolDiscountEffectiveRate => 'Effective Discount';

  @override
  String get toolDiscountNetBeforeVat => 'Net After Discount';

  @override
  String get toolDiscountFinalTotal => 'Final Total';

  @override
  String get toolCashDrawerSubtitle =>
      'Count banknotes & coins and reconcile against expected shift cash';

  @override
  String get toolCashDrawerExpected => 'Expected Cash';

  @override
  String get toolCashDrawerCounted => 'Counted Total';

  @override
  String get toolCashDrawerVariance => 'Variance';

  @override
  String get toolCashDrawerPieces => 'Pieces';

  @override
  String get toolCashDrawerDenomination => 'Denomination';

  @override
  String get toolCashDrawerCount => 'Count';

  @override
  String get toolCashDrawerSubtotal => 'Subtotal';

  @override
  String get toolCashDrawerBalanced => 'Balanced';

  @override
  String get toolCashDrawerSurplus => 'Surplus';

  @override
  String get toolCashDrawerShortage => 'Shortage';

  @override
  String get toolCurrencySubtitle =>
      'Convert between store currencies or test a custom exchange rate';

  @override
  String get toolCurrencyFrom => 'From Currency';

  @override
  String get toolCurrencyTo => 'To Currency';

  @override
  String get toolCurrencySwap => 'Swap Currencies';

  @override
  String get toolCurrencyExchangeRate => 'Exchange Rate';

  @override
  String get toolCurrencyUseCustomRate => 'Use Custom Rate';

  @override
  String get toolCurrencyConvertedResult => 'Converted Amount';

  @override
  String get toolTapeSubtitle =>
      'Quick calculator with running operation tape (keyboard supported)';

  @override
  String get toolTapeHistoryTitle => 'Calculation Tape';

  @override
  String get toolTapeEmpty => 'Operations will appear here as you calculate';

  @override
  String get toolTapeClearHistory => 'Clear Tape';

  @override
  String get toolTapeCopyAll => 'Copy Tape';

  @override
  String get toolDepBeSubtitle =>
      'Calculate fixed-asset depreciation schedules and break-even targets';

  @override
  String get toolTabDepreciation => 'Depreciation';

  @override
  String get toolTabBreakEven => 'Break-Even';

  @override
  String get toolDepMethodStraightLine => 'Straight-Line';

  @override
  String get toolDepMethodDeclining => 'Declining Balance (2x)';

  @override
  String get toolDepAssetCost => 'Asset Cost';

  @override
  String get toolDepSalvageValue => 'Salvage Value';

  @override
  String get toolDepUsefulLife => 'Useful Life (Years)';

  @override
  String get toolDepBase => 'Depreciable Base';

  @override
  String get toolDepFirstYear => 'Year 1 Expense';

  @override
  String get toolDepMonthlyAvg => 'Monthly Average';

  @override
  String get toolDepYear => 'Year';

  @override
  String get toolDepOpening => 'Opening';

  @override
  String get toolDepExpense => 'Expense';

  @override
  String get toolDepAccumulated => 'Accumulated';

  @override
  String get toolDepClosing => 'Closing';

  @override
  String get toolDepInvalidInput =>
      'Asset cost and useful life must be > 0, and salvage value ≤ asset cost';

  @override
  String get toolBeFixedCosts => 'Fixed Costs';

  @override
  String get toolBeSellingPrice => 'Selling Price / Unit';

  @override
  String get toolBeVariableCost => 'Variable Cost / Unit';

  @override
  String get toolBeTargetProfit => 'Target Profit (Optional)';

  @override
  String get toolBeContributionMargin => 'Contribution Margin / Unit';

  @override
  String get toolBeUnits => 'Break-Even Units';

  @override
  String get toolBeRevenue => 'Break-Even Revenue';

  @override
  String get toolBeTargetUnits => 'Units for Target Profit';

  @override
  String get toolBeTargetRevenue => 'Revenue for Target Profit';

  @override
  String get toolBeNotViable =>
      'Selling price must be greater than variable cost per unit';

  @override
  String get itemUnitsHelpTooltip => 'How item units work';

  @override
  String get itemUnitsHelpTitle => 'How Item Units Work';

  @override
  String get itemUnitsHelpStep1Title => '1. Base Unit';

  @override
  String get itemUnitsHelpStep1Body =>
      'The smallest unit used to track inventory and sales (e.g. piece, meter, kg). Saved directly on the item.';

  @override
  String get itemUnitsHelpStep2Title => '2. Additional Packaging Units';

  @override
  String get itemUnitsHelpStep2Body =>
      'Add larger units by entering a name and conversion factor relative to an existing unit (e.g. Roll = 305 Meter). You can add multiple sizes with the same name (e.g. 305m Roll and 500m Roll).';

  @override
  String get itemUnitsHelpStep3Title => '3. Chaining Units';

  @override
  String get itemUnitsHelpStep3Body =>
      'Pick any previously added unit from the dropdown to build a conversion chain automatically (e.g. Carton = 12 Roll = 3660 Meter).';

  @override
  String get itemUnitsHelpStep4Title => '4. Custom Label (Optional)';

  @override
  String get itemUnitsHelpStep4Body =>
      'When units share a name with different sizes, the system distinguishes them automatically and lets you set a custom label via the label icon.';

  @override
  String get itemUnitsHelpExampleTitle => 'Quick Example (Network Cable)';

  @override
  String get itemUnitsHelpExampleBody =>
      'Base: Meter\n• Roll = 305 Meter\n• Roll = 500 Meter\n• Carton = 12 Roll (305 Meter) = 3660 Meter';

  @override
  String get aiAutoFillButton => 'AI Auto-Fill';

  @override
  String get aiAutoFillLoading => 'Analyzing...';

  @override
  String get aiAutoFillEnterNameFirst =>
      'Please enter the item name first to generate suggestions';

  @override
  String get aiAutoFillDialogTitle => 'AI Auto-Fill Suggestions';

  @override
  String get aiAutoFillDialogSubtitle =>
      'Review suggested fields and choose what to apply (empty fields are selected by default)';

  @override
  String get aiAutoFillSourceGemini => 'Gemini AI';

  @override
  String get aiAutoFillSourceOpenAi => 'OpenAI';

  @override
  String get aiAutoFillSourceOffline => 'Smart Offline Engine';

  @override
  String get aiAutoFillFallbackNotice =>
      'Remote AI was unavailable; smart offline suggestions were generated automatically.';

  @override
  String get aiAutoFillAlreadyFilledHint => 'Already filled — check to replace';

  @override
  String get aiAutoFillApplySelected => 'Apply Selected';

  @override
  String get aiAutoFillAppliedSuccess => 'AI suggestions applied successfully';

  @override
  String get aiAutoFillUndo => 'Undo';

  @override
  String get aiAutoFillUndone => 'AI auto-fill undone';

  @override
  String get aiAutoFillSelectEmptyOnly => 'Empty only';

  @override
  String get aiAutoFillSelectAll => 'Select all';

  @override
  String get aiAutoFillFieldSubname => 'Subname';

  @override
  String get aiAutoFillFieldUsageStatus => 'Usage Status';

  @override
  String get aiAutoFillFieldPopularNames => 'Popular Names';

  @override
  String get aiAutoFillFieldDepartment => 'Department';

  @override
  String get aiAutoFillFieldCategory => 'Category';

  @override
  String get aiAutoFillFieldCompany => 'Company';

  @override
  String get aiAutoFillFieldBrand => 'Brand';

  @override
  String get aiAutoFillFieldYear => 'Manufacture Year';

  @override
  String get aiAutoFillFieldShortDescription => 'Short Description';

  @override
  String get aiAutoFillFieldFullDescription => 'Full Description';

  @override
  String get aiAutoFillFieldUnits => 'Units & Packaging';

  @override
  String get aiAutoFillFieldColors => 'Colors';

  @override
  String get aiAutoFillFieldAdvantages => 'Advantages';

  @override
  String get aiSettingsSectionTitle => 'AI Item Auto-Fill';

  @override
  String get aiSettingsSectionSubtitle =>
      'Auto-fill item details from the item name using Gemini or OpenAI, with automatic smart offline fallback.';

  @override
  String get aiSettingsProviderLabel => 'AI Provider';

  @override
  String get aiSettingsProviderOffline => 'Smart Offline';

  @override
  String get aiSettingsProviderGemini => 'Gemini';

  @override
  String get aiSettingsProviderOpenAi => 'OpenAI';

  @override
  String get aiSettingsApiKeyLabel => 'API Key';

  @override
  String get aiSettingsApiKeyHint =>
      'Enter your API key (optional — smart offline mode runs automatically without one)';

  @override
  String get aiSettingsModelLabel => 'Model Name (Optional)';

  @override
  String get aiSettingsBaseUrlLabel => 'Custom Base URL (Optional)';

  @override
  String get aiSettingsSavedMessage => 'AI settings saved';

  @override
  String get aiSettingsConfigureButton => 'AI Settings';

  @override
  String get aiSettingsSaveFailed => 'Could not save AI settings';

  @override
  String get itemImportBannerTitle => 'Quick Import';

  @override
  String get itemImportBannerSubtitle =>
      'Import an item to fill this form, or bulk-import from Excel, CSV, JSON, clipboard, or existing items.';

  @override
  String get itemImportFromFileButton => 'Excel / CSV / JSON';

  @override
  String get itemImportPasteButton => 'Paste Data';

  @override
  String get itemImportFromExistingButton => 'From Existing';

  @override
  String get itemImportDownloadTemplateButton => 'Template';

  @override
  String get itemImportTemplateExcel => 'Excel Template (.xlsx)';

  @override
  String get itemImportTemplateCsv => 'CSV Template (.csv)';

  @override
  String get itemImportTemplateJson => 'JSON Template (.json)';

  @override
  String get itemImportTemplateSaved => 'Template saved successfully';

  @override
  String get itemImportTemplateSaveFailed => 'Could not save template file';

  @override
  String get itemImportErrorReadFailed => 'Could not read the selected file.';

  @override
  String get itemImportErrorInvalidFile =>
      'Invalid or unsupported file format.';

  @override
  String get itemImportErrorEmptyFile => 'No item rows were found to import.';

  @override
  String get itemImportErrorMissingColumns =>
      'Required \'Item Name\' column was not detected.';

  @override
  String get itemImportPreviewTitle => 'Import Items Preview';

  @override
  String get itemImportSummaryTotal => 'Total';

  @override
  String get itemImportSummaryReady => 'Ready';

  @override
  String get itemImportSummaryIssues => 'Issues';

  @override
  String get itemImportFilterAll => 'All';

  @override
  String get itemImportFilterReady => 'Ready';

  @override
  String get itemImportFilterIssues => 'Issues';

  @override
  String get itemImportFillFormButton => 'Fill Form';

  @override
  String get itemImportBulkSaveButton => 'Import Selected';

  @override
  String get itemImportIssueMissingName => 'Missing item name';

  @override
  String get itemImportIssueInvalidYear => 'Invalid manufacture year';

  @override
  String get itemImportIssueInvalidPrice => 'Invalid price or quantity';

  @override
  String get itemImportFormFilledSuccess => 'Item details loaded into form';

  @override
  String get itemImportFormFilledUndone => 'Imported form values undone';

  @override
  String get itemImportBulkSuccessPrefix => 'Imported items:';

  @override
  String get itemImportBulkFailed => 'Failed to import selected items.';

  @override
  String get itemImportPasteTitle => 'Paste Spreadsheet, CSV, or JSON';

  @override
  String get itemImportPasteSubtitle =>
      'Paste rows copied from Excel / Google Sheets (tab-separated), CSV text, or JSON.';

  @override
  String get itemImportPasteHint => 'Item Name\tBase Unit\tSell Price\tBarcode';

  @override
  String get itemImportPasteAnalyzeButton => 'Analyze & Preview';

  @override
  String get itemImportExistingTitle => 'Import from Existing Item';

  @override
  String get itemImportExistingSearchHint =>
      'Search by name, subname, brand, or barcode...';

  @override
  String get itemImportExistingEmpty =>
      'No catalog items available to import from.';

  @override
  String get itemEditorAddTitle => 'Add Item';
  @override
  String get itemEditorEditTitle => 'Edit Item';
  @override
  String get itemEditorSectionBasic => 'Basic Information';
  @override
  String get itemEditorSectionPopularNames => 'Popular Names';
  @override
  String get itemEditorSectionClassification => 'Classification';
  @override
  String get itemEditorSectionMedia => 'Media';
  @override
  String get itemEditorSectionCompany => 'Company & Brand';
  @override
  String get itemEditorSectionDescriptions => 'Descriptions';
  @override
  String get itemEditorSectionUnits => 'Units & Conversions';
  @override
  String get itemEditorSectionColors => 'Colors';
  @override
  String get itemEditorSectionAdvantages => 'Features';
  @override
  String get itemEditorSectionBarcodes => 'Barcodes';
  @override
  String get itemEditorSave => 'Save Item';
  @override
  String get itemEditorSaveChanges => 'Save Changes';
  @override
  String get saveAndNew => 'Save & New';

  @override
  String get settingsExcelSectionTitle => 'Excel Downloads';
  @override
  String get settingsExcelSectionSubtitle =>
      'Download the Excel templates currently available in Bokrah Retail.';
  @override
  String get settingsItemsExcelTemplateTitle => 'Item Catalog Template';
  @override
  String get settingsItemsExcelTemplateSubtitle =>
      'Template for importing or preparing item details.';
  @override
  String get settingsPurchaseExcelTemplateTitle => 'Purchase Invoice Template';
  @override
  String get settingsPurchaseExcelTemplateSubtitle =>
      'Template for preparing purchase invoice item rows.';
  @override
  String get settingsExcelDownload => 'Download Excel template';
  @override
  String get settingsExcelTemplateSaved => 'Excel template saved successfully.';
  @override
  String get settingsExcelTemplateSaveFailed =>
      'Could not save the Excel template.';
  @override
  String get dashboardTitle => 'Accounting Dashboard';
  @override
  String get dashboardLoadFailed => 'Could not load dashboard data.';
  @override
  String get dashboardPeriodToday => 'Today';
  @override
  String get dashboardPeriod7Days => 'Last 7 days';
  @override
  String get dashboardPeriodThisMonth => 'This month';
  @override
  String get dashboardPeriodAllTime => 'All time';
  @override
  String get dashboardRefresh => 'Refresh dashboard';
  @override
  String get dashboardSalesTotal => 'Recorded sales';
  @override
  String get dashboardPurchaseTotal => 'Recorded purchases';
  @override
  String get dashboardUnitsSold => 'Units sold';
  @override
  String get dashboardUnitsSoldNote => 'Units on completed sales';
  @override
  String get dashboardRecordedSalesNote => 'Completed sales in selected period';
  @override
  String get dashboardRecordedPurchasesNote =>
      'Purchase invoices in selected period';
  @override
  String get dashboardInventoryCostEstimate => 'Estimated inventory cost';
  @override
  String get dashboardInventoryEstimateNote =>
      'Current quantity × current item cost';
  @override
  String get dashboardStockAlerts => 'Stock alerts';
  @override
  String get dashboardLowStockItems => 'Low-stock items (1–5 units)';
  @override
  String get dashboardOutOfStockItems => 'Out-of-stock items';
  @override
  String get dashboardAccountingDisclaimer =>
      'These are operational totals, not net profit or cash flow. Inventory cost is an estimate based on current item costs.';
  @override
  String get dashboardDateLabel => 'Today';
  @override
  String get dashboardNoCurrentAlerts => 'There are no current stock alerts.';
  @override
  String get dashboardOutOfStockAlert => 'Out of stock';
  @override
  String dashboardLowStockAlert(int quantity) => 'Only $quantity units remain';
  @override
  String get dashboardRecentOperations => 'Recent operations';
  @override
  String get dashboardNoRecentOperations =>
      'No sales or purchase invoices yet.';
  @override
  String dashboardSaleOperation(String reference) => 'Sale · $reference';
  @override
  String dashboardPurchaseOperation(String reference) =>
      'Purchase · $reference';
  @override
  String get dashboardWalkInCustomer => 'Walk-in customer';
  @override
  String get dashboardTodayNote => "Today's note";
  @override
  String dashboardNoteOutOfStock(int count) =>
      '$count item(s) are out of stock. Review replenishment today.';
  @override
  String dashboardNoteLowStock(int count) =>
      '$count item(s) have low stock. Consider reviewing purchase needs.';
  @override
  String get dashboardNoteHealthyStock =>
      'No low-stock items are currently recorded. Keep monitoring stock and daily operations.';
  @override
  String get homePageTitle => 'Home';
  @override
  String get homePageSubtitle =>
      "Your store's daily activity and items that need attention.";
  @override
  String get homeQuickAccessTitle => 'Quick access';
  @override
  String get sectionHome => 'Workspace';
  @override
  String get homeOverviewDisclaimer =>
      'Stock alerts reflect current quantities. Profit and cash-flow totals are not shown until their underlying accounting records are complete.';
  @override
  String get homePublicInformationTitle => "Today's public information";
  @override
  String get homeWeatherLabel => 'Weather';
  @override
  String get homeNextHolidayLabel => 'Next public holiday';
  @override
  String get homeStoreLocationLabel => 'Store location';
  @override
  String get homeInformationUnavailable => 'Information unavailable';
  @override
  String get homeNoUpcomingHoliday =>
      'No upcoming public holiday found this year';
  @override
  String get homeWeatherClear => 'Clear';
  @override
  String get homeWeatherCloudy => 'Cloudy';
  @override
  String get homeWeatherFog => 'Fog';
  @override
  String get homeWeatherRain => 'Rain';
  @override
  String get homeWeatherSnow => 'Snow';
  @override
  String get homeWeatherThunderstorm => 'Thunderstorm';
  @override
  String get homeExchangeRateDisclaimer =>
      'Exchange rates are configured in this store and are not live market quotes.';
  @override
  String get homePublicInformationSources =>
      'Weather data: MET Norway · Public holidays: Nager.Date';
  @override
  String get homeCalendarTitle => 'Calendar';
  @override
  String get homeCalendarPreviousMonth => 'Previous month';
  @override
  String get homeCalendarNextMonth => 'Next month';
  @override
  String get toolCalendar => 'Calendar';
  @override
  String calendarNotesForDate(String date) => 'Notes for $date';
  @override
  String get calendarNoteHint => 'Write a note for this date';
  @override
  String get calendarAddNote => 'Add note';
  @override
  String get calendarNoNotes => 'No notes for this date';
  @override
  String get calendarDeleteNote => 'Delete note';
  @override
  String get calendarNoteSaveError =>
      'Could not save the note. Please try again.';
  @override
  String homeConfiguredExchangeRateLabel(String from, String to) =>
      'Configured rate: $from to $to';
}
