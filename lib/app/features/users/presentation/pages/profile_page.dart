import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/auth/data/datasources/auth_token_storage.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/cubits/auth_state.dart';
import 'package:bokrah_retailer/app/features/users/data/entities/user_entity.dart';
import 'package:bokrah_retailer/app/features/users/data/models/user_profile_dto.dart';
import 'package:bokrah_retailer/app/features/users/data/services/profile_service.dart';
import 'package:bokrah_retailer/app/features/users/data/services/users_service.dart';
import 'package:bokrah_retailer/app/features/users/data/services/working_days_service.dart';
import 'package:bokrah_retailer/app/features/users/presentation/utils/profile_file_picker.dart';
import 'package:bokrah_retailer/app/features/users/presentation/utils/profile_image_provider.dart';
import 'package:bokrah_retailer/app/features/users/presentation/widgets/working_days_section.dart';
import 'package:bokrah_retailer/app/initialzation_dependencies.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class _PhoneEntry {
  final int id;
  final TextEditingController controller;
  String type;

  _PhoneEntry({required this.id, required String number, required this.type})
    : controller = TextEditingController(text: number);

  void dispose() {
    controller.dispose();
  }
}

class ProfilePage extends StatefulWidget {
  final ProfileService? profileService;
  final WorkingDaysService? workingDaysService;
  final bool showAppBar;

  const ProfilePage({
    super.key,
    this.profileService,
    this.workingDaysService,
    this.showAppBar = true,
  });

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final ProfileService _profileService;
  late final WorkingDaysService _workingDaysService;
  final UsersService _usersService = UsersService();
  int _userId = 0;
  int _nextPhoneEntryId = 0;

  final _formKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _birthDateController;
  DateTime? _selectedBirthDate;

  late TextEditingController _newPasswordController;
  late TextEditingController _confirmedPasswordController;
  bool _obscureNewPassword = true;
  bool _obscureConfirmedPassword = true;
  bool _isChangingPassword = false;

  final List<_PhoneEntry> _phoneEntries = [];

  String? _profilePicture;
  Uint8List? _localImageBytes;

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isUploadingImage = false;
  bool _hasLoadError = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _profileService =
        widget.profileService ??
        (singelton.isRegistered<ProfileService>()
            ? singelton<ProfileService>()
            : ApiProfileService(tokenStorage: singelton<AuthTokenStorage>()));

    _workingDaysService =
        widget.workingDaysService ??
        (singelton.isRegistered<WorkingDaysService>()
            ? singelton<WorkingDaysService>()
            : ApiWorkingDaysService(
                tokenStorage: singelton<AuthTokenStorage>(),
              ));

    _nameController = TextEditingController();
    _emailController = TextEditingController();
    _birthDateController = TextEditingController();
    _newPasswordController = TextEditingController();
    _confirmedPasswordController = TextEditingController();

    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _birthDateController.dispose();
    _newPasswordController.dispose();
    _confirmedPasswordController.dispose();
    for (final entry in _phoneEntries) {
      entry.dispose();
    }
    super.dispose();
  }

  Map<String, String> _phoneTypeLabels(AppLocalizations l10n) => {
    'Mobile': l10n.profilePhoneTypeMobile,
    'Work': l10n.profilePhoneTypeWork,
    'WhatsApp': l10n.profilePhoneTypeWhatsApp,
    'Home': l10n.profilePhoneTypeHome,
  };

  String _formatDate(DateTime? date) {
    if (date == null) return '';
    return '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  void _syncAuthProfile({
    String? userName,
    String? email,
    String? profilePicture,
    Uint8List? profileImageBytes,
  }) {
    if (!mounted) return;
    try {
      context.read<AuthCubit>().syncProfile(
        userName: userName,
        email: email,
        profilePicture: profilePicture,
        profileImageBytes: profileImageBytes,
      );
    } catch (_) {}
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _hasLoadError = false;
      _errorMessage = null;
    });

    try {
      if (singelton.isRegistered<AuthTokenStorage>()) {
        final session = await singelton<AuthTokenStorage>().getSession();
        if (session != null && session.userId.isNotEmpty) {
          _userId = int.tryParse(session.userId) ?? 0;
        }
      }
    } catch (_) {}

    try {
      final profile = await _profileService.getProfile();
      if (!mounted) return;
      if (profile.id != null && profile.id! > 0) {
        _userId = profile.id!;
      }
      _populateForm(profile);
      _syncAuthProfile(
        userName: profile.fullName,
        email: profile.email,
        profilePicture: profile.profilePicture,
      );
    } catch (e) {
      debugPrint('Failed to load profile from API: $e');
      _hasLoadError = true;
      _errorMessage = e is ProfileApiException ? e.message : null;

      // Fallback to local cached user data if available
      try {
        final localUsers = await _usersService.getAllUsers();
        if (localUsers.isNotEmpty) {
          final first = localUsers.first;
          if (_userId == 0 && first.id != null) {
            _userId = first.id!;
          }
          _nameController.text = first.name;
          _emailController.text = first.email;
          if (first.birthDate != null && first.birthDate!.isNotEmpty) {
            _birthDateController.text = first.birthDate!;
            _selectedBirthDate = DateTime.tryParse(first.birthDate!);
          }
          if (_phoneEntries.isEmpty &&
              first.phoneNumber != null &&
              first.phoneNumber!.isNotEmpty) {
            _phoneEntries.add(
              _PhoneEntry(
                id: _nextPhoneEntryId++,
                number: first.phoneNumber!,
                type: 'Mobile',
              ),
            );
          }
          _profilePicture = first.profileImage;
        }
      } catch (_) {}

      if (_phoneEntries.isEmpty) {
        _phoneEntries.add(
          _PhoneEntry(id: _nextPhoneEntryId++, number: '', type: 'Mobile'),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _populateForm(UserProfileDto profile) {
    _nameController.text = profile.fullName;
    _emailController.text = profile.email;
    _selectedBirthDate = profile.birthDate;
    _birthDateController.text = _formatDate(profile.birthDate);
    _profilePicture = profile.profilePicture;

    for (final entry in _phoneEntries) {
      entry.dispose();
    }
    _phoneEntries.clear();

    if (profile.phoneNumbers.isNotEmpty) {
      for (final p in profile.phoneNumbers) {
        _phoneEntries.add(
          _PhoneEntry(id: _nextPhoneEntryId++, number: p.number, type: p.type),
        );
      }
    } else {
      _phoneEntries.add(
        _PhoneEntry(id: _nextPhoneEntryId++, number: '', type: 'Mobile'),
      );
    }
  }

  void _addPhoneField() {
    setState(() {
      _phoneEntries.add(
        _PhoneEntry(id: _nextPhoneEntryId++, number: '', type: 'Mobile'),
      );
    });
  }

  void _removePhoneField(int index) {
    if (_phoneEntries.length <= 1) return;
    setState(() {
      final entry = _phoneEntries.removeAt(index);
      entry.dispose();
    });
  }

  Future<void> _selectBirthDate() async {
    final l10n = AppLocalizations.of(context)!;
    final now = DateTime.now();
    final initialDate = _selectedBirthDate ?? DateTime(now.year - 25, 1, 1);
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate.isAfter(now) ? now : initialDate,
      firstDate: DateTime(1920),
      lastDate: now,
      helpText: l10n.profileSelectBirthDateHelp,
      cancelText: l10n.cancel,
      confirmText: l10n.profileConfirm,
    );

    if (picked != null && mounted) {
      setState(() {
        _selectedBirthDate = picked;
        _birthDateController.text = _formatDate(picked);
      });
    }
  }

  void _showStatusSnackBar({required String message, required bool isError}) {
    if (!mounted) return;
    final tokens = BkThemeTokens.of(context);
    final bg = isError ? tokens['danger']! : tokens['success']!;
    final fg = isError ? tokens['onDanger']! : tokens['onSuccess']!;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: fg,
              size: BkIconSize.medium,
            ),
            const SizedBox(width: BkSpace.sm),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: fg, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
        backgroundColor: bg,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _hasLoadError = false;
      _errorMessage = null;
    });

    final phoneDtos = _phoneEntries
        .map(
          (e) => ProfilePhoneNumberDto(
            number: e.controller.text.trim(),
            type: e.type,
          ),
        )
        .where((p) => p.number.isNotEmpty)
        .toList();

    final profileDto = UserProfileDto(
      fullName: _nameController.text.trim(),
      email: _emailController.text.trim(),
      birthDate: _selectedBirthDate,
      phoneNumbers: phoneDtos,
      profilePicture: _profilePicture,
    );

    try {
      final updated = await _profileService.updateProfile(profileDto);
      if (!mounted) return;

      _populateForm(updated);

      // Synchronize with local storage cache so other parts of the app stay fresh
      final primaryPhone = phoneDtos.isNotEmpty ? phoneDtos.first.number : null;
      await _usersService.saveUser(
        UserEntity(
          name: updated.fullName,
          email: updated.email,
          phoneNumber: primaryPhone,
          birthDate: _formatDate(updated.birthDate),
          profileImage: updated.profilePicture ?? _profilePicture,
        ),
      );

      if (!mounted) return;
      _syncAuthProfile(
        userName: updated.fullName,
        email: updated.email,
        profilePicture: updated.profilePicture ?? _profilePicture,
      );

      final l10n = AppLocalizations.of(context)!;
      _showStatusSnackBar(message: l10n.profileSavedSuccess, isError: false);
    } catch (e) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      final errorMsg = e is ProfileApiException
          ? e.message
          : '${l10n.profileSaveError}: $e';
      _showStatusSnackBar(message: errorMsg, isError: true);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _changePassword() async {
    if (!_passwordFormKey.currentState!.validate()) return;

    setState(() => _isChangingPassword = true);

    try {
      await _profileService.changePassword(
        newPassword: _newPasswordController.text,
        confirmedPassword: _confirmedPasswordController.text,
      );

      _newPasswordController.clear();
      _confirmedPasswordController.clear();

      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      _showStatusSnackBar(
        message: l10n.profilePasswordChangedSuccess,
        isError: false,
      );
    } catch (e) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      final errorMsg = e is ProfileApiException
          ? e.message
          : '${l10n.profilePasswordChangeError}: $e';
      _showStatusSnackBar(message: errorMsg, isError: true);
    } finally {
      if (mounted) {
        setState(() => _isChangingPassword = false);
      }
    }
  }

  Future<void> _handleUploadImage(List<int> bytes, String fileName) async {
    setState(() => _isUploadingImage = true);

    try {
      final newUrl = await _profileService.uploadProfileImage(
        fileBytes: bytes,
        fileName: fileName,
      );

      if (!mounted) return;
      final imageBytes = Uint8List.fromList(bytes);
      setState(() {
        _localImageBytes = imageBytes;
        if (newUrl != null && newUrl.isNotEmpty) {
          _profilePicture = newUrl;
        }
      });

      _syncAuthProfile(
        profilePicture: (newUrl != null && newUrl.isNotEmpty)
            ? newUrl
            : _profilePicture,
        profileImageBytes: imageBytes,
      );

      final l10n = AppLocalizations.of(context)!;
      _showStatusSnackBar(
        message: l10n.profilePhotoUpdatedSuccess,
        isError: false,
      );
    } catch (e) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      final errorMsg = e is ProfileApiException
          ? e.message
          : '${l10n.profilePhotoUploadError}: $e';
      _showStatusSnackBar(message: errorMsg, isError: true);
    } finally {
      if (mounted) {
        setState(() => _isUploadingImage = false);
      }
    }
  }

  void _showImagePickerOptions() {
    final l10n = AppLocalizations.of(context)!;
    final tokens = BkThemeTokens.of(context);
    final direction = Directionality.of(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: tokens['surface']!,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(BkRadius.xl)),
      ),
      builder: (ctx) {
        return Directionality(
          textDirection: direction,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: BkSpace.lg,
                horizontal: BkSpace.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.profileChangePhotoTitle,
                    style: TextStyle(
                      fontSize: BkFontSize.body,
                      fontWeight: FontWeight.w700,
                      color: tokens['text']!,
                    ),
                  ),
                  const SizedBox(height: BkSpace.md),
                  ListTile(
                    leading: Icon(
                      Icons.folder_open_rounded,
                      color: tokens['info']!,
                    ),
                    title: Text(
                      l10n.profilePickFromDeviceTitle,
                      style: TextStyle(color: tokens['text']!),
                    ),
                    subtitle: Text(
                      l10n.profilePickFromDeviceSubtitle,
                      style: TextStyle(color: tokens['muted']!),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(BkRadius.md),
                    ),
                    onTap: () async {
                      Navigator.pop(ctx);
                      final picked = await ProfileFilePicker.pickImageFile();
                      if (picked != null && mounted) {
                        await _handleUploadImage(picked.bytes, picked.fileName);
                      }
                    },
                  ),
                  ListTile(
                    leading: Icon(
                      Icons.edit_note_rounded,
                      color: tokens['success']!,
                    ),
                    title: Text(
                      l10n.profileEnterPathTitle,
                      style: TextStyle(color: tokens['text']!),
                    ),
                    subtitle: Text(
                      l10n.profileEnterPathSubtitle,
                      style: TextStyle(color: tokens['muted']!),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(BkRadius.md),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      _showPathInputDialog();
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showPathInputDialog() {
    final l10n = AppLocalizations.of(context)!;
    final tokens = BkThemeTokens.of(context);
    final direction = Directionality.of(context);
    final controller = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) {
        return Directionality(
          textDirection: direction,
          child: AlertDialog(
            backgroundColor: tokens['surface']!,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(BkRadius.lg),
              side: BorderSide(
                color: tokens['border']!,
                width: BkBorderWidth.hairline,
              ),
            ),
            title: Text(
              l10n.profilePathDialogTitle,
              style: TextStyle(
                color: tokens['text']!,
                fontWeight: FontWeight.w700,
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.profilePathDialogHelper,
                  style: TextStyle(
                    fontSize: BkFontSize.small,
                    color: tokens['muted']!,
                  ),
                ),
                const SizedBox(height: BkSpace.md),
                TextField(
                  controller: controller,
                  decoration: InputDecoration(
                    hintText: r'C:\Users\...\avatar.png',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(BkRadius.md),
                    ),
                    prefixIcon: const Icon(Icons.link_rounded),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () async {
                  final path = controller.text.trim();
                  Navigator.pop(ctx);
                  if (path.isNotEmpty) {
                    final picked = await ProfileFilePicker.loadFromPath(path);
                    if (!mounted) return;
                    if (picked != null) {
                      await _handleUploadImage(picked.bytes, picked.fileName);
                    } else {
                      _showStatusSnackBar(
                        message: l10n.profilePhotoPathNotFound,
                        isError: true,
                      );
                    }
                  }
                },
                child: Text(l10n.profileUploadAction),
              ),
            ],
          ),
        );
      },
    ).whenComplete(controller.dispose);
  }

  Widget _buildAvatarWidget({
    required Map<String, Color> tokens,
    required ColorScheme colorScheme,
    double size = 96,
  }) {
    final imageProvider = resolveProfileImageProvider(
      localBytes: _localImageBytes,
      profilePicture: _profilePicture,
    );
    final buttonSize = size * 0.32;

    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: tokens['surfaceAlt']!,
              border: Border.all(
                color: colorScheme.primary.withValues(alpha: 0.28),
                width: BkBorderWidth.strong,
              ),
              boxShadow: const [BkShadow.raised],
            ),
            child: ClipOval(
              child: imageProvider != null
                  ? Image(
                      image: imageProvider,
                      fit: BoxFit.cover,
                      width: size,
                      height: size,
                      errorBuilder: (context, error, stackTrace) {
                        return Icon(
                          Icons.person_outline_rounded,
                          size: size * 0.52,
                          color: tokens['muted']!,
                        );
                      },
                    )
                  : Icon(
                      Icons.person_outline_rounded,
                      size: size * 0.52,
                      color: tokens['muted']!,
                    ),
            ),
          ),
          if (_isUploadingImage)
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.black.withValues(alpha: 0.45),
              ),
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    colorScheme.onPrimary,
                  ),
                ),
              ),
            ),
          PositionedDirectional(
            bottom: 0,
            end: 0,
            child: Material(
              color: colorScheme.primary,
              shape: CircleBorder(
                side: BorderSide(
                  color: tokens['surface']!,
                  width: BkBorderWidth.strong,
                ),
              ),
              elevation: BkElevation.raised,
              child: InkWell(
                key: const ValueKey('profile_change_photo_button'),
                customBorder: const CircleBorder(),
                onTap: _isUploadingImage ? null : _showImagePickerOptions,
                child: Padding(
                  padding: EdgeInsets.all(buttonSize * 0.22),
                  child: Icon(
                    Icons.camera_alt_outlined,
                    color: colorScheme.onPrimary,
                    size: buttonSize * 0.54,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGridRow({
    required bool isWide,
    required Widget first,
    required Widget second,
    double gap = BkSpace.lg,
  }) {
    if (isWide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: first),
          SizedBox(width: gap),
          Expanded(child: second),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        first,
        SizedBox(height: gap),
        second,
      ],
    );
  }

  Widget _buildFieldGroup({
    required String label,
    required Map<String, Color> tokens,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: BkFontSize.caption + 1,
            fontWeight: FontWeight.w600,
            color: tokens['text']!,
          ),
        ),
        const SizedBox(height: BkSpace.xs + 2),
        child,
      ],
    );
  }

  InputDecoration _inputDecoration({
    required Map<String, Color> tokens,
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, size: BkIconSize.medium),
      suffixIcon: suffix,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: BkSpace.md,
        vertical: BkSpace.md,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(BkRadius.md),
        borderSide: BorderSide(color: tokens['border']!),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(BkRadius.md),
        borderSide: BorderSide(color: tokens['border']!),
      ),
      filled: true,
      fillColor: tokens['surface']!,
    );
  }

  Widget _buildSectionHeader({
    required IconData icon,
    required String title,
    required Map<String, Color> tokens,
    required ColorScheme colorScheme,
    Widget? trailing,
  }) {
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: colorScheme.primary.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(BkRadius.sm),
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: BkIconSize.small + 2,
            color: colorScheme.primary,
          ),
        ),
        const SizedBox(width: BkSpace.sm),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: BkFontSize.body,
              fontWeight: FontWeight.w600,
              color: tokens['text']!,
            ),
          ),
        ),
        if (trailing != null) trailing,
      ],
    );
  }

  Widget _buildHeaderCard({
    required bool isWide,
    required AppLocalizations l10n,
    required Map<String, Color> tokens,
    required ColorScheme colorScheme,
  }) {
    final displayName = _nameController.text.trim().isNotEmpty
        ? _nameController.text.trim()
        : l10n.myProfile;
    final displayEmail = _emailController.text.trim().isNotEmpty
        ? _emailController.text.trim()
        : l10n.profileNoEmail;

    final activeBadge = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: BkSpace.sm + 2,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: tokens['successSurface']!,
        borderRadius: BorderRadius.circular(BkRadius.pill),
        border: Border.all(
          color: tokens['success']!.withValues(alpha: 0.35),
          width: BkBorderWidth.hairline,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.check_circle_outline_rounded,
            size: BkIconSize.small - 2,
            color: tokens['success']!,
          ),
          const SizedBox(width: BkSpace.xs),
          Text(
            l10n.profileActiveBadge,
            style: TextStyle(
              fontSize: BkFontSize.caption,
              fontWeight: FontWeight.w600,
              color: tokens['success']!,
            ),
          ),
        ],
      ),
    );

    final refreshButton = !widget.showAppBar
        ? Tooltip(
            message: l10n.profileRefreshTooltip,
            child: SizedBox(
              width: 34,
              height: 34,
              child: Material(
                color: tokens['surfaceAlt']!,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(BkRadius.sm),
                  side: BorderSide(
                    color: tokens['border']!,
                    width: BkBorderWidth.hairline,
                  ),
                ),
                child: InkWell(
                  key: const ValueKey('profile_refresh_button'),
                  onTap: _isLoading ? null : _loadProfile,
                  borderRadius: BorderRadius.circular(BkRadius.sm),
                  child: Icon(
                    Icons.refresh_rounded,
                    size: BkIconSize.small + 2,
                    color: tokens['text']!,
                  ),
                ),
              ),
            ),
          )
        : null;

    return BkCard(
      child: Padding(
        padding: EdgeInsets.all(isWide ? BkSpace.xl : BkSpace.lg),
        child: isWide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _buildAvatarWidget(
                    tokens: tokens,
                    colorScheme: colorScheme,
                    size: 96,
                  ),
                  const SizedBox(width: BkSpace.xl),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: BkSpace.sm,
                          runSpacing: BkSpace.xs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              displayName,
                              style: TextStyle(
                                fontSize: BkFontSize.body + 4,
                                fontWeight: FontWeight.w700,
                                color: tokens['text']!,
                              ),
                            ),
                            activeBadge,
                          ],
                        ),
                        const SizedBox(height: BkSpace.xs + 2),
                        Row(
                          children: [
                            Icon(
                              Icons.email_outlined,
                              size: BkIconSize.small,
                              color: tokens['muted']!,
                            ),
                            const SizedBox(width: BkSpace.xs + 2),
                            Expanded(
                              child: Text(
                                displayEmail,
                                style: TextStyle(
                                  fontSize: BkFontSize.small,
                                  color: tokens['muted']!,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        if (_selectedBirthDate != null) ...[
                          const SizedBox(height: BkSpace.xs),
                          Row(
                            children: [
                              Icon(
                                Icons.cake_outlined,
                                size: BkIconSize.small,
                                color: tokens['muted']!,
                              ),
                              const SizedBox(width: BkSpace.xs + 2),
                              Text(
                                _formatDate(_selectedBirthDate),
                                style: TextStyle(
                                  fontSize: BkFontSize.caption + 1,
                                  color: tokens['muted']!,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (refreshButton != null) ...[
                    const SizedBox(width: BkSpace.md),
                    refreshButton,
                  ],
                ],
              )
            : Column(
                children: [
                  if (refreshButton != null)
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: refreshButton,
                    ),
                  _buildAvatarWidget(
                    tokens: tokens,
                    colorScheme: colorScheme,
                    size: 88,
                  ),
                  const SizedBox(height: BkSpace.md),
                  Text(
                    displayName,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: BkFontSize.body + 2,
                      fontWeight: FontWeight.w700,
                      color: tokens['text']!,
                    ),
                  ),
                  const SizedBox(height: BkSpace.xs),
                  Text(
                    displayEmail,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: BkFontSize.small,
                      color: tokens['muted']!,
                    ),
                  ),
                  const SizedBox(height: BkSpace.sm),
                  activeBadge,
                ],
              ),
      ),
    );
  }

  String _resolveAccountTypeLabel(BuildContext context, AppLocalizations l10n) {
    AuthState? authState;
    try {
      authState = context.watch<AuthCubit>().state;
    } catch (_) {}
    if (authState != null && authState.roles.isNotEmpty) {
      return authState.roles.join(' · ');
    }
    return l10n.profileAccountTypeDefault;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = BkThemeTokens.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final phoneTypeLabels = _phoneTypeLabels(l10n);
    final accountTypeLabel = _resolveAccountTypeLabel(context, l10n);

    return Scaffold(
      key: const ValueKey('profile_page'),
      backgroundColor: tokens['background']!,
      appBar: widget.showAppBar
          ? AppBar(
              backgroundColor: tokens['surface']!,
              foregroundColor: tokens['text']!,
              surfaceTintColor: Colors.transparent,
              elevation: BkElevation.flat,
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(BkBorderWidth.hairline),
                child: Container(
                  height: BkBorderWidth.hairline,
                  color: tokens['border']!,
                ),
              ),
              title: Text(
                l10n.myProfile,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: tokens['text']!,
                ),
              ),
              actions: [
                IconButton(
                  key: const ValueKey('profile_refresh_button'),
                  icon: const Icon(Icons.refresh_rounded),
                  tooltip: l10n.profileRefreshTooltip,
                  onPressed: _isLoading ? null : _loadProfile,
                ),
              ],
            )
          : null,
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: BkSpace.lg),
                  Text(
                    l10n.profileLoading,
                    style: TextStyle(
                      fontSize: BkFontSize.small,
                      color: tokens['muted']!,
                    ),
                  ),
                ],
              ),
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 640;
                final cardMaxWidth = isWide ? 840.0 : 480.0;
                final horizontalPadding = isWide ? BkSpace.xl : BkSpace.lg;

                return Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                      vertical: BkSpace.xl,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: cardMaxWidth),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_hasLoadError) ...[
                            Container(
                              padding: const EdgeInsets.all(BkSpace.md),
                              margin: const EdgeInsets.only(bottom: BkSpace.lg),
                              decoration: BoxDecoration(
                                color: tokens['warningSurface']!,
                                borderRadius: BorderRadius.circular(
                                  BkRadius.md,
                                ),
                                border: Border.all(
                                  color: tokens['warning']!.withValues(
                                    alpha: 0.35,
                                  ),
                                  width: BkBorderWidth.hairline,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.info_outline_rounded,
                                    color: tokens['warning']!,
                                  ),
                                  const SizedBox(width: BkSpace.sm),
                                  Expanded(
                                    child: Text(
                                      _errorMessage ??
                                          l10n.profileLoadErrorFallback,
                                      style: TextStyle(
                                        color: tokens['warning']!,
                                        fontSize: BkFontSize.small,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: _loadProfile,
                                    child: Text(l10n.retry),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          // Responsive Profile Header Overview
                          _buildHeaderCard(
                            isWide: isWide,
                            l10n: l10n,
                            tokens: tokens,
                            colorScheme: colorScheme,
                          ),
                          const SizedBox(height: BkSpace.lg),

                          // Personal Information Card
                          BkCard(
                            child: Padding(
                              padding: EdgeInsets.all(
                                isWide ? BkSpace.xl : BkSpace.lg,
                              ),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    _buildSectionHeader(
                                      icon: Icons.person_outline_rounded,
                                      title: l10n.profileBasicInfoTitle,
                                      tokens: tokens,
                                      colorScheme: colorScheme,
                                    ),
                                    Divider(
                                      height: BkSpace.xl,
                                      color: tokens['border']!,
                                    ),

                                    // Grid Row 1: Full Name & Email
                                    _buildGridRow(
                                      isWide: isWide,
                                      first: _buildFieldGroup(
                                        label: l10n.profileFullNameLabel,
                                        tokens: tokens,
                                        child: TextFormField(
                                          key: const ValueKey(
                                            'profile_full_name_field',
                                          ),
                                          controller: _nameController,
                                          decoration: _inputDecoration(
                                            tokens: tokens,
                                            hint: l10n.profileFullNameHint,
                                            icon: Icons.badge_outlined,
                                          ),
                                          validator: (v) {
                                            if (v == null || v.trim().isEmpty) {
                                              return l10n
                                                  .profileFullNameRequired;
                                            }
                                            return null;
                                          },
                                        ),
                                      ),
                                      second: _buildFieldGroup(
                                        label: l10n.profileEmailLabel,
                                        tokens: tokens,
                                        child: TextFormField(
                                          key: const ValueKey(
                                            'profile_email_field',
                                          ),
                                          controller: _emailController,
                                          keyboardType:
                                              TextInputType.emailAddress,
                                          decoration: _inputDecoration(
                                            tokens: tokens,
                                            hint: l10n.emailHint,
                                            icon: Icons.email_outlined,
                                          ),
                                          validator: (v) {
                                            if (v == null || v.trim().isEmpty) {
                                              return l10n.profileEmailRequired;
                                            }
                                            if (!v.contains('@') ||
                                                !v.contains('.')) {
                                              return l10n.invalidEmail;
                                            }
                                            return null;
                                          },
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: BkSpace.lg),

                                    // Grid Row 2: Birth Date & Account Type
                                    _buildGridRow(
                                      isWide: isWide,
                                      first: _buildFieldGroup(
                                        label: l10n.profileBirthDateLabel,
                                        tokens: tokens,
                                        child: TextFormField(
                                          controller: _birthDateController,
                                          readOnly: true,
                                          onTap: _selectBirthDate,
                                          decoration: _inputDecoration(
                                            tokens: tokens,
                                            hint: 'YYYY-MM-DD',
                                            icon: Icons.cake_outlined,
                                            suffix: IconButton(
                                              icon: const Icon(
                                                Icons.calendar_month_outlined,
                                              ),
                                              onPressed: _selectBirthDate,
                                            ),
                                          ),
                                        ),
                                      ),
                                      second: _buildFieldGroup(
                                        label: l10n.profileAccountTypeLabel,
                                        tokens: tokens,
                                        child: Container(
                                          height: 48,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: BkSpace.md,
                                          ),
                                          decoration: BoxDecoration(
                                            color: tokens['surfaceAlt']!,
                                            borderRadius: BorderRadius.circular(
                                              BkRadius.md,
                                            ),
                                            border: Border.all(
                                              color: tokens['border']!,
                                              width: BkBorderWidth.hairline,
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.shield_outlined,
                                                color: colorScheme.primary,
                                                size: BkIconSize.medium,
                                              ),
                                              const SizedBox(width: BkSpace.sm),
                                              Expanded(
                                                child: Text(
                                                  accountTypeLabel,
                                                  style: TextStyle(
                                                    fontSize: BkFontSize.small,
                                                    fontWeight: FontWeight.w600,
                                                    color: tokens['text']!,
                                                  ),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: BkSpace.xl),

                                    // Save Basic Info Button
                                    Align(
                                      alignment: AlignmentDirectional.centerEnd,
                                      child: FilledButton(
                                        key: const ValueKey(
                                          'profile_save_button',
                                        ),
                                        onPressed: (_isSaving || _isLoading)
                                            ? null
                                            : _saveProfile,
                                        style: FilledButton.styleFrom(
                                          minimumSize: const Size(0, 44),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: BkSpace.xl,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              BkRadius.md,
                                            ),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            _isSaving
                                                ? SizedBox(
                                                    width: 18,
                                                    height: 18,
                                                    child: CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                      valueColor:
                                                          AlwaysStoppedAnimation<
                                                            Color
                                                          >(
                                                            colorScheme
                                                                .onPrimary,
                                                          ),
                                                    ),
                                                  )
                                                : const Icon(
                                                    Icons.check_rounded,
                                                    size: BkIconSize.medium,
                                                  ),
                                            const SizedBox(width: BkSpace.sm),
                                            Flexible(
                                              child: Text(
                                                _isSaving
                                                    ? l10n.profileSaving
                                                    : l10n.profileSaveButton,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: BkSpace.lg),

                          // Phone Numbers Card
                          BkCard(
                            child: Padding(
                              padding: EdgeInsets.all(
                                isWide ? BkSpace.xl : BkSpace.lg,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _buildSectionHeader(
                                    icon: Icons.phone_outlined,
                                    title: l10n.profilePhoneNumbersTitle,
                                    tokens: tokens,
                                    colorScheme: colorScheme,
                                    trailing: TextButton.icon(
                                      onPressed: _addPhoneField,
                                      icon: const Icon(
                                        Icons.add_rounded,
                                        size: BkIconSize.small + 2,
                                      ),
                                      label: Text(l10n.profileAddPhone),
                                    ),
                                  ),
                                  Divider(
                                    height: BkSpace.xl,
                                    color: tokens['border']!,
                                  ),
                                  ..._phoneEntries.asMap().entries.map((entry) {
                                    final index = entry.key;
                                    final item = entry.value;
                                    return Padding(
                                      key: ValueKey('phone_row_${item.id}'),
                                      padding: const EdgeInsets.only(
                                        bottom: BkSpace.md,
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          // Phone number input
                                          Expanded(
                                            flex: 3,
                                            child: TextFormField(
                                              controller: item.controller,
                                              keyboardType: TextInputType.phone,
                                              decoration: _inputDecoration(
                                                tokens: tokens,
                                                hint: l10n.phoneHint,
                                                icon: Icons.phone_outlined,
                                              ),
                                              validator: (v) {
                                                if (index == 0 &&
                                                    (v == null ||
                                                        v.trim().isEmpty)) {
                                                  return l10n
                                                      .profilePrimaryPhoneRequired;
                                                }
                                                return null;
                                              },
                                            ),
                                          ),
                                          const SizedBox(width: BkSpace.sm),

                                          // Phone type dropdown
                                          Expanded(
                                            flex: 2,
                                            child:
                                                DropdownButtonFormField<String>(
                                                  key: ValueKey(
                                                    'phone_type_${item.id}',
                                                  ),
                                                  initialValue:
                                                      phoneTypeLabels
                                                          .containsKey(
                                                            item.type,
                                                          )
                                                      ? item.type
                                                      : 'Mobile',
                                                  decoration: _inputDecoration(
                                                    tokens: tokens,
                                                    hint: l10n
                                                        .profilePhoneTypeHint,
                                                    icon: Icons.label_outline,
                                                  ),
                                                  items: phoneTypeLabels.entries
                                                      .map((e) {
                                                        return DropdownMenuItem<
                                                          String
                                                        >(
                                                          value: e.key,
                                                          child: Text(e.value),
                                                        );
                                                      })
                                                      .toList(),
                                                  onChanged: (val) {
                                                    if (val != null) {
                                                      setState(
                                                        () => item.type = val,
                                                      );
                                                    }
                                                  },
                                                ),
                                          ),

                                          // Delete button (if more than 1 item)
                                          if (_phoneEntries.length > 1) ...[
                                            const SizedBox(width: BkSpace.xs),
                                            IconButton(
                                              icon: Icon(
                                                Icons.delete_outline_rounded,
                                                color: tokens['danger']!,
                                              ),
                                              tooltip: l10n
                                                  .profileRemovePhoneTooltip,
                                              onPressed: () =>
                                                  _removePhoneField(index),
                                            ),
                                          ],
                                        ],
                                      ),
                                    );
                                  }),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: BkSpace.lg),

                          // Working Days & Shift Schedule Card
                          WorkingDaysSection(
                            userId: _userId,
                            workingDaysService: _workingDaysService,
                            isWide: isWide,
                          ),
                          const SizedBox(height: BkSpace.lg),

                          // Change Password Card
                          BkCard(
                            child: Padding(
                              padding: EdgeInsets.all(
                                isWide ? BkSpace.xl : BkSpace.lg,
                              ),
                              child: Form(
                                key: _passwordFormKey,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    _buildSectionHeader(
                                      icon: Icons.lock_outline_rounded,
                                      title: l10n.profileChangePasswordTitle,
                                      tokens: tokens,
                                      colorScheme: colorScheme,
                                    ),
                                    Divider(
                                      height: BkSpace.xl,
                                      color: tokens['border']!,
                                    ),

                                    // Grid Row: New Password & Confirmed Password
                                    _buildGridRow(
                                      isWide: isWide,
                                      first: _buildFieldGroup(
                                        label: l10n.profileNewPasswordLabel,
                                        tokens: tokens,
                                        child: TextFormField(
                                          controller: _newPasswordController,
                                          obscureText: _obscureNewPassword,
                                          decoration: _inputDecoration(
                                            tokens: tokens,
                                            hint: l10n.profileNewPasswordHint,
                                            icon: Icons.lock_outline_rounded,
                                            suffix: IconButton(
                                              icon: Icon(
                                                _obscureNewPassword
                                                    ? Icons.visibility_off
                                                    : Icons.visibility,
                                              ),
                                              onPressed: () {
                                                setState(
                                                  () => _obscureNewPassword =
                                                      !_obscureNewPassword,
                                                );
                                              },
                                            ),
                                          ),
                                          validator: (v) {
                                            if (v == null || v.trim().isEmpty) {
                                              return l10n
                                                  .profileNewPasswordRequired;
                                            }
                                            if (v.trim().length < 6) {
                                              return l10n.passwordTooShort;
                                            }
                                            return null;
                                          },
                                        ),
                                      ),
                                      second: _buildFieldGroup(
                                        label: l10n.profileConfirmPasswordLabel,
                                        tokens: tokens,
                                        child: TextFormField(
                                          controller:
                                              _confirmedPasswordController,
                                          obscureText:
                                              _obscureConfirmedPassword,
                                          decoration: _inputDecoration(
                                            tokens: tokens,
                                            hint:
                                                l10n.profileConfirmPasswordHint,
                                            icon: Icons.lock_reset_rounded,
                                            suffix: IconButton(
                                              icon: Icon(
                                                _obscureConfirmedPassword
                                                    ? Icons.visibility_off
                                                    : Icons.visibility,
                                              ),
                                              onPressed: () {
                                                setState(
                                                  () => _obscureConfirmedPassword =
                                                      !_obscureConfirmedPassword,
                                                );
                                              },
                                            ),
                                          ),
                                          validator: (v) {
                                            if (v == null || v.trim().isEmpty) {
                                              return l10n
                                                  .profileConfirmPasswordRequired;
                                            }
                                            if (v !=
                                                _newPasswordController.text) {
                                              return l10n
                                                  .profilePasswordsMismatch;
                                            }
                                            return null;
                                          },
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: BkSpace.lg),

                                    // Update Password Button
                                    Align(
                                      alignment: AlignmentDirectional.centerEnd,
                                      child: FilledButton(
                                        onPressed: _isChangingPassword
                                            ? null
                                            : _changePassword,
                                        style: FilledButton.styleFrom(
                                          backgroundColor:
                                              colorScheme.secondary,
                                          foregroundColor:
                                              colorScheme.onSecondary,
                                          minimumSize: const Size(0, 44),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: BkSpace.xl,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              BkRadius.md,
                                            ),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            _isChangingPassword
                                                ? SizedBox(
                                                    width: 18,
                                                    height: 18,
                                                    child: CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                      valueColor:
                                                          AlwaysStoppedAnimation<
                                                            Color
                                                          >(
                                                            colorScheme
                                                                .onSecondary,
                                                          ),
                                                    ),
                                                  )
                                                : const Icon(
                                                    Icons.key_rounded,
                                                    size: BkIconSize.medium,
                                                  ),
                                            const SizedBox(width: BkSpace.sm),
                                            Flexible(
                                              child: Text(
                                                _isChangingPassword
                                                    ? l10n.profileUpdatingPassword
                                                    : l10n.profileUpdatePasswordButton,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
