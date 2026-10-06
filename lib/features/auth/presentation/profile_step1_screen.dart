import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../../core/location/device_location.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amoraliv_widgets.dart';
import '../../../core/utils/auth_errors.dart';
import '../../../core/utils/validators.dart';
import '../../profile/data/profile_repository.dart';
import '../../social/data/image_pick_flow.dart';
import 'auth_page_shell.dart';
import 'auth_providers.dart';

class ProfileStep1Screen extends ConsumerStatefulWidget {
  final VoidCallback onBack;
  final VoidCallback onNext;

  const ProfileStep1Screen({
    super.key,
    required this.onBack,
    required this.onNext,
  });

  @override
  ConsumerState<ProfileStep1Screen> createState() => _ProfileStep1ScreenState();
}

class _ProfileStep1ScreenState extends ConsumerState<ProfileStep1Screen> {
  final _formKey = GlobalKey<FormState>();
  final _bioController = TextEditingController();

  DateTime? _dob;
  String? _selectedGender;
  String? _selectedOccupation;
  String? _selectedEducation;
  bool _notReadyForPhoto = false;
  int _bioLength = 0;
  bool _showGenderValidationError = false;
  String? _avatarLocalPath;
  String? _dobError;
  String? _submitError;
  bool _saving = false;
  final List<String> _occupations = ['Software Engineer', 'Designer', 'Student', 'Doctor', 'Teacher', 'Business Owner', 'Other'];
  final List<String> _educations = ['High School', 'Bachelor\'s Degree', 'Master\'s Degree', 'Ph.D.', 'Other'];

  static final _dobFormat = DateFormat('dd MMM yyyy');

  @override
  void initState() {
    super.initState();
    _bioController.addListener(() {
      setState(() {
        _bioLength = _bioController.text.length;
      });
    });
  }

  @override
  void dispose() {
    _bioController.dispose();
    super.dispose();
  }

  DateTime get _maxDob {
    final now = DateTime.now();
    return DateTime(now.year - 18, now.month, now.day);
  }

  DateTime get _minDob => DateTime(DateTime.now().year - 100);

  Future<void> _pickDob() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob ?? _maxDob,
      firstDate: _minDob,
      lastDate: _maxDob,
      helpText: 'Select date of birth',
      fieldLabelText: 'Date of birth',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: Color(0xFFFA22CC),
                  onPrimary: Colors.white,
                ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dob = picked;
      _dobError = validateDobDate(picked);
    });
  }

  Future<void> _submit() async {
    if (_saving) return;
    setState(() {
      _dobError = null;
      _submitError = null;
    });

    if (_selectedGender == null) {
      setState(() => _showGenderValidationError = true);
    }
    if (_dob == null) {
      setState(() => _dobError = 'Please select your date of birth');
      return;
    }
    final dobErr = validateDobDate(_dob!);
    if (dobErr != null) {
      setState(() => _dobError = dobErr);
      return;
    }
    if (!_formKey.currentState!.validate() || _selectedGender == null) return;

    final draft = ref.read(profileDraftProvider);
    draft.dob = _dob;
    draft.gender = _selectedGender;
    draft.role = _selectedGender == 'Female' ? 'girl' : 'boy';
    draft.bio = _bioController.text.trim();
    draft.occupation = _selectedOccupation;
    draft.education = _selectedEducation;
    draft.notReadyForPhoto = _notReadyForPhoto;
    draft.avatarLocalPath = _avatarLocalPath;

    setState(() => _saving = true);
    try {
      // Optional when-in-use GPS so Nearby works immediately after signup.
      // Denied / unavailable must not block profile completion (store-safe).
      final pos = await DeviceLocation.tryReadForeground();
      if (pos != null) {
        draft.lat = pos.latitude;
        draft.lng = pos.longitude;
      }

      final reg = ref.read(registrationDraftProvider);
      final auth = ref.read(authRepositoryProvider);
      // Re-establish login with the password from signup if needed.
      await auth.ensureSignedIn(
        email: reg.email,
        password: reg.password,
      );
      try {
        await ref.read(profileRepositoryProvider).upsertProfileAndWallet(
              draft: draft,
              displayName:
                  reg.displayName.isEmpty ? 'AmoraLiv User' : reg.displayName,
              phone: reg.phone,
              whatsapp: reg.whatsapp,
              phoneVerified: reg.phoneVerified,
              referredByCode: reg.referralCode,
            );
      } catch (e) {
        // One retry after forced re-login (covers dropped mobile sessions).
        await auth.ensureSignedIn(
          email: reg.email,
          password: reg.password,
        );
        await ref.read(profileRepositoryProvider).upsertProfileAndWallet(
              draft: draft,
              displayName:
                  reg.displayName.isEmpty ? 'AmoraLiv User' : reg.displayName,
              phone: reg.phone,
              whatsapp: reg.whatsapp,
              phoneVerified: reg.phoneVerified,
              referredByCode: reg.referralCode,
            );
      }
      if (!mounted) return;
      widget.onNext();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        // Prefer profile/DB error text; fall back to auth-friendly mapping.
        final detail = ProfileRepository.describeError(e);
        _submitError = detail.contains('AppwriteException') || detail.length > 140
            ? friendlyAuthError(
                e,
                fallback: 'Could not save your profile. Please try again.',
              )
            : detail;
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _buildStepHeader() {
    return Row(
      children: [
        AmoraLivBackButton(
          onPressed: widget.onBack,
          enabled: !_saving,
          color: context.amoraliv.ink,
        ),
        Expanded(
          child: Text(
            'Complete Your Profile',
            style: TextStyle(
              color: context.amoraliv.ink,
              fontSize: 19,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        SizedBox(width: amoraBackSlotWidth(context)),
      ],
    );
  }

  Future<void> _pickAvatar() async {
    try {
      final path = await ImagePickFlow.pickCropAndCompress(
        source: ImageSource.gallery,
        isDark: context.isDark,
        cropStyle: CropStyle.circle,
        lockSquare: true,
        cropTitle: 'Crop photo',
      );
      if (path == null) return;
      if (!mounted) return;
      setState(() {
        _avatarLocalPath = path;
        _notReadyForPhoto = false;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open that photo. Try another.')),
      );
    }
  }

  Widget _buildPhotoUploader() {
    return Column(
      children: [
        Center(
          child: GestureDetector(
            onTap: _pickAvatar,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFFE0F7FF),
                    border: Border.all(color: Color(0xFFFA22CC), width: 2.0),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _avatarLocalPath == null
                      ? Icon(Icons.person, size: 56, color: Color(0xFFFA22CC))
                      : Image.file(File(_avatarLocalPath!), fit: BoxFit.cover, width: 110, height: 110),
                ),
                Positioned(
                  bottom: 2,
                  right: 2,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: Color(0xFFFA22CC)),
                    child: Icon(Icons.camera_alt_outlined, color: Colors.white, size: 18),
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: 12),
        Text(
          'Add Profile Photo',
          style: TextStyle(
            color: context.amoraliv.ink,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(height: 12),
        
        // Toggle Switch
        Container(
          padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
          decoration: BoxDecoration(
            color: context.amoraliv.inputFill,
            borderRadius: BorderRadius.circular(28.0),
            border: Border.all(color: context.amoraliv.border, width: 1.5),
          ),
          child: Row(
            children: [
              Icon(
                Icons.visibility_outlined,
                color: context.amoraliv.subtle,
                size: 20,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  "I'm not ready to show my photo",
                  style: TextStyle(
                    color: context.amoraliv.subtle,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Switch(
                value: _notReadyForPhoto,
                activeThumbColor: Color(0xFFFA22CC),
                activeTrackColor: Color(0xFF80D8FF),
                onChanged: (val) {
                  setState(() {
                    _notReadyForPhoto = val;
                  });
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDobPicker() {
    final hasDob = _dob != null;
    final hasError = _dobError != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(left: 12.0, bottom: 8.0),
          child: Text(
            'Date Of Birth',
            style: TextStyle(
              color: context.amoraliv.ink,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _saving ? null : _pickDob,
            borderRadius: BorderRadius.circular(28),
            child: InputDecorator(
              decoration: InputDecoration(
                filled: true,
                fillColor: context.amoraliv.inputFill,
                contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: BorderSide(
                    color: hasError ? Colors.redAccent : context.amoraliv.border,
                    width: 1.5,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: BorderSide(
                    color: hasError ? Colors.redAccent : Color(0xFFFA22CC),
                    width: 1.5,
                  ),
                ),
                suffixIcon: Icon(
                  Icons.calendar_month_rounded,
                  color: Color(0xFFFA22CC),
                ),
              ),
              child: Text(
                hasDob ? _dobFormat.format(_dob!) : 'Select date of birth',
                style: TextStyle(
                  color: hasDob ? context.amoraliv.ink : context.amoraliv.muted,
                  fontSize: 16,
                  fontWeight: hasDob ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
        if (_dobError != null)
          Padding(
            padding: EdgeInsets.only(top: 8, left: 12),
            child: Text(
              _dobError!,
              style: TextStyle(
                color: Colors.redAccent,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildGenderCard(String gender, IconData icon, Color activeColor) {
    final isSelected = _selectedGender == gender;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedGender = gender;
          _showGenderValidationError = false;
        });
      },
      child: AnimatedContainer(
        duration: Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(vertical: 16.0),
        decoration: BoxDecoration(
          color: isSelected ? activeColor.withValues(alpha: 0.08) : context.amoraliv.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? activeColor : context.amoraliv.border,
            width: isSelected ? 2.5 : 1.5,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: activeColor.withValues(alpha: 0.15),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ]
              : [],
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 28,
              color: isSelected ? activeColor : context.amoraliv.muted,
            ),
            SizedBox(height: 8),
            Text(
              gender,
              style: TextStyle(
                color: isSelected ? activeColor : context.amoraliv.subtle,
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGenderSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(left: 12.0, bottom: 8.0),
          child: Text(
            'Gender',
            style: TextStyle(
              color: context.amoraliv.ink,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Row(
          children: [
            Expanded(child: _buildGenderCard('Male', Icons.male, AppColors.brandAccent)),
            SizedBox(width: 12),
            Expanded(child: _buildGenderCard('Female', Icons.female, AppColors.brandPrimary)),
            SizedBox(width: 12),
            Expanded(child: _buildGenderCard('Other', Icons.transgender, AppColors.brandSecondary)),
          ],
        ),
        if (_showGenderValidationError)
          Padding(
            padding: EdgeInsets.only(left: 12.0, top: 8.0),
            child: Text(
              'Please select your gender',
              style: TextStyle(
                color: Colors.redAccent,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String hint,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    FormFieldValidator<String>? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(left: 12.0, bottom: 8.0),
          child: Text(
            label,
            style: TextStyle(
              color: context.amoraliv.ink,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        DropdownButtonFormField<String>(
          isExpanded: true,
          dropdownColor: context.amoraliv.card, // Ensure dropdown popup is white in all themes (fixes Dark Mode)
          initialValue: value,
          icon: Icon(
            Icons.keyboard_arrow_down,
            color: context.amoraliv.muted,
          ),
          style: TextStyle(
            color: context.amoraliv.ink,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: context.amoraliv.muted,
              fontSize: 15,
            ),
            fillColor: context.amoraliv.inputFill,
            filled: true,
            contentPadding: EdgeInsets.symmetric(horizontal: 24.0, vertical: 18.0),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(28.0),
              borderSide: BorderSide(color: context.amoraliv.border, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(28.0),
              borderSide: BorderSide(color: Color(0xFFFA22CC), width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(28.0),
              borderSide: BorderSide(color: Colors.redAccent, width: 1.5),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(28.0),
              borderSide: BorderSide(color: Colors.redAccent, width: 1.5),
            ),
          ),
          items: items.map((item) {
            return DropdownMenuItem<String>(
              value: item,
              child: Text(
                item,
                style: TextStyle(
                  color: context.amoraliv.ink, // Force dark text color inside popup (fixes Dark Mode visibility)
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            );
          }).toList(),
          onChanged: onChanged,
          validator: validator,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
return AuthPageShell(
      child: Stack(
        children: [
          
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: _buildStepHeader(),
                ),
                
                Expanded(
                  child: SingleChildScrollView(
                    physics: BouncingScrollPhysics(),
                    padding: EdgeInsets.symmetric(horizontal: 24.0),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(height: 12),
                          _buildPhotoUploader(),
                          SizedBox(height: 24),
                          
                          _buildDobPicker(),
                          SizedBox(height: 20),
                          
                          _buildGenderSelector(),
                          SizedBox(height: 20),

                          // Bio
                          Padding(
                            padding: EdgeInsets.only(left: 12.0, bottom: 8.0),
                            child: Text(
                              'Bio',
                              style: TextStyle(
                                color: context.amoraliv.ink,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          TextFormField(
                            controller: _bioController,
                            maxLines: 4,
                            maxLength: 150,
                            style: TextStyle(
                              color: context.amoraliv.ink,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Tell us about yourself...',
                              counterText: '$_bioLength/150',
                              counterStyle: TextStyle(
                                color: context.amoraliv.muted,
                                fontWeight: FontWeight.bold,
                              ),
                              hintStyle: TextStyle(
                                color: context.amoraliv.muted,
                                fontSize: 15,
                              ),
                              fillColor: context.amoraliv.inputFill,
                              filled: true,
                              contentPadding: EdgeInsets.symmetric(horizontal: 24.0, vertical: 18.0),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(20.0),
                                borderSide: BorderSide(color: context.amoraliv.border, width: 1.5),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(20.0),
                                borderSide: BorderSide(color: Color(0xFFFA22CC), width: 1.5),
                              ),
                              errorBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(20.0),
                                borderSide: BorderSide(color: Colors.redAccent, width: 1.5),
                              ),
                              focusedErrorBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(20.0),
                                borderSide: BorderSide(color: Colors.redAccent, width: 1.5),
                              ),
                            ),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return 'Please write a short bio';
                              }
                              return null;
                            },
                          ),
                          SizedBox(height: 20),

                          // Occupation / education — optional, can skip.
                          _buildDropdownField(
                            label: 'Occupation (optional)',
                            hint: 'Select Your Occupation',
                            value: _selectedOccupation,
                            items: _occupations,
                            onChanged: (val) {
                              setState(() {
                                _selectedOccupation = val;
                              });
                            },
                            validator: (_) => null,
                          ),
                          SizedBox(height: 20),

                          _buildDropdownField(
                            label: 'Education (optional)',
                            hint: 'Select Your Education',
                            value: _selectedEducation,
                            items: _educations,
                            onChanged: (val) {
                              setState(() {
                                _selectedEducation = val;
                              });
                            },
                            validator: (_) => null,
                          ),
                          SizedBox(height: 32),
                          
                          // Complete & Continue Button
                          Container(
                            width: double.infinity,
                            height: 56,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(28),
                              gradient: const LinearGradient(
                                colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFFA22CC).withValues(alpha: 0.35),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: ElevatedButton(
                              onPressed: _saving ? null : _submit,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(28),
                                ),
                              ),
                              child: _saving
                                  ? SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      'Complete & Continue',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                            ),
                          ),
                          if (_submitError != null) ...[
                            SizedBox(height: 12),
                            Text(
                              _submitError!,
                              style: TextStyle(
                                color: Colors.redAccent,
                                fontWeight: FontWeight.w600,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                          SizedBox(height: 32),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
