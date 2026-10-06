import 'dart:io';

import 'package:appwrite/models.dart' as models;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/di/injector.dart';
import '../../../core/theme/app_theme.dart';
import '../../social/data/image_pick_flow.dart';
import '../../social/data/social_repository.dart';
import '../data/profile_repository.dart';

/// Available languages for selection in My Languages popup
const _kLanguageOptions = [
  (native: 'English', english: 'English'),
  (native: 'العربية', english: 'Arabic'),
  (native: '中文', english: 'Chinese'),
  (native: 'Nederlands', english: 'Dutch'),
  (native: 'Filipino', english: 'Filipino'),
  (native: 'Français', english: 'French'),
  (native: 'Deutsch', english: 'German'),
  (native: 'Hausa', english: 'Hausa'),
  (native: 'עברית', english: 'Hebrew'),
  (native: 'हिन्दी', english: 'Hindi'),
  (native: 'Español', english: 'Spanish'),
  (native: 'Português', english: 'Portuguese'),
  (native: 'Italiano', english: 'Italian'),
  (native: 'Русский', english: 'Russian'),
  (native: '日本語', english: 'Japanese'),
  (native: '한국어', english: 'Korean'),
  (native: 'Türkçe', english: 'Turkish'),
  (native: 'Bahasa Indonesia', english: 'Indonesian'),
  (native: 'Tiếng Việt', english: 'Vietnamese'),
];

class EditProfileScreen extends StatefulWidget {
  final models.Document? profile;

  const EditProfileScreen({super.key, this.profile});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _bioCtrl;
  late String _nickname;
  String? _gender;
  String _dob = '23 Sept 1991';
  String _matchPreference = 'Match On';
  String _matchRate = '3,000/min';
  final Set<String> _selectedLanguages = {'English'};
  final Set<String> _selectedTags = {'Single'};

  String? _avatarLocalPath;
  bool _saving = false;
  bool _processingPhoto = false;
  bool _uploadingPhoto = false;

  bool get _photoBusy => _processingPhoto || _uploadingPhoto;

  @override
  void initState() {
    super.initState();
    final doc = widget.profile ??
        (sl.isRegistered<ProfileRepository>()
            ? sl<ProfileRepository>().peekMine()
            : null);
    final d = doc?.data ?? <String, dynamic>{};
    final initialName = d['displayName']?.toString().trim();
    _nameCtrl = TextEditingController(
      text: (initialName != null && initialName.isNotEmpty)
          ? initialName
          : 'AmoraLiv User',
    );
    _nameCtrl.addListener(() => setState(() {}));

    _bioCtrl = TextEditingController(text: d['bio']?.toString() ?? '');
    _bioCtrl.addListener(() => setState(() {}));

    final rawUsername =
        d['username']?.toString().trim().replaceAll('@', '') ?? '';
    _nickname = rawUsername.isNotEmpty ? rawUsername : 'amoraliv_user';

    final initialGender = d['gender']?.toString().trim();
    _gender = (initialGender != null && initialGender.isNotEmpty)
        ? initialGender
        : null;

    final initialDob = d['dob']?.toString().trim();
    if (initialDob != null && initialDob.isNotEmpty) {
      _dob = initialDob;
    }

    final initialMatchPref = d['matchPreference']?.toString().trim();
    if (initialMatchPref != null && initialMatchPref.isNotEmpty) {
      _matchPreference = initialMatchPref;
    }

    final initialMatchRate = d['matchRate']?.toString().trim();
    if (initialMatchRate != null && initialMatchRate.isNotEmpty) {
      _matchRate = initialMatchRate;
    }

    final savedLanguages = (d['languages'] as List?)
        ?.map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (savedLanguages != null && savedLanguages.isNotEmpty) {
      _selectedLanguages
        ..clear()
        ..addAll(savedLanguages);
    }

    final savedInterests = (d['interests'] as List?)
        ?.map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (savedInterests != null && savedInterests.isNotEmpty) {
      _selectedTags
        ..clear()
        ..addAll(savedInterests);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  String get _languagesDisplayText {
    if (_selectedLanguages.isEmpty) return 'Add Your Languages';
    return _selectedLanguages.join(', ');
  }

  Future<void> _cancel() async {
    if (_saving || _photoBusy) return;
    final d = widget.profile?.data ??
        (sl.isRegistered<ProfileRepository>()
            ? sl<ProfileRepository>().peekMine()?.data
            : null) ??
        {};
    final origName = d['displayName']?.toString().trim() ?? '';
    final origBio = d['bio']?.toString().trim() ?? '';
    final origNickname =
        d['username']?.toString().trim().replaceAll('@', '') ?? '';
    final origGender = d['gender']?.toString().trim() ?? '';
    final origDob = d['dob']?.toString().trim() ?? '';
    final origMatchPref = d['matchPreference']?.toString().trim() ?? '';
    final origMatchRate = d['matchRate']?.toString().trim() ?? '';

    final hasChanges =
        (_nameCtrl.text.trim().isNotEmpty && _nameCtrl.text.trim() != origName) ||
            _bioCtrl.text.trim() != origBio ||
            (_nickname.isNotEmpty && _nickname != origNickname) ||
            (_gender != null && _gender!.isNotEmpty && _gender != origGender) ||
            (_dob.isNotEmpty && _dob != origDob) ||
            _avatarLocalPath != null ||
            _matchPreference != origMatchPref ||
            _matchRate != origMatchRate;

    if (hasChanges) {
      await _save();
      return;
    }
    Navigator.of(context).pop(false);
  }


  Future<void> _pickAvatar() async {
    if (_photoBusy || _saving) return;
    setState(() => _processingPhoto = true);
    try {
      final path = await ImagePickFlow.pickCropAndCompress(
        source: ImageSource.gallery,
        isDark: context.isDark,
        cropStyle: CropStyle.circle,
        lockSquare: true,
        cropTitle: 'Crop profile photo',
      );
      if (!mounted) return;
      if (path == null) {
        setState(() => _processingPhoto = false);
        return;
      }
      setState(() {
        _avatarLocalPath = path;
        _processingPhoto = false;
        _uploadingPhoto = true;
      });

      if (sl.isRegistered<ProfileRepository>()) {
        await sl<ProfileRepository>().updateMyProfile(avatarLocalPath: path);
      }
      if (!mounted) return;
      setState(() => _uploadingPhoto = false);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _processingPhoto = false;
        _uploadingPhoto = false;
      });
    }
  }

  void _onGenerateTapped() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            MediaQuery.paddingOf(ctx).bottom + 20,
          ),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E28) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF484852)
                      : const Color(0xFFD1D1D6),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.auto_awesome, color: Color(0xFFFA22CC), size: 20),
                  SizedBox(width: 8),
                  Text(
                    'AI Avatar Generator',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Outfit',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Generate a personalized artistic avatar for your AmoraLiv profile with one tap.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isDark
                      ? const Color(0xFF9E9EA8)
                      : const Color(0xFF6B6B78),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 24),
              _buildGradientPillButton(
                title: 'Generate Now',
                onTap: () {
                  Navigator.of(ctx).pop();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _save() async {
    if (_photoBusy || _saving) return;
    setState(() => _saving = true);
    models.Document? updated;
    try {
      if (sl.isRegistered<ProfileRepository>()) {
        updated = await sl<ProfileRepository>().updateMyProfile(
          displayName: _nameCtrl.text.trim(),
          username: _nickname,
          gender: _gender,
          bio: _bioCtrl.text.trim(),
          dob: _dob,
          languages: _selectedLanguages.toList(),
          matchPreference: _matchPreference,
          matchRate: _matchRate,
          interests: _selectedTags.toList(),
          avatarLocalPath: _avatarLocalPath,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(updated ?? true);
    } catch (_) {
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ─── Bottom Sheets ──────────────────────────────────────────────────────────

  void _openGenderSheet() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    String? tempGender = _gender;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                MediaQuery.paddingOf(context).bottom + 20,
              ),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E28) : Colors.white,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Center drag handle
                  Container(
                    width: 38,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 18),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF484852)
                          : const Color(0xFFD1D1D6),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),

                  // Title: GENDER
                  Text(
                    'GENDER',
                    style: TextStyle(
                      color: isDark ? Colors.white : Colors.black,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      fontFamily: 'Outfit',
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Female Row
                  _buildGenderOptionRow(
                    title: 'Female',
                    isSelected: tempGender == 'Female',
                    isDark: isDark,
                    onTap: () {
                      setSheetState(() => tempGender = 'Female');
                    },
                  ),
                  const SizedBox(height: 12),

                  // Male Row
                  _buildGenderOptionRow(
                    title: 'Male',
                    isSelected: tempGender == 'Male',
                    isDark: isDark,
                    onTap: () {
                      setSheetState(() => tempGender = 'Male');
                    },
                  ),
                  const SizedBox(height: 28),

                  // Pill Button: Set (using coins page Pay button style)
                  _buildGradientPillButton(
                    title: 'Set',
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      setState(() => _gender = tempGender);
                      if (sl.isRegistered<ProfileRepository>() &&
                          tempGender != null) {
                        try {
                          sl<ProfileRepository>()
                              .updateMyProfile(gender: tempGender);
                        } catch (_) {}
                      }
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildGenderOptionRow({
    required String title,
    required bool isSelected,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 16.5,
                  color: isDark ? Colors.white : Colors.black,
                  fontWeight: FontWeight.w500,
                  fontFamily: 'Outfit',
                ),
              ),
            ),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected
                    ? const Color(0xFFFA22CC)
                    : Colors.transparent,
                border: Border.all(
                  color: isSelected
                      ? const Color(0xFFFA22CC)
                      : (isDark
                          ? const Color(0xFF6B6B78)
                          : const Color(0xFFBDBDBD)),
                  width: 2,
                ),
              ),
              child: isSelected
                  ? const Center(
                      child: Icon(Icons.check, size: 14, color: Colors.white),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  void _openLanguagesSheet() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tempSelected = Set<String>.from(_selectedLanguages);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              height: MediaQuery.sizeOf(context).height * 0.75,
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                MediaQuery.paddingOf(context).bottom + 20,
              ),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E28) : Colors.white,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  // Center drag handle
                  Container(
                    width: 38,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF484852)
                          : const Color(0xFFD1D1D6),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),

                  // Title: My Languages
                  Text(
                    'My Languages',
                    style: TextStyle(
                      color: isDark ? Colors.white : Colors.black,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Outfit',
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Scrollable Languages List
                  Expanded(
                    child: ListView.separated(
                      itemCount: _kLanguageOptions.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (context, index) {
                        final item = _kLanguageOptions[index];
                        final isSelected = tempSelected.contains(item.english);
                        return InkWell(
                          onTap: () {
                            setSheetState(() {
                              if (isSelected) {
                                tempSelected.remove(item.english);
                              } else {
                                tempSelected.add(item.english);
                              }
                            });
                          },
                          borderRadius: BorderRadius.circular(10),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                // Selection circle on the LEFT
                                Container(
                                  width: 22,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isSelected
                                        ? const Color(0xFFFA22CC)
                                        : Colors.transparent,
                                    border: Border.all(
                                      color: isSelected
                                          ? const Color(0xFFFA22CC)
                                          : (isDark
                                              ? const Color(0xFF6B6B78)
                                              : const Color(0xFFBDBDBD)),
                                      width: 2,
                                    ),
                                  ),
                                  child: isSelected
                                      ? const Center(
                                          child: Icon(
                                            Icons.check,
                                            size: 14,
                                            color: Colors.white,
                                          ),
                                        )
                                      : null,
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.native,
                                        style: TextStyle(
                                          fontSize: 16,
                                          color: isDark
                                              ? Colors.white
                                              : Colors.black,
                                          fontWeight: FontWeight.w500,
                                          fontFamily: 'Outfit',
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        item.english,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: isDark
                                              ? const Color(0xFF9E9EA8)
                                              : const Color(0xFF757580),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Pill Button: Save (using coins page Pay button style)
                  _buildGradientPillButton(
                    title: 'Save',
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      setState(() {
                        _selectedLanguages
                          ..clear()
                          ..addAll(tempSelected);
                      });
                      if (sl.isRegistered<ProfileRepository>()) {
                        try {
                          sl<ProfileRepository>().updateMyProfile(
                            languages: tempSelected.toList(),
                          );
                        } catch (_) {}
                      }
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openEditNicknameSheet() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ctrl = TextEditingController(text: _nickname);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Container(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 12,
            bottom: MediaQuery.viewInsetsOf(sheetContext).bottom +
                MediaQuery.paddingOf(sheetContext).bottom +
                20,
          ),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E28) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Center drag handle
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 18),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF484852)
                        : const Color(0xFFD1D1D6),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Title: EDIT NICKNAME
              Center(
                child: Text(
                  'EDIT NICKNAME',
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    fontFamily: 'Outfit',
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Underline text field with amoraliv.me/ prefix
              TextFormField(
                controller: ctrl,
                autofocus: true,
                style: TextStyle(
                  fontSize: 16.5,
                  color: isDark ? Colors.white : Colors.black,
                  fontWeight: FontWeight.w500,
                  fontFamily: 'Outfit',
                ),
                decoration: InputDecoration(
                  prefixText: 'amoraliv.me/',
                  prefixStyle: TextStyle(
                    fontSize: 16.5,
                    color: isDark
                        ? const Color(0xFF8A8A96)
                        : const Color(0xFF757580),
                    fontWeight: FontWeight.w500,
                    fontFamily: 'Outfit',
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(
                      color: isDark
                          ? const Color(0xFF484852)
                          : const Color(0xFFBDBDBD),
                      width: 1.2,
                    ),
                  ),
                  focusedBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(
                      color: Color(0xFFFA22CC),
                      width: 2,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Subtext
              Text(
                'You can change your nickname again in 90 days',
                style: TextStyle(
                  color: isDark
                      ? const Color(0xFF8A8A96)
                      : const Color(0xFF757580),
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 28),

              // Pill Button: Save (using coins page Pay button style)
              _buildGradientPillButton(
                title: 'Save',
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  final text = ctrl.text.trim().replaceAll('@', '');
                  if (text.isNotEmpty) {
                    setState(() => _nickname = text);
                    if (sl.isRegistered<ProfileRepository>()) {
                      try {
                        sl<ProfileRepository>()
                            .updateMyProfile(username: text);
                      } catch (_) {}
                    }
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickDateOfBirth() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(1991, 9, 23),
      firstDate: DateTime(1940),
      lastDate: DateTime(now.year - 13),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: const Color(0xFFFA22CC),
              onPrimary: Colors.white,
              onSurface: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white
                  : Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sept', 'Oct', 'Nov', 'Dec'
      ];
      setState(() {
        _dob = '${picked.day} ${months[picked.month - 1]} ${picked.year}';
      });
      if (sl.isRegistered<ProfileRepository>()) {
        try {
          await sl<ProfileRepository>().updateMyProfile(dob: _dob);
        } catch (_) {}
      }
    }
  }

  Future<void> _openMatchPreferencesSheet() async {
    int currentPrice = 3000;
    final digits = _matchRate.replaceAll(RegExp(r'[^\d]'), '');
    if (digits.isNotEmpty) {
      currentPrice = int.tryParse(digits) ?? 3000;
    }
    final bool isMatchOn = _matchPreference.contains('On');

    final result = await showModalBottomSheet<
        ({int coinPrice, bool matchProfileEnabled, Set<String> selectedTags})>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return _WhiteMatchPreferencesModal(
          initialCoinPrice: currentPrice,
          initialMatchProfileEnabled: isMatchOn,
          initialTags: _selectedTags,
        );
      },
    );

    if (result != null) {
      final pref = result.matchProfileEnabled ? 'Match On' : 'Match Off';
      final formattedRate = result.coinPrice >= 1000
          ? '${(result.coinPrice / 1000).toStringAsFixed(result.coinPrice % 1000 == 0 ? 0 : 1)},000/min'
          : '${result.coinPrice}/min';
      setState(() {
        _matchPreference = pref;
        _matchRate = formattedRate;
        _selectedTags
          ..clear()
          ..addAll(result.selectedTags);
      });
      if (sl.isRegistered<ProfileRepository>()) {
        try {
          await sl<ProfileRepository>().updateMyProfile(
            matchPreference: pref,
            matchRate: formattedRate,
            interests: result.selectedTags.toList(),
          );
        } catch (_) {}
      }
    }
  }

  // ─── Shared UI Helpers ──────────────────────────────────────────────────────

  /// Replicates the primary gradient button using AppStyles.buttonGradient with glowing shadow.
  Widget _buildGradientPillButton({
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(26),
      child: Container(
        height: 52,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: const LinearGradient(
            colors: [
              Color(0xFFFA22CC),
              Color(0xFF936CE0),
              Color(0xFF34ACEA),
            ],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFA22CC).withValues(alpha: 0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
            fontFamily: 'Outfit',
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarImage({required double size, bool isHeroCover = false}) {
    if (_avatarLocalPath != null) {
      return Image.file(
        File(_avatarLocalPath!),
        width: size,
        height: size,
        fit: BoxFit.cover,
      );
    }

    final doc = widget.profile ??
        (sl.isRegistered<ProfileRepository>()
            ? sl<ProfileRepository>().peekMine()
            : null);
    final avatarFileId = doc?.data['avatarFileId'] as String?;

    if (avatarFileId != null && avatarFileId.isNotEmpty) {
      if (avatarFileId.startsWith('/') ||
          avatarFileId.contains(r':\') ||
          File(avatarFileId).existsSync()) {
        return Image.file(
          File(avatarFileId),
          width: size,
          height: size,
          fit: BoxFit.cover,
        );
      }
      if (avatarFileId == 'assets/images/koala_profile_cover.jpg' ||
          avatarFileId == 'koala' ||
          avatarFileId.startsWith('assets/')) {
        return Image.asset(
          'assets/images/koala_profile_cover.jpg',
          width: size,
          height: size,
          fit: BoxFit.cover,
        );
      }
      final avatarUrl = sl.isRegistered<SocialRepository>()
          ? sl<SocialRepository>().avatarUrl(avatarFileId)
          : '';
      if (avatarUrl.isNotEmpty) {
        return CachedNetworkImage(
          imageUrl: avatarUrl,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorWidget: (_, _, _) => _buildPlaceholder(size, isHeroCover),
        );
      }
    }

    // For now, add image for user (Profile Picture) as requested
    return Image.asset(
      'assets/images/koala_profile_cover.jpg',
      width: size,
      height: size,
      fit: BoxFit.cover,
    );
  }

  Widget _buildPlaceholder(double size, bool isHeroCover) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isHeroCover) {
      return Container(
        width: double.infinity,
        height: size,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF352654),
              Color(0xFF221A36),
              Color(0xFF161524),
            ],
          ),
        ),
      );
    }

    // Circular avatar placeholder for user without profile picture
    final name = _nameCtrl.text.trim();
    return Container(
      width: size,
      height: size,
      color: isDark ? const Color(0xFF282736) : const Color(0xFFF0F0F5),
      alignment: Alignment.center,
      child: name.isNotEmpty
          ? Text(
              name.characters.first.toUpperCase(),
              style: TextStyle(
                color: const Color(0xFFFA22CC),
                fontSize: size * 0.42,
                fontWeight: FontWeight.bold,
                fontFamily: 'Outfit',
              ),
            )
          : Icon(
              Icons.person_rounded,
              size: size * 0.5,
              color: isDark ? const Color(0xFF6B6B78) : const Color(0xFFB0B0BA),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenBg = isDark ? const Color(0xFF161524) : Colors.white;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _cancel();
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        child: Scaffold(
        backgroundColor: screenBg,
        body: ListView(
          padding: EdgeInsets.zero,
          children: [
            // ─── Top Hero Section with Cover, Upload/Generate & Avatar ───────────
            SizedBox(
              height: 330,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Full Cover Hero Image (or sleek gradient if user has no avatar)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 270,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _buildAvatarImage(size: 270, isHeroCover: true),
                        // Dimming translucent overlay for clarity
                        Container(
                          color: Colors.black.withValues(alpha: 0.38),
                        ),
                        // Top gradient scrim for status/app bar
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          height: 100,
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.black.withValues(alpha: 0.65),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Header Nav Bar: Back arrow, "Edit Profile", Checkmark (Save)
                  Positioned(
                    top: MediaQuery.paddingOf(context).top + 4,
                    left: 8,
                    right: 8,
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.arrow_back,
                            color: Colors.white,
                            size: 24,
                          ),
                          onPressed: _cancel,
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'Edit Profile',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'Outfit',
                          ),
                        ),
                        const Spacer(),
                        if (_saving || _photoBusy)
                          const Padding(
                            padding: EdgeInsets.only(right: 12),
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            ),
                          )
                        else
                          IconButton(
                            icon: const Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                            tooltip: 'Save',
                            onPressed: _save,
                          ),
                      ],
                    ),
                  ),

                  // Hero Action Buttons: Upload & Generate
                  Positioned(
                    top: MediaQuery.paddingOf(context).top + 60,
                    left: 0,
                    right: 0,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Upload Button
                        InkWell(
                          onTap: (_saving || _photoBusy) ? null : _pickAvatar,
                          borderRadius: BorderRadius.circular(24),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 36,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.18),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Text(
                              _processingPhoto
                                  ? 'Preparing…'
                                  : _uploadingPhoto
                                      ? 'Uploading…'
                                      : 'Upload',
                              style: const TextStyle(
                                color: Color(0xFF1E1E28),
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'Outfit',
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Generate Button
                        InkWell(
                          onTap: _onGenerateTapped,
                          borderRadius: BorderRadius.circular(24),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.28),
                                width: 0.8,
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.auto_awesome,
                                  color: Colors.white,
                                  size: 15,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Generate',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    fontFamily: 'Outfit',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Round Avatar Circle Overlapping Bottom of Cover
                  Positioned(
                    top: 214,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 114,
                            height: 114,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: screenBg,
                                width: 3.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.15),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: _buildAvatarImage(size: 114),
                            ),
                          ),

                          // Floating Camera Badge Button
                          Positioned(
                            right: 0,
                            bottom: 2,
                            child: GestureDetector(
                              onTap: (_saving || _photoBusy) ? null : _pickAvatar,
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.2),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.camera_alt,
                                  color: Color(0xFF222222),
                                  size: 17,
                                ),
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

            const SizedBox(height: 12),

            // ─── Form Fields Section ──────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Field 1: Name
                  Text(
                    'Name',
                    style: TextStyle(
                      color: isDark ? Colors.white : const Color(0xFF1E1E28),
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Outfit',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _nameCtrl,
                    style: TextStyle(
                      fontSize: 15.5,
                      color: isDark ? Colors.white : Colors.black,
                      fontWeight: FontWeight.w500,
                      fontFamily: 'Outfit',
                    ),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: isDark
                          ? const Color(0xFF1E1E28)
                          : Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: isDark
                              ? const Color(0xFF33333E)
                              : const Color(0xFFE0E0E6),
                          width: 1.2,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: Color(0xFFFA22CC),
                          width: 1.6,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Field 2: About Me
                  Text(
                    'About Me',
                    style: TextStyle(
                      color: isDark ? Colors.white : const Color(0xFF1E1E28),
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Outfit',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _bioCtrl,
                    minLines: 3,
                    maxLines: 5,
                    maxLength: 200,
                    buildCounter: (
                      context, {
                      required currentLength,
                      required isFocused,
                      maxLength,
                    }) {
                      return Text(
                        '$currentLength/$maxLength',
                        style: TextStyle(
                          color: isDark
                              ? const Color(0xFF8A8A96)
                              : const Color(0xFF9E9EA8),
                          fontSize: 12.5,
                        ),
                      );
                    },
                    style: TextStyle(
                      fontSize: 15,
                      color: isDark ? Colors.white : Colors.black,
                      fontFamily: 'Outfit',
                    ),
                    decoration: InputDecoration(
                      hintText: 'Type few words about you',
                      hintStyle: TextStyle(
                        color: isDark
                            ? const Color(0xFF6B6B78)
                            : const Color(0xFFB0B0BA),
                        fontSize: 14.5,
                      ),
                      filled: true,
                      fillColor: isDark
                          ? const Color(0xFF1E1E28)
                          : Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: isDark
                              ? const Color(0xFF33333E)
                              : const Color(0xFFE0E0E6),
                          width: 1.2,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: Color(0xFFFA22CC),
                          width: 1.6,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Field 3: Nickname (Clickable Row)
                  _buildListRow(
                    title: 'Nickname',
                    subtitle: _nickname,
                    isDark: isDark,
                    onTap: _openEditNicknameSheet,
                  ),
                  const SizedBox(height: 12),

                  // Field 4: Gender (Clickable Row)
                  _buildListRow(
                    title: 'Gender',
                    subtitle: _gender,
                    isDark: isDark,
                    onTap: _openGenderSheet,
                  ),
                  const SizedBox(height: 12),

                  // Field 5: Date of Birth (Clickable Row)
                  _buildListRow(
                    title: 'Date of Birth',
                    subtitle: _dob,
                    isDark: isDark,
                    onTap: _pickDateOfBirth,
                  ),
                  const SizedBox(height: 12),

                  // Field 6: Match Preferences (Clickable Row)
                  _buildListRow(
                    title: 'Match Preferences',
                    subtitle: _matchPreference,
                    trailingText: _matchRate,
                    isDark: isDark,
                    onTap: _openMatchPreferencesSheet,
                  ),
                  const SizedBox(height: 12),

                  // Field 7: My Languages (Clickable Row)
                  _buildListRow(
                    title: 'My Languages',
                    subtitle: _languagesDisplayText,
                    isDark: isDark,
                    onTap: _openLanguagesSheet,
                  ),

                  const SizedBox(height: 48),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

  Widget _buildListRow({
    required String title,
    String? subtitle,
    String? trailingText,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : const Color(0xFF1E1E28),
                      fontFamily: 'Outfit',
                    ),
                  ),
                  if (subtitle != null && subtitle.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark
                            ? const Color(0xFF8A8A96)
                            : const Color(0xFF757580),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailingText != null && trailingText.isNotEmpty) ...[
              Text(
                trailingText,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : const Color(0xFF1E1E28),
                  fontFamily: 'Outfit',
                ),
              ),
              const SizedBox(width: 4),
            ],
            Icon(
              Icons.chevron_right_rounded,
              color: isDark
                  ? const Color(0xFF6B6B78)
                  : const Color(0xFFB0B0BA),
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}

class _WhiteMatchPreferencesModal extends StatefulWidget {
  final int initialCoinPrice;
  final bool initialMatchProfileEnabled;
  final Set<String> initialTags;

  const _WhiteMatchPreferencesModal({
    required this.initialCoinPrice,
    required this.initialMatchProfileEnabled,
    required this.initialTags,
  });

  @override
  State<_WhiteMatchPreferencesModal> createState() =>
      _WhiteMatchPreferencesModalState();
}

class _WhiteMatchPreferencesModalState
    extends State<_WhiteMatchPreferencesModal> {
  late int _selectedCoinPrice;
  late bool _matchProfileEnabled;
  late final Set<String> _selectedTags;

  final List<int> _coinPrices = [
    50, 100, 200, 300, 400, 500, 700, 1000, 3000
  ];
  final List<String> _tags = [
    'Single',
    'Traveler',
    'Dreamer',
    'Relationships',
    'Dancer',
    'Business',
    'Chill',
    'Social',
    'Artist',
  ];

  @override
  void initState() {
    super.initState();
    _selectedCoinPrice = widget.initialCoinPrice;
    _matchProfileEnabled = widget.initialMatchProfileEnabled;
    _selectedTags = Set<String>.from(widget.initialTags);
    if (_selectedTags.isEmpty) {
      _selectedTags.add('Single');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFDCDCE0),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Row(
                children: [
                  const Text(
                    'Match Preferences',
                    style: TextStyle(
                      color: Color(0xFF1E1E28),
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Outfit',
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Color(0xFFF2F2F5),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close,
                        size: 18,
                        color: Color(0xFF6B6B78),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Match price per minute',
                      style: TextStyle(
                        color: Color(0xFF1E1E28),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'Outfit',
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Accept invites and earn gifts with the coin price of your choice per minute',
                      style: TextStyle(
                        color: Color(0xFF757580),
                        fontSize: 13.5,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: _coinPrices.map((price) {
                        final isSelected = _selectedCoinPrice == price;
                        return GestureDetector(
                          onTap: () => setState(() => _selectedCoinPrice = price),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFFFFF0F4)
                                  : const Color(0xFFF6F6F9),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isSelected
                                    ? const Color(0xFFFA22CC)
                                    : const Color(0xFFE5E5EA),
                                width: isSelected ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.monetization_on,
                                  color: Color(0xFFFFB800),
                                  size: 16,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  price >= 1000
                                      ? '${(price / 1000).toStringAsFixed(price % 1000 == 0 ? 0 : 1)},000'
                                      : price.toString(),
                                  style: TextStyle(
                                    color: isSelected
                                        ? const Color(0xFFFA22CC)
                                        : const Color(0xFF222228),
                                    fontSize: 14,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    fontFamily: 'Outfit',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 28),
                    const Text(
                      'Match profile',
                      style: TextStyle(
                        color: Color(0xFF1E1E28),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'Outfit',
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Enable Match Profile and receive Match Call invites',
                      style: TextStyle(
                        color: Color(0xFF757580),
                        fontSize: 13.5,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _buildMatchProfileButton(
                          true,
                          'Match On',
                          Icons.videocam_outlined,
                        ),
                        const SizedBox(width: 12),
                        _buildMatchProfileButton(
                          false,
                          'Match Off',
                          Icons.videocam_off_outlined,
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    const Text(
                      'About Me',
                      style: TextStyle(
                        color: Color(0xFF1E1E28),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'Outfit',
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: _tags.map((tag) {
                        final isSelected = _selectedTags.contains(tag);
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              if (isSelected) {
                                if (_selectedTags.length > 1) {
                                  _selectedTags.remove(tag);
                                }
                              } else {
                                _selectedTags.add(tag);
                              }
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFFFFF0F4)
                                  : const Color(0xFFF6F6F9),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isSelected
                                    ? const Color(0xFFFA22CC)
                                    : const Color(0xFFE5E5EA),
                                width: isSelected ? 1.5 : 1,
                              ),
                            ),
                            child: Text(
                              tag,
                              style: TextStyle(
                                color: isSelected
                                    ? const Color(0xFFFA22CC)
                                    : const Color(0xFF3A3A42),
                                fontSize: 14,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                fontFamily: 'Outfit',
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: GestureDetector(
                onTap: () {
                  Navigator.pop(
                    context,
                    (
                      coinPrice: _selectedCoinPrice,
                      matchProfileEnabled: _matchProfileEnabled,
                      selectedTags: _selectedTags,
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFFFA22CC),
                        Color(0xFF936CE0),
                        Color(0xFF34ACEA),
                      ],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFA22CC).withValues(alpha: 0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'Save Preferences',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Outfit',
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMatchProfileButton(
    bool isEnabledOption,
    String title,
    IconData icon,
  ) {
    final isSelected = _matchProfileEnabled == isEnabledOption;
    return GestureDetector(
      onTap: () => setState(() => _matchProfileEnabled = isEnabledOption),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFFFFF0F4)
              : const Color(0xFFF6F6F9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? const Color(0xFFFA22CC)
                : const Color(0xFFE5E5EA),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected
                  ? const Color(0xFFFA22CC)
                  : const Color(0xFF757580),
              size: 17,
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                color: isSelected
                    ? const Color(0xFFFA22CC)
                    : const Color(0xFF3A3A42),
                fontSize: 14,
                fontWeight:
                    isSelected ? FontWeight.w700 : FontWeight.w500,
                fontFamily: 'Outfit',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

