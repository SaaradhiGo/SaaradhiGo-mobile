import 'package:cached_network_image_ce/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../ui/appearance_settings.dart' show sgStrings;

import 'package:go_router/go_router.dart';

import '../../navigation/auth_gate.dart';

import 'package:provider/provider.dart';

import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../../core/api_image.dart';
import '../../core/market/market_config.dart';
import '../../core/market/market_config_store.dart';
import '../../providers/auth_provider.dart';
import '../../services/referral_service.dart';
import '../../services/token_store.dart';

import '../../ui/sg_tokens.dart';
import '../../ui/sg_text.dart';
import '../../l10n/current_strings.dart';
import '../../ui/sg_banner.dart';

/// The profile update body: only what the rider filled in.
///
/// Every field used to be sent, blanks as "". The server reads `dob: ""` as
/// an invalid date and refuses the whole update, so a returning rider with no
/// date of birth on file could not get past this screen to book a ride (seen
/// on the QA emulator, product phase 1). Every field is optional server-side.
@visibleForTesting
Map<String, dynamic> profileUpdatePayload(Map<String, dynamic> fields) => {
  for (final e in fields.entries)
    if (e.value != null && !(e.value is String && (e.value as String).isEmpty))
      e.key: e.value,
};

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({
    super.key,
    this.referralService,
    this.marketStore,
    this.locate,
  });

  /// Injected by tests; the app uses the real service.
  final ReferralService? referralService;
  final MarketConfigStore? marketStore;

  /// Where the rider is, if the app can tell without asking. Injected by
  /// tests; the app uses [_lastKnownLocation].
  final Future<LatLng?> Function()? locate;

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  /// Null until the rider chooses: nothing is preselected.
  String? _selectedGender;

  /// Name and email given at sign-up are not asked again.
  bool _askName = true;
  bool _askEmail = true;
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _dobController = TextEditingController();
  final TextEditingController _emergencyContactController =
      TextEditingController();
  final TextEditingController _houseNoController = TextEditingController();
  final TextEditingController _streetNameController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _zipCodeController = TextEditingController();
  final TextEditingController _referralController = TextEditingController();
  MarketConfigStore get _market =>
      widget.marketStore ?? MarketConfigStore.instance;

  /// The live city the rider chose (app-config `cities[].code`, which is the
  /// backend's GeoNode code, e.g. IN-TG-HYD). Null: nothing chosen.
  String? _homeCityCode;

  /// The picker is shown only when the server named live cities. The built-in
  /// fallback city is not a server code, so it never becomes a picker.
  List<CityConfig> get _pickerCities =>
      _market.current.isBuiltIn ? const [] : _market.current.cities;

  XFile? _selectedImage;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final given = Provider.of<AuthProvider>(context, listen: false);
    _askName = (given.fullName ?? '').trim().isEmpty;
    _askEmail = (given.email ?? '').trim().isEmpty;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (auth.fullName != null) _nameController.text = auth.fullName!;
      if (auth.email != null) _emailController.text = auth.email!;
      if (auth.dob != null) {
        final d = DateTime.tryParse(auth.dob!);
        _dobController.text = d == null
            ? auth.dob!
            : _market.current.formatFieldDate(d);
      }
      if (auth.emergencyContact != null) {
        _emergencyContactController.text = auth.emergencyContact!;
      }
      if (auth.houseNo != null) _houseNoController.text = auth.houseNo!;
      if (auth.street != null) _streetNameController.text = auth.street!;
      if (auth.city != null) _cityController.text = auth.city!;
      if (auth.zipCode != null) _zipCodeController.text = auth.zipCode!;
      _preselectCity();
      if (auth.gender != null) {
        final g = auth.gender!.toLowerCase();
        if (g == 'male' || g == 'female' || g == 'other') {
          setState(() {
            _selectedGender =
                auth.gender![0].toUpperCase() +
                auth.gender!.substring(1).toLowerCase();
          });
        }
      }
      if (auth.localAvatarPath != null && auth.localAvatarPath!.isNotEmpty) {
        if (!kIsWeb) {
          final f = File(auth.localAvatarPath!);
          if (f.existsSync()) {
            setState(() {
              _selectedImage = XFile(f.path);
            });
          }
        } else {
          setState(() {
            _selectedImage = XFile(auth.localAvatarPath!);
          });
        }
      }
    });
  }

  /// Pre-selects the city the rider already gave, else the live city they are
  /// in right now. Nothing is guessed beyond that.
  Future<void> _preselectCity() async {
    final cities = _pickerCities;
    if (cities.isEmpty) return;
    final saved = _cityController.text.trim().toLowerCase();
    CityConfig? pick;
    if (saved.isNotEmpty) {
      for (final c in cities) {
        if (c.name.toLowerCase() == saved) pick = c;
      }
    } else {
      try {
        final here = await (widget.locate ?? _lastKnownLocation)();
        pick = _market.cityAt(here);
      } catch (_) {}
    }
    if (pick != null && mounted && _homeCityCode == null) {
      setState(() {
        _homeCityCode = pick!.code;
        _cityController.text = pick.name;
      });
    }
  }

  /// The device's last known position, only if location permission is already
  /// granted: this screen never raises a permission prompt.
  static Future<LatLng?> _lastKnownLocation() async {
    if (kIsWeb) return null;
    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return null;
    }
    final p = await Geolocator.getLastKnownPosition();
    return p == null ? null : LatLng(p.latitude, p.longitude);
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(const Duration(days: 365 * 18)),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              surface: SgColors.bg200,
              onSurface: SgColors.ink,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _dobController.text = _market.current.formatFieldDate(picked);
      });
    }
  }

  Future<void> _showImageSourceActionSheet(BuildContext context) async {
    showModalBottomSheet(
      context: context,
      backgroundColor: SgColors.bg200,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: SgColors.bg300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              sgStringsNow().pfChooseImageFrom.toUpperCase(),
              style: TextStyle(
                color: SgColors.inkMuted,
                fontSize: SgText.sizeSmall,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: Icon(Icons.camera_alt_rounded, color: SgColors.goldText),
              title: Text(
                sgStringsNow().pfCamera,
                style: TextStyle(
                  color: SgColors.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: Icon(
                Icons.photo_library_rounded,
                color: SgColors.goldText,
              ),
              title: Text(
                sgStringsNow().pfGallery,
                style: TextStyle(
                  color: SgColors.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(source: source);
      if (image != null) {
        setState(() {
          _selectedImage = image;
        });
        if (mounted) {
          final authProvider = Provider.of<AuthProvider>(
            context,
            listen: false,
          );
          authProvider.setLocalAvatarPath(image.path);
        }
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
      if (mounted) {
        showSgBanner(context, sgStrings(context).pickImageFailed, error: true);
      }
    }
  }

  void _saveAndContinue() async {
    final Map<String, dynamic> profileData = profileUpdatePayload({
      'full_name': _nameController.text.trim(),
      'email': _emailController.text.trim(),
      'gender': _selectedGender?.toLowerCase(),
      'dob':
          _market.current.isoFromFieldDate(_dobController.text) ??
          _dobController.text.trim(),
      'emergency_contact': _emergencyContactController.text.trim(),
      'house_no': _houseNoController.text.trim(),
      'street': _streetNameController.text.trim(),
      'city': _cityController.text.trim(),
      'zip_code': _zipCodeController.text.trim(),
      if (_homeCityCode != null) 'home_city': _homeCityCode,
    });

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final success = await authProvider.updateProfile(profileData);

    if (success) {
      // The referral code is optional and never blocks sign-up: whatever
      // happens to it, the rider still goes on to the app.
      final referralNote = await _attachReferral();
      if (mounted) {
        if (referralNote != null) {
          showSgBanner(context, referralNote);
        }
        finishSignIn(context);
      }
    } else {
      if (mounted) {
        showSgBanner(
          context,
          authProvider.error ?? sgStringsNow().pfUpdateFailed,
          error: true,
        );
      }
    }
  }

  /// Tries to use the typed referral code. Returns a message to show when it
  /// could not be used, null when there was nothing to do or it worked.
  Future<String?> _attachReferral() async {
    final code = _referralController.text.trim();
    if (code.isEmpty) return null;
    try {
      final token = await TokenStore.readAccessToken();
      if (token == null || token.isEmpty) return null;
      final result = await (widget.referralService ?? ReferralService()).attach(
        token,
        code,
      );
      return result.ok ? sgStringsNow().pfReferralAdded : result.message;
    } catch (_) {
      return null;
    }
  }

  Widget _buildTextField(
    String label,
    String placeholder, {
    IconData? leadingIcon,
    IconData? suffixIcon,
    TextInputType keyboardType = TextInputType.text,
    TextEditingController? controller,
    bool readOnly = false,
    VoidCallback? onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: SgText.sizeSmall,
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          height: 56,
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: colorScheme.outline.withValues(alpha: 0.2),
            ),
          ),
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            readOnly: readOnly,
            onTap: onTap,
            style: TextStyle(
              fontSize: SgText.sizeBody,
              fontWeight: FontWeight.w600,
            ),
            decoration: InputDecoration(
              hintText: placeholder,
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(
                horizontal: (leadingIcon != null || suffixIcon != null)
                    ? 0
                    : 16,
                vertical: 16,
              ),
              prefixIcon: leadingIcon != null
                  ? Icon(leadingIcon, color: SgColors.gold500)
                  : null,
              suffixIcon: suffixIcon != null
                  ? Icon(suffixIcon, color: SgColors.gold500, size: 20)
                  : null,
              hintStyle: TextStyle(
                color: SgColors.inkSubtle,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCityPicker() {
    final colorScheme = Theme.of(context).colorScheme;
    final cities = _pickerCities;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          sgStringsNow().pfCity,
          style: TextStyle(
            fontSize: SgText.sizeSmall,
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: colorScheme.outline.withValues(alpha: 0.2),
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              key: const Key('city_picker'),
              isExpanded: true,
              value: cities.any((c) => c.code == _homeCityCode)
                  ? _homeCityCode
                  : null,
              hint: Text(
                sgStringsNow().pfSelectCity,
                style: TextStyle(
                  color: colorScheme.onSurface.withValues(alpha: 0.4),
                ),
              ),
              items: [
                for (final c in cities)
                  DropdownMenuItem(value: c.code, child: Text(c.name)),
              ],
              onChanged: (code) {
                if (code == null) return;
                setState(() {
                  _homeCityCode = code;
                  _cityController.text = cities
                      .firstWhere((c) => c.code == code)
                      .name;
                });
              },
            ),
          ),
        ),
      ],
    );
  }

  /// A way out of profile setup: ask, then sign out and go to sign-in.
  Future<void> _confirmSignOut() async {
    final l = sgStringsNow();
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        key: const Key('signout_dialog'),
        title: Text(l.signOutConfirmTitle),
        content: Text(l.signOutConfirmBody),
        actions: [
          TextButton(
            key: const Key('signout_cancel'),
            onPressed: () => Navigator.pop(c, false),
            child: Text(l.cancel),
          ),
          TextButton(
            key: const Key('signout_confirm'),
            onPressed: () => Navigator.pop(c, true),
            child: Text(l.accountSignOut),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    await Provider.of<AuthProvider>(context, listen: false).logout();
    if (!mounted) return;
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          sgStringsNow().pfCompleteProfile,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: SgText.sizeTitle,
          ),
        ),
        centerTitle: true,
        backgroundColor: colorScheme.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colorScheme.onSurface),
          onPressed: () => context.pop(),
        ),
        actions: [
          PopupMenuButton<String>(
            key: const Key('signout_menu'),
            onSelected: (v) {
              if (v == 'signout') _confirmSignOut();
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'signout',
                key: const Key('signout_menu_item'),
                child: Text(sgStringsNow().accountSignOut),
              ),
            ],
          ),
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.only(
              left: 20,
              right: 20,
              top: 24,
              bottom: 100,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Stack(
                    children: [
                      Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: colorScheme.surfaceContainerHighest,
                          border: Border.all(
                            color: SgColors.gold500.withValues(alpha: 0.5),
                            width: 2,
                          ),
                          image: _selectedImage != null
                              ? DecorationImage(
                                  image: kIsWeb
                                      ? NetworkImage(_selectedImage!.path)
                                            as ImageProvider
                                      : FileImage(File(_selectedImage!.path)),
                                  fit: BoxFit.cover,
                                )
                              : context.watch<AuthProvider>().avatarUrl != null
                              ? DecorationImage(
                                  image: CachedNetworkImageProvider(
                                    apiImageUrl(
                                          context
                                              .watch<AuthProvider>()
                                              .avatarUrl,
                                        ) ??
                                        '',
                                    headers: apiImageHeaders(
                                      apiImageUrl(
                                        context.watch<AuthProvider>().avatarUrl,
                                      ),
                                    ),
                                  ),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child:
                            _selectedImage == null &&
                                context.watch<AuthProvider>().avatarUrl == null
                            ? Icon(
                                Icons.person,
                                size: 60,
                                color: colorScheme.onSurfaceVariant,
                              )
                            : null,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: () => _showImageSourceActionSheet(context),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: SgColors.gold500,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: colorScheme.surface,
                                width: 2,
                              ),
                            ),
                            child: Icon(
                              Icons.edit,
                              color: SgColors.onGold,
                              size: 16,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                if (_askName) ...[
                  _buildTextField(
                    sgStringsNow().pfFullName,
                    sgStringsNow().pfEnterFullName,
                    controller: _nameController,
                  ),
                  const SizedBox(height: 16),
                ],
                if (_askEmail) ...[
                  _buildTextField(
                    sgStringsNow().pfEmail,
                    'alex@example.com',
                    keyboardType: TextInputType.emailAddress,
                    controller: _emailController,
                  ),
                  const SizedBox(height: 16),
                ],

                // Gender Segmented Control
                Text(
                  sgStringsNow().pfGender,
                  style: TextStyle(
                    fontSize: SgText.sizeSmall,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  height: 56,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.3,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: colorScheme.outline.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: ['Male', 'Female', 'Other'].map((gender) {
                      final isSelected = _selectedGender == gender;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedGender = gender;
                            });
                          },
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? SgColors.gold500
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              genderLabel(gender),
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: isSelected
                                    ? SgColors.onGold
                                    : colorScheme.onSurface.withValues(
                                        alpha: 0.6,
                                      ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 16),
                _buildTextField(
                  sgStringsNow().pfDob,
                  _market.current.dateFieldHint,
                  controller: _dobController,
                  readOnly: true,
                  onTap: () => _selectDate(context),
                  suffixIcon: Icons.calendar_today,
                ),

                // Hidden unless a referral offer is live for riders here.
                ListenableBuilder(
                  listenable: _market,
                  builder: (context, _) => _market.current.referralsAvailable
                      ? Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: KeyedSubtree(
                            key: const Key('referral_field'),
                            child: _buildTextField(
                              'Referral code (optional)',
                              "Enter a friend's code",
                              controller: _referralController,
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),

                const SizedBox(height: 32),
                Row(
                  children: [
                    Icon(Icons.shield, color: SgColors.gold500),
                    const SizedBox(width: 8),
                    Text(
                      sgStringsNow().pfSafetyFirst,
                      style: TextStyle(
                        fontSize: SgText.sizeTitle,
                        fontWeight: FontWeight.w600,
                        color: SgColors.gold500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  sgStringsNow().pfEmergencyContact,
                  _market.current.phoneHint ?? sgStringsNow().pfPhoneHint,
                  leadingIcon: Icons.call,
                  keyboardType: TextInputType.phone,
                  controller: _emergencyContactController,
                ),
                Text(
                  sgStringsNow().pfEmergencyNote,
                  style: TextStyle(
                    fontSize: SgText.sizeSmall,
                    color: colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),

                const SizedBox(height: 32),
                Row(
                  children: [
                    Icon(
                      Icons.home,
                      color: colorScheme.onSurface.withValues(alpha: 0.4),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      sgStringsNow().pfResidential,
                      style: TextStyle(
                        fontSize: SgText.sizeTitle,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: colorScheme.outline.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            flex: 1,
                            child: _buildTextField(
                              'House / Apt',
                              '12A',
                              controller: _houseNoController,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 2,
                            child: _buildTextField(
                              sgStringsNow().pfStreet,
                              _market.current.streetAddressHint,
                              controller: _streetNameController,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: _pickerCities.isEmpty
                                ? _buildTextField(
                                    sgStringsNow().pfCity,
                                    sgStringsNow().pfCityHint,
                                    controller: _cityController,
                                  )
                                : _buildCityPicker(),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 1,
                            child: _buildTextField(
                              _market.current.postalCodeLabel,
                              _market.current.postalCodeHint,
                              controller: _zipCodeController,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Bottom button
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colorScheme.surface.withValues(alpha: 0.9),
                border: Border(
                  top: BorderSide(
                    color: colorScheme.outline.withValues(alpha: 0.1),
                  ),
                ),
              ),
              child: SizedBox(
                height: 56,
                child: Consumer<AuthProvider>(
                  builder: (context, auth, child) {
                    return ElevatedButton(
                      onPressed: auth.isLoading ? null : _saveAndContinue,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SgColors.gold500,
                        foregroundColor: SgColors.onGold,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: auth.isLoading
                          ? CircularProgressIndicator(color: SgColors.onGold)
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  sgStringsNow().ltSaveContinue,
                                  style: TextStyle(
                                    fontSize: SgText.sizeTitle,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(Icons.arrow_forward),
                              ],
                            ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
