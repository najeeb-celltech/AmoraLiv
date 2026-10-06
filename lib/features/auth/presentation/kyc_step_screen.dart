import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/auth_errors.dart';
import '../../notifications/presentation/referral_celebration_sheet.dart';
import '../../social/data/image_pick_flow.dart';
import '../../wallet/presentation/wallet_providers.dart';
import '../data/kyc_ocr_local.dart';
import 'auth_providers.dart';
import 'pan_input_formatter.dart';

class KycStepScreen extends ConsumerStatefulWidget {
  final VoidCallback onFinished;
  final bool showBack;
  final bool fromWallet;

  const KycStepScreen({
    super.key,
    required this.onFinished,
    this.showBack = false,
    this.fromWallet = false,
  });

  @override
  ConsumerState<KycStepScreen> createState() => _KycStepScreenState();
}

class _KycStepScreenState extends ConsumerState<KycStepScreen> {
  final _aadhaarController = TextEditingController();
  final _legalNameController = TextEditingController();
  final _panController = TextEditingController();
  final _addressController = TextEditingController();

  String? _aadhaarFrontPath;
  String? _aadhaarBackPath;
  String? _panFrontPath;

  String? _aadhaarFrontFileId;
  String? _aadhaarBackFileId;
  String? _panFrontFileId;

  bool _extractingAadhaar = false;
  bool _extractingPan = false;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _aadhaarController.dispose();
    _legalNameController.dispose();
    _panController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<String?> _pickIdImage({required String title}) async {
    try {
      return await ImagePickFlow.pickCropAndCompress(
        source: ImageSource.gallery,
        isDark: context.isDark,
        lockSquare: false,
        aspectRatio: ImagePickFlow.idCardAspectRatio,
        cropTitle: title,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open that photo. Try another.')),
        );
      }
      return null;
    }
  }

  Future<void> _pickAadhaarFront() async {
    final path = await _pickIdImage(title: 'Crop Aadhaar front');
    if (path == null || !mounted) return;
    setState(() {
      _aadhaarFrontPath = path;
      _aadhaarFrontFileId = null;
      _error = null;
    });
    // Front alone has number + name — don't wait for the back.
    await _extractAadhaarFront();
  }

  Future<void> _pickAadhaarBack() async {
    final path = await _pickIdImage(title: 'Crop Aadhaar back');
    if (path == null || !mounted) return;
    setState(() {
      _aadhaarBackPath = path;
      _aadhaarBackFileId = null;
      _error = null;
    });
    await _extractAddressFrom(_aadhaarBackPath!);
  }

  Future<void> _pickPanFront() async {
    final path = await _pickIdImage(title: 'Crop PAN front');
    if (path == null || !mounted) return;
    setState(() {
      _panFrontPath = path;
      _panFrontFileId = null;
      _error = null;
    });
    // PAN front only — number is on the front page.
    await _extractPanFront();
  }

  void _applyExtract({
    String? aadhaar,
    String? pan,
    String? name,
    String? address,
    bool overwriteName = false,
    bool overwriteAddress = false,
  }) {
    if (aadhaar != null && aadhaar.isNotEmpty) {
      _aadhaarController.text = aadhaar;
    }
    if (pan != null && pan.isNotEmpty) {
      _panController.text = pan;
    }
    if (name != null &&
        name.isNotEmpty &&
        (overwriteName || _legalNameController.text.trim().isEmpty)) {
      _legalNameController.text = name;
    }
    if (address != null &&
        address.isNotEmpty &&
        (overwriteAddress || _addressController.text.trim().isEmpty)) {
      _addressController.text = address;
    }
  }

  Future<void> _extractAadhaarFront() async {
    final path = _aadhaarFrontPath;
    if (path == null || _extractingAadhaar) return;
    setState(() {
      _extractingAadhaar = true;
      _error = null;
    });
    try {
      // 1) On-device OCR — quick Aadhaar digits only (name comes from Gemini).
      final local = await KycOcrLocal.extractAadhaarFront(path);
      if (!mounted) return;
      if (local.aadhaarNumber.isNotEmpty) {
        _applyExtract(aadhaar: local.aadhaarNumber);
        setState(() {});
      }

      // 2) Always call Gemini for legal name + cross-check of ML Aadhaar.
      final kyc = ref.read(kycRepositoryProvider);
      _aadhaarFrontFileId ??=
          await kyc.uploadKycImage(path, label: 'aadhaar_front');
      try {
        final cloud = await kyc.extractAadhaar(
          frontFileId: _aadhaarFrontFileId!,
          candidateAadhaar: local.aadhaarNumber,
        );
        if (!mounted) return;
        _applyExtract(
          aadhaar: cloud.aadhaarNumber.isNotEmpty
              ? cloud.aadhaarNumber
              : local.aadhaarNumber,
          name: cloud.fullName,
          address: cloud.currentAddress,
          overwriteName: true,
        );
        setState(() {});
        if (cloud.fullName.isEmpty && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                cloud.warning ??
                    'Could not read legal name — please type it as on Aadhaar.',
              ),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                friendlyAuthError(
                  e,
                  fallback:
                      'Could not verify with AI. Enter name/number manually.',
                ),
              ),
            ),
          );
        }
      }

      final digits = _aadhaarController.text.replaceAll(RegExp(r'\D'), '');
      if (digits.length != 12 && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Could not read Aadhaar number — please type the 12 digits.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = friendlyAuthError(
              e,
              fallback: 'Could not read Aadhaar. Enter details manually.',
            ));
      }
    } finally {
      if (mounted) setState(() => _extractingAadhaar = false);
    }
  }

  Future<void> _extractPanFront() async {
    final path = _panFrontPath;
    if (path == null || _extractingPan) return;
    setState(() {
      _extractingPan = true;
      _error = null;
    });
    try {
      final local = await KycOcrLocal.extractPanFront(path);
      if (!mounted) return;
      // Only fill PAN number here — legal name comes from Aadhaar + Gemini.
      if (local.panNumber.isNotEmpty) {
        _applyExtract(pan: local.panNumber);
        setState(() {});
      }

      final kyc = ref.read(kycRepositoryProvider);
      _panFrontFileId ??= await kyc.uploadKycImage(path, label: 'pan_front');
      try {
        final cloud = await kyc.extractPan(frontFileId: _panFrontFileId!);
        if (!mounted) return;
        _applyExtract(pan: cloud.panNumber);
        setState(() {});
      } catch (_) {}

      if (!isValidPan(_panController.text) && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              local.warning ??
                  'Could not read PAN — enter it in ABCDE1234F format.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = friendlyAuthError(
              e,
              fallback: 'Could not read PAN. Enter details manually.',
            ));
      }
    } finally {
      if (mounted) setState(() => _extractingPan = false);
    }
  }

  Future<void> _extractAddressFrom(String path) async {
    try {
      // 1) Quick on-device draft (cleaned).
      final local = await KycOcrLocal.extractAddress(path);
      if (!mounted) return;
      if (local.currentAddress.isNotEmpty) {
        _applyExtract(address: local.currentAddress);
        setState(() {});
      }

      // 2) Gemini → proper readable postal address (overwrites draft).
      final kyc = ref.read(kycRepositoryProvider);
      _aadhaarBackFileId ??=
          await kyc.uploadKycImage(path, label: 'aadhaar_back');
      try {
        final cloud = await kyc.extractAddress(
          backFileId: _aadhaarBackFileId!,
          draftAddress: local.currentAddress,
        );
        if (!mounted) return;
        if (cloud.currentAddress.isNotEmpty) {
          _applyExtract(
            address: cloud.currentAddress,
            overwriteAddress: true,
          );
          setState(() {});
        }
      } catch (_) {
        // Keep local draft if cloud formatting fails.
      }
    } catch (_) {}
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() => _error = null);

    if (_aadhaarFrontPath == null || _aadhaarBackPath == null) {
      setState(() => _error = 'Upload Aadhaar front and back.');
      return;
    }
    if (_panFrontPath == null) {
      setState(() => _error = 'Upload your PAN card front.');
      return;
    }

    final aadhaar = _aadhaarController.text.replaceAll(RegExp(r'\D'), '');
    final pan = _panController.text.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final name = _legalNameController.text.trim();
    final address = KycOcrLocal.formatAddress(_addressController.text);

    if (aadhaar.length != 12) {
      setState(() => _error = 'Enter a valid 12-digit Aadhaar number.');
      return;
    }
    if (!isValidPan(pan)) {
      setState(() => _error = 'Enter a valid PAN (e.g. ABCDE1234F).');
      return;
    }
    if (name.length < 2) {
      setState(() => _error = 'Name as per ID is required.');
      return;
    }

    setState(() => _submitting = true);
    try {
      final kyc = ref.read(kycRepositoryProvider);
      _aadhaarFrontFileId ??=
          await kyc.uploadKycImage(_aadhaarFrontPath!, label: 'aadhaar_front');
      _aadhaarBackFileId ??=
          await kyc.uploadKycImage(_aadhaarBackPath!, label: 'aadhaar_back');
      _panFrontFileId ??=
          await kyc.uploadKycImage(_panFrontPath!, label: 'pan_front');

      final result = await kyc.submit(
        aadhaarFrontFileId: _aadhaarFrontFileId!,
        aadhaarBackFileId: _aadhaarBackFileId!,
        panFrontFileId: _panFrontFileId!,
        aadhaarNumber: aadhaar,
        panNumber: pan,
        fullName: name,
        currentAddress: address,
      );

      if (!mounted) return;

      if (result.requiresAdminReview) {
        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            title: Text('Verification pending'),
            content: Text(
              widget.fromWallet
                  ? 'Your KYC was submitted. You can withdraw once our team approves it.'
                  : 'Your KYC was submitted. Creator accounts are reviewed by our team before you can go live. You can explore the app meanwhile.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text('Continue'),
              ),
            ],
          ),
        );
      } else if (widget.fromWallet) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('KYC approved. You can withdraw now.')),
          );
        }
      } else {
        final openWallet = await showReferralCelebrationSheet(
          context,
          kind: ReferralCelebrationKind.joinerWelcome,
          title: 'You\'re verified — add coins',
          body:
              'KYC complete. Add coins to send gifts in live rooms. Chat is free. If a friend invited you, they earn commission when you recharge.',
        );
        if (openWallet && mounted) {
          ref.read(pendingWalletOpenProvider.notifier).state = true;
        }
      }

      if (!mounted) return;
      widget.onFinished();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = friendlyAuthError(
            e,
            fallback: 'Could not submit KYC. Please try again.',
          ));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: EdgeInsets.only(left: 4, bottom: 12),
      child: Text(
        text,
        style: TextStyle(
          color: context.amoraliv.ink,
          fontSize: 18,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.3,
        ),
      ),
    );
  }

  Widget _docTile({
    required String label,
    required String? path,
    required VoidCallback onTap,
  }) {
    final vox = context.amoraliv;
    return Expanded(
      child: GestureDetector(
        onTap: (_submitting || _extractingAadhaar || _extractingPan) ? null : onTap,
        child: Container(
          height: 110,
          decoration: BoxDecoration(
            color: vox.inputFill,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: vox.border, width: 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: path == null
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_a_photo_outlined,
                        color: Color(0xFFFA22CC), size: 28),
                    SizedBox(height: 8),
                    Text(
                      label,
                      style: TextStyle(
                        color: vox.subtle,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ],
                )
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.file(File(path), fit: BoxFit.cover),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Container(
                        color: context.amoraliv.muted,
                        padding: EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    String? hint,
    String? helperText,
    int maxLines = 1,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    TextCapitalization textCapitalization = TextCapitalization.none,
    ValueChanged<String>? onChanged,
  }) {
    final vox = context.amoraliv;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(left: 12, bottom: 8),
          child: Text(
            label,
            style: TextStyle(
              color: vox.ink,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          textCapitalization: textCapitalization,
          onChanged: onChanged,
          style: TextStyle(
            color: vox.ink,
            fontSize: 16,
            fontWeight: FontWeight.w500,
            letterSpacing: label.toLowerCase().contains('pan') ? 1.2 : null,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: vox.muted, fontSize: 15),
            fillColor: vox.inputFill,
            filled: true,
            contentPadding:
                EdgeInsets.symmetric(horizontal: 24, vertical: 18),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(maxLines > 1 ? 20 : 28),
              borderSide: BorderSide(color: vox.border, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(maxLines > 1 ? 20 : 28),
              borderSide: BorderSide(color: Color(0xFFFA22CC), width: 1.5),
            ),
          ),
        ),
        if (helperText != null && helperText.isNotEmpty) ...[
          SizedBox(height: 6),
          Padding(
            padding: EdgeInsets.only(left: 12),
            child: Text(
              helperText,
              style: TextStyle(
                color: vox.muted,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.6,
              ),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final busy = _submitting || _extractingAadhaar || _extractingPan;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? Theme.of(context).scaffoldBackgroundColor : Colors.white,
      appBar: AppBar(
        backgroundColor: Color(0xFFFA22CC),
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        centerTitle: true,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
          systemStatusBarContrastEnforced: false,
        ),
        leading: widget.showBack
            ? IconButton(
                icon: Icon(Icons.arrow_back_ios_new_rounded,
                    color: Colors.white, size: 20),
                tooltip: 'Back',
                onPressed: () => Navigator.of(context).pop(),
              )
            : null,
        title: Text(
          'Identity Verification',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 18,
            letterSpacing: -0.2,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          physics: BouncingScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
                    Text(
                      widget.fromWallet
                          ? 'Complete KYC to withdraw to UPI or bank. Upload Aadhaar (front + back) and PAN (front only). We auto-fill details — you can edit before submitting.'
                          : 'Upload Aadhaar (front + back) and PAN (front only). We auto-fill Aadhaar number, legal name, and PAN — you can edit before submitting.',
                      style: TextStyle(
                        color: vox.subtle,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                      ),
                    ),
                    SizedBox(height: 24),
                    _sectionLabel('Aadhaar card'),
                    Row(
                      children: [
                        _docTile(
                          label: 'Front',
                          path: _aadhaarFrontPath,
                          onTap: _pickAadhaarFront,
                        ),
                        SizedBox(width: 12),
                        _docTile(
                          label: 'Back',
                          path: _aadhaarBackPath,
                          onTap: _pickAadhaarBack,
                        ),
                      ],
                    ),
                    if (_extractingAadhaar) ...[
                      SizedBox(height: 12),
                      Row(
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFFFA22CC),
                            ),
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Reading Aadhaar & verifying name…',
                            style: TextStyle(
                              color: vox.subtle,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                    SizedBox(height: 16),
                    _field(
                      label: 'Aadhaar number',
                      controller: _aadhaarController,
                      hint: '12-digit number',
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(12),
                      ],
                    ),
                    SizedBox(height: 16),
                    _field(
                      label: 'Legal name (as on ID)',
                      controller: _legalNameController,
                      hint: 'Full name',
                      textCapitalization: TextCapitalization.words,
                    ),
                    SizedBox(height: 28),
                    _sectionLabel('PAN card (front only)'),
                    Row(
                      children: [
                        _docTile(
                          label: 'PAN front',
                          path: _panFrontPath,
                          onTap: _pickPanFront,
                        ),
                        SizedBox(width: 12),
                        Expanded(child: SizedBox()),
                      ],
                    ),
                    if (_extractingPan) ...[
                      SizedBox(height: 12),
                      Row(
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFFFA22CC),
                            ),
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Reading PAN…',
                            style: TextStyle(
                              color: vox.subtle,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                    SizedBox(height: 16),
                    _field(
                      label: 'PAN number',
                      controller: _panController,
                      hint: 'ABCDE1234F',
                      textCapitalization: TextCapitalization.characters,
                      inputFormatters: [PanInputFormatter()],
                      helperText: formatPanHint(_panController.text),
                      onChanged: (_) => setState(() {}),
                    ),
                    SizedBox(height: 16),
                    _field(
                      label: 'Current address',
                      controller: _addressController,
                      hint: 'Address as on documents',
                      maxLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                    ),
                    if (_error != null) ...[
                      SizedBox(height: 16),
                      Text(
                        _error!,
                        style: TextStyle(
                          color: Colors.redAccent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    SizedBox(height: 28),
                    Container(
                      width: double.infinity,
                      height: 52,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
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
                        onPressed: busy ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: _submitting
                            ? SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                'Submit Verification',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.2,
                                ),
                              ),
                      ),
                    ),
                    SizedBox(height: 32),
                  ],
                ),
              ),
      ),
    );
  }
}

