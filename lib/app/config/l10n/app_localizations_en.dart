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
  String get expiredOtpError => 'Verification code has expired. Please request a new one.';

  @override
  String get rateLimitError => 'Too many attempts. Please wait before trying again.';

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
}
