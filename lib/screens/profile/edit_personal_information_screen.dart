import '../home/home_screen.dart' show goHomeTab;
import '../../ui/appearance_settings.dart' show sgStrings;
import '../../core/market/market_config_store.dart';

import 'package:cached_network_image_ce/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../providers/auth_provider.dart';

import '../../ui/sg_tokens.dart';
import '../../ui/sg_text.dart';
import '../../l10n/current_strings.dart';

class EditPersonalInformationScreen extends StatefulWidget {
  const EditPersonalInformationScreen({super.key});

  @override
  State<EditPersonalInformationScreen> createState() =>
      _EditPersonalInformationScreenState();
}

class _EditPersonalInformationScreenState
    extends State<EditPersonalInformationScreen> {
  static Color get _screenBackground => SgColors.bg000;
  static Color get _fieldBackground => SgColors.bg300;
  static Color get _borderColor => SgColors.goldLine;
  static Color get _primaryColor => SgColors.goldText;
  static const String _fallbackFullName = 'John Doe';
  static const String _fallbackEmail = 'johndoe@example.com';
  String get _fallbackCountryCode =>
      MarketConfigStore.instance.current.dialPrefix;
  static const String _fallbackPhoneNumber = '9876543210';
  static const String _fallbackGender = 'Male';
  static const String _fallbackAvatarUrl = 'https://via.placeholder.com/150';
  static const List<String> _genderOptions = [
    'Male',
    'Female',
    'Other',
    'Prefer not to say',
  ];

  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _dobController = TextEditingController();
  final TextEditingController _emergencyContactController =
      TextEditingController();
  final TextEditingController _houseNoController = TextEditingController();
  final TextEditingController _streetController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _zipCodeController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();

  String _selectedGender = _fallbackGender;
  late String _countryCode = _fallbackCountryCode;
  String _phoneNumber = _fallbackPhoneNumber;
  String? _localAvatarPath;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>();
    _loadInitialData(auth);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await auth.fetchProfile();
      if (mounted) _loadInitialData(auth);
    });
  }

  /// The stored ISO date as this market's field shows it.
  static String _dobForField(String? iso) {
    if (iso == null) return '';
    final d = DateTime.tryParse(iso);
    return d == null
        ? iso
        : MarketConfigStore.instance.current.formatFieldDate(d);
  }

  void _loadInitialData(AuthProvider auth) {
    _fullNameController.text = _normalized(auth.fullName) ?? _fallbackFullName;
    _emailController.text = _normalized(auth.email) ?? _fallbackEmail;
    _selectedGender = _resolvedGender(auth.gender);
    _countryCode = _normalized(auth.countryCode) ?? _fallbackCountryCode;
    _phoneNumber = _normalized(auth.phoneNumber) ?? _fallbackPhoneNumber;
    _localAvatarPath = _normalized(auth.localAvatarPath);
    _dobController.text = _dobForField(_normalized(auth.dob));
    _emergencyContactController.text = _normalized(auth.emergencyContact) ?? '';
    _houseNoController.text = _normalized(auth.houseNo) ?? '';
    _streetController.text = _normalized(auth.street) ?? '';
    _cityController.text = _normalized(auth.city) ?? '';
    _zipCodeController.text = _normalized(auth.zipCode) ?? '';
    setState(() {});
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _dobController.dispose();
    _emergencyContactController.dispose();
    _houseNoController.dispose();
    _streetController.dispose();
    _cityController.dispose();
    _zipCodeController.dispose();
    super.dispose();
  }

  String? _normalized(String? value) {
    final text = value?.trim();
    return (text == null || text.isEmpty) ? null : text;
  }

  String _resolvedGender(String? value) {
    final normalized = _normalized(value)?.toLowerCase();
    if (normalized == null) return _fallbackGender;
    final matched = _genderOptions.firstWhere(
      (option) => option.toLowerCase() == normalized,
      orElse: () => _fallbackGender,
    );
    return matched;
  }

  ImageProvider _profileImage(String remoteAvatarUrl) {
    if (_localAvatarPath != null && _localAvatarPath!.isNotEmpty) {
      if (kIsWeb) {
        return NetworkImage(_localAvatarPath!);
      } else {
        return FileImage(File(_localAvatarPath!));
      }
    }
    return CachedNetworkImageProvider(remoteAvatarUrl);
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(text), backgroundColor: SgColors.bg300),
      );
  }

  Future<void> _showImageSourceModal() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: _screenBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: SgColors.bg200,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              sgStringsNow().pfSetPhoto.toUpperCase(),
              style: TextStyle(
                color: SgColors.inkMuted,
                fontSize: SgText.sizeSmall,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _modalOption(
                  icon: Icons.camera_alt_rounded,
                  label: sgStrings(context).camera,
                  onTap: () {
                    Navigator.pop(context);
                    _pickAvatar(ImageSource.camera);
                  },
                ),
                _modalOption(
                  icon: Icons.photo_library_rounded,
                  label: sgStrings(context).gallery,
                  onTap: () {
                    Navigator.pop(context);
                    _pickAvatar(ImageSource.gallery);
                  },
                ),
              ],
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _modalOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: SgColors.bg300,
              shape: BoxShape.circle,
              border: Border.all(color: _borderColor),
            ),
            child: Icon(icon, color: _primaryColor, size: 28),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: TextStyle(
              color: SgColors.ink,
              fontSize: SgText.sizeSmall,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickAvatar(ImageSource source) async {
    try {
      final pickedImage = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1024,
      );

      if (pickedImage == null || !mounted) return;

      setState(() {
        _localAvatarPath = pickedImage.path;
      });
      await context.read<AuthProvider>().setLocalAvatarPath(pickedImage.path);
    } catch (e) {
      debugPrint('Error picking avatar: $e');
      _showMessage(sgStringsNow().pickImageFailed);
    }
  }

  void _openHomeTab(int tabIndex) {
    FocusScope.of(context).unfocus();
    goHomeTab(context, tabIndex);
  }

  void _handleBack() {
    FocusScope.of(context).unfocus();
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      context.pop();
      return;
    }
    _openHomeTab(3);
  }

  Future<void> _saveChanges() async {
    final fullName = _fullNameController.text.trim();
    final email = _emailController.text.trim();
    final gender = _selectedGender.trim();
    final dobText = _dobController.text.trim();
    final dob =
        MarketConfigStore.instance.current.isoFromFieldDate(dobText) ?? dobText;
    final emergencyContact = _emergencyContactController.text.trim();
    final houseNo = _houseNoController.text.trim();
    final street = _streetController.text.trim();
    final city = _cityController.text.trim();
    final zipCode = _zipCodeController.text.trim();

    if (fullName.isEmpty || email.isEmpty || gender.isEmpty) {
      _showMessage(sgStringsNow().pfRequiredFields);
      return;
    }

    setState(() => _isSubmitting = true);
    final auth = context.read<AuthProvider>();
    final success = await auth.updateProfile({
      'full_name': fullName,
      'email': email,
      'gender': gender.toLowerCase(),
      'dob': dob,
      'emergency_contact': emergencyContact,
      'house_no': houseNo,
      'street': street,
      'city': city,
      'zip_code': zipCode,
    });

    if (success) {
      await auth.savePersonalInformation(
        fullName: fullName,
        email: email,
        gender: gender,
        dob: dob,
        emergencyContact: emergencyContact,
        houseNo: houseNo,
        street: street,
        city: city,
        zipCode: zipCode,
        localAvatarPath: _localAvatarPath,
      );
      if (mounted) {
        _showMessage(sgStringsNow().pfUpdated);
        _openHomeTab(3);
      }
    } else {
      _showMessage(auth.error ?? sgStringsNow().pfUpdateFailed);
    }

    if (mounted) {
      setState(() => _isSubmitting = false);
    }
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: SgText.eyebrow.copyWith(color: SgColors.inkMuted),
      ),
    );
  }

  Widget _fieldContainer({required Widget child, double height = 72}) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: _fieldBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderColor),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final remoteAvatarUrl = _normalized(auth.avatarUrl) ?? _fallbackAvatarUrl;
    final displayCountryCode = _normalized(auth.countryCode) ?? _countryCode;
    final displayPhoneNumber = _normalized(auth.phoneNumber) ?? _phoneNumber;

    return Scaffold(
      backgroundColor: _screenBackground,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
              child: Row(
                children: [
                  InkWell(
                    onTap: _handleBack,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: SgColors.bg300,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.arrow_back,
                        color: SgColors.ink,
                        size: 20,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      sgStringsNow().pfPersonalInfo,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: SgColors.ink,
                        fontSize: SgText.sizeHeading,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 10),
                    Center(
                      child: Stack(
                        children: [
                          Container(
                            width: 114,
                            height: 114,
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _primaryColor.withValues(alpha: 0.5),
                              ),
                            ),
                            child: ClipOval(
                              child: Image(
                                image: _profileImage(remoteAvatarUrl),
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) {
                                  return Container(
                                    color: _fieldBackground,
                                    alignment: Alignment.center,
                                    child: Icon(
                                      Icons.person,
                                      color: SgColors.inkMuted,
                                      size: 52,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: InkWell(
                              onTap: _showImageSourceModal,
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: _fieldBackground,
                                  borderRadius: BorderRadius.circular(17),
                                  border: Border.all(color: _borderColor),
                                ),
                                child: Icon(
                                  Icons.photo_camera_rounded,
                                  color: _primaryColor,
                                  size: 17,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 34),
                    _label(sgStringsNow().pfFullName),
                    _fieldContainer(
                      child: TextField(
                        controller: _fullNameController,
                        style: TextStyle(
                          color: SgColors.ink,
                          fontSize: SgText.sizeTitle,
                          fontWeight: FontWeight.w600,
                        ),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                          hintText: _fallbackFullName,
                          hintStyle: TextStyle(
                            color: SgColors.inkSubtle,
                            fontSize: SgText.sizeTitle,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _label(sgStringsNow().pfEmail),
                    _fieldContainer(
                      child: TextField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        style: TextStyle(
                          color: SgColors.ink,
                          fontSize: SgText.sizeTitle,
                          fontWeight: FontWeight.w600,
                        ),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                          hintText: _fallbackEmail,
                          hintStyle: TextStyle(
                            color: SgColors.inkSubtle,
                            fontSize: SgText.sizeTitle,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _label(sgStringsNow().pfPhone),
                    _fieldContainer(
                      child: Row(
                        children: [
                          Container(
                            width: 74,
                            height: double.infinity,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: SgColors.bg300,
                              border: Border(
                                right: BorderSide(color: _borderColor),
                              ),
                              borderRadius: BorderRadius.horizontal(
                                left: Radius.circular(20),
                              ),
                            ),
                            child: Text(
                              displayCountryCode,
                              style: TextStyle(
                                color: SgColors.ink,
                                fontSize: SgText.sizeTitle,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              child: Text(
                                displayPhoneNumber,
                                key: const Key('personal-phone-display'),
                                style: TextStyle(
                                  color: const Color(
                                    0xFFF8FAFC,
                                  ).withValues(alpha: 0.5),
                                  fontSize: SgText.sizeTitle,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _label(sgStringsNow().pfGender),
                    _fieldContainer(
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedGender,
                          dropdownColor: _fieldBackground,
                          borderRadius: BorderRadius.circular(16),
                          icon: Padding(
                            padding: EdgeInsets.only(right: 12),
                            child: Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: SgColors.inkSubtle,
                              size: 30,
                            ),
                          ),
                          isExpanded: true,
                          style: TextStyle(
                            color: SgColors.ink,
                            fontSize: SgText.sizeTitle,
                            fontWeight: FontWeight.w600,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          items: _genderOptions.map((option) {
                            return DropdownMenuItem<String>(
                              value: option,
                              child: Text(genderLabel(option)),
                            );
                          }).toList(),
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _selectedGender = value);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _label(sgStringsNow().pfDob),
                    _fieldContainer(
                      child: TextField(
                        controller: _dobController,
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: DateTime.now().subtract(
                              const Duration(days: 365 * 18),
                            ),
                            firstDate: DateTime(1900),
                            lastDate: DateTime.now(),
                          );
                          if (date != null) {
                            _dobController.text = MarketConfigStore
                                .instance
                                .current
                                .formatFieldDate(date);
                          }
                        },
                        readOnly: true,
                        style: TextStyle(
                          color: SgColors.ink,
                          fontSize: SgText.sizeTitle,
                          fontWeight: FontWeight.w600,
                        ),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                          hintText:
                              MarketConfigStore.instance.current.dateFieldHint,
                          hintStyle: TextStyle(
                            color: SgColors.inkSubtle,
                            fontSize: SgText.sizeTitle,
                          ),
                          suffixIcon: Icon(
                            Icons.calendar_today,
                            color: _primaryColor,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _label(sgStringsNow().pfEmergencyContact),
                    _fieldContainer(
                      child: TextField(
                        controller: _emergencyContactController,
                        keyboardType: TextInputType.phone,
                        style: TextStyle(
                          color: SgColors.ink,
                          fontSize: SgText.sizeTitle,
                          fontWeight: FontWeight.w600,
                        ),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                          hintText: sgStrings(context).emergencyPhoneHint,
                          hintStyle: TextStyle(
                            color: SgColors.inkSubtle,
                            fontSize: SgText.sizeTitle,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    Row(
                      children: [
                        Icon(Icons.home, color: _primaryColor, size: 24),
                        const SizedBox(width: 8),
                        Text(
                          sgStringsNow().pfResidential.toUpperCase(),
                          style: TextStyle(
                            color: SgColors.ink,
                            fontSize: SgText.sizeTitle,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _label(sgStringsNow().pfHouseApt),
                              _fieldContainer(
                                child: TextField(
                                  controller: _houseNoController,
                                  style: TextStyle(
                                    color: SgColors.ink,
                                    fontSize: SgText.sizeBody,
                                  ),
                                  decoration: const InputDecoration(
                                    border: InputBorder.none,
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    hintText: '12A',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _label(sgStringsNow().pfStreet),
                              _fieldContainer(
                                child: TextField(
                                  controller: _streetController,
                                  style: TextStyle(
                                    color: SgColors.ink,
                                    fontSize: SgText.sizeBody,
                                  ),
                                  decoration: InputDecoration(
                                    border: InputBorder.none,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    hintText: MarketConfigStore
                                        .instance
                                        .current
                                        .streetAddressHint,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _label(sgStringsNow().pfCity),
                              _fieldContainer(
                                child: TextField(
                                  controller: _cityController,
                                  style: TextStyle(
                                    color: SgColors.ink,
                                    fontSize: SgText.sizeBody,
                                  ),
                                  decoration: InputDecoration(
                                    border: InputBorder.none,
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    hintText: sgStringsNow().pfCityHint,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _label(
                                MarketConfigStore
                                    .instance
                                    .current
                                    .postalCodeLabel,
                              ),
                              _fieldContainer(
                                child: TextField(
                                  controller: _zipCodeController,
                                  keyboardType: TextInputType.number,
                                  style: TextStyle(
                                    color: SgColors.ink,
                                    fontSize: SgText.sizeBody,
                                  ),
                                  decoration: InputDecoration(
                                    border: InputBorder.none,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    hintText: MarketConfigStore
                                        .instance
                                        .current
                                        .postalCodeHint,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _screenBackground,
          border: Border(top: BorderSide(color: SgColors.line)),
        ),
        child: SafeArea(
          child: SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              key: const Key('personal-save'),
              onPressed: _isSubmitting ? null : _saveChanges,
              style: ElevatedButton.styleFrom(
                backgroundColor: SgColors.gold500,
                foregroundColor: SgColors.onGold,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              child: _isSubmitting
                  ? SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: SgColors.bg000,
                      ),
                    )
                  : Text(
                      sgStringsNow().pfSaveChanges,
                      style: TextStyle(
                        fontSize: SgText.sizeTitle,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
