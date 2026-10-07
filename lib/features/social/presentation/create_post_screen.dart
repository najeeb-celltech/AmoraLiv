import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/tap_bounce.dart';
import '../data/image_compress.dart';
import '../data/image_pick_flow.dart';
import 'post_filters.dart';
import 'social_providers.dart';

class CreatePostScreen extends ConsumerStatefulWidget {
  final bool asStory;
  final String? initialImagePath;
  final bool isExclusive;

  const CreatePostScreen({
    super.key,
    this.asStory = false,
    this.initialImagePath,
    this.isExclusive = false,
  });
  @override
  ConsumerState<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends ConsumerState<CreatePostScreen> {
  String? _imagePath;
  final _caption = TextEditingController();
  final _previewKey = GlobalKey();
  PostFilter _filter = PostFilter.none;
  bool _uploading = false;
  bool _picking = false;
  String? _error;
  int _step = 0; // 0 pick → 1 filter → 2 caption
  late bool _asStory;
  bool _kindFlash = false;

  @override
  void initState() {
    super.initState();
    _asStory = widget.asStory;
    if (widget.initialImagePath != null) {
      _imagePath = widget.initialImagePath;
      _step = 1;
    }
  }

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  void _setKind(bool story, {bool fromDoubleTap = false}) {
    if (_asStory == story) return;
    HapticFeedback.selectionClick();
    setState(() {
      _asStory = story;
      _kindFlash = fromDoubleTap;
    });
    if (fromDoubleTap) {
      Future<void>.delayed(Duration(milliseconds: 900), () {
        if (mounted) setState(() => _kindFlash = false);
      });
    }
  }

  Future<void> _pick(ImageSource source) async {
    if (_picking) return;
    setState(() {
      _picking = true;
      _error = null;
    });
    try {
      final readyPath = await ImagePickFlow.pickCropAndCompress(
        source: source,
        isDark: context.isDark,
        lockSquare: !_asStory,
        aspectRatio: _asStory
            ? CropAspectRatio(ratioX: 9, ratioY: 16)
            : CropAspectRatio(ratioX: 1, ratioY: 1),
        cropTitle: _asStory ? 'Crop story' : 'Crop post',
      );
      if (readyPath == null) return;
      if (!mounted) return;
      setState(() {
        _imagePath = readyPath;
        _filter = PostFilter.none;
        _step = 1;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      final msg =
          'Could not open photo from ${source == ImageSource.gallery ? "gallery" : "camera"}. Try again.';
      setState(() => _error = msg);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<String> _exportFiltered() async {
    final path = _imagePath!;
    if (_filter.id == 'none') return path;

    final boundary =
        _previewKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return path;
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    if (bytes == null) return path;
    final out = File(
        '${Directory.systemTemp.path}/amoraliv_post_${DateTime.now().millisecondsSinceEpoch}.png');
    await out.writeAsBytes(bytes.buffer.asUint8List());
    return out.path;
  }

  Future<void> _submit() async {
    if (_imagePath == null || _uploading) return;
    setState(() {
      _uploading = true;
      _error = null;
    });
    try {
      final exportPath = await _exportFiltered();
      final webpPath = await compressPostImage(exportPath);
      await ref.read(socialRepositoryProvider).createPost(
            imagePath: webpPath,
            caption: _caption.text.trim(),
            kind: _asStory ? 'story' : (widget.isExclusive ? 'exclusive' : 'post'),
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final title = _step == 0
        ? (_asStory ? 'New story' : (widget.isExclusive ? 'New exclusive' : 'New post'))
        : _step == 1
            ? 'Filter'
            : (_asStory ? 'Share story' : (widget.isExclusive ? 'Exclusive post' : 'Caption'));
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? Theme.of(context).scaffoldBackgroundColor : Colors.white,
      resizeToAvoidBottomInset: false,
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
        leading: (_step == 0 || (widget.initialImagePath != null && _step == 1))
            ? IconButton(
                icon: Icon(
                  widget.initialImagePath != null && _step == 1
                      ? Icons.arrow_back_ios_new_rounded
                      : Icons.close_rounded,
                  color: Colors.white,
                  size: widget.initialImagePath != null && _step == 1 ? 20 : 24,
                ),
                onPressed: () => Navigator.pop(context),
              )
            : IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: Colors.white, size: 20),
                onPressed: () => setState(() => _step -= 1),
              ),
        title: Text(
          title,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 18,
            letterSpacing: -0.2,
          ),
        ),
        actions: [
          if (_step == 1)
            TextButton(
              onPressed: () => setState(() => _step = 2),
              child: Text('Next',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
            ),
          SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: _step == 0
            ? _pickStep(vox)
            : _step == 1
                ? _filterStep(vox)
                : _captionStep(vox),
      ),
    );
  }

  Widget _kindSwitcher(AmoraLivColors vox) {
    return Container(
      padding: EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: vox.inputFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: vox.border),
      ),
      child: Row(
        children: [
          _kindChip(
            selected: !_asStory,
            icon: Iconsax.gallery,
            label: 'Post',
            muted: vox.muted,
            onTap: () => _setKind(false),
          ),
          _kindChip(
            selected: _asStory,
            icon: Iconsax.story,
            label: 'Story',
            muted: vox.muted,
            onTap: () => _setKind(true),
          ),
        ],
      ),
    );
  }

  Widget _kindChip({
    required bool selected,
    required IconData icon,
    required String label,
    required Color muted,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: TapBounce(
        onTap: onTap,
        child: AnimatedContainer(
          duration: Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: selected
                ? const LinearGradient(
                    colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  )
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: selected ? Colors.white : muted),
              SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: selected ? Colors.white : muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _doubleTapHint(AmoraLivColors vox) {
    return Text(
      'Double-tap the photo to switch Post ↔ Story',
      textAlign: TextAlign.center,
      style: TextStyle(
        fontFamily: 'DM Sans',
        color: vox.muted,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _kindFlashOverlay() {
    if (!_kindFlash) return SizedBox.shrink();
    return Positioned.fill(
      child: IgnorePointer(
        child: Center(
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: context.amoraliv.ink.withValues(alpha: 0.62),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _asStory ? Iconsax.story : Iconsax.gallery,
                  color: Colors.white,
                  size: 18,
                ),
                SizedBox(width: 8),
                Text(
                  _asStory ? 'Story · 24 hours' : 'Feed post',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _pickStep(AmoraLivColors vox) {
    return Padding(
      padding: EdgeInsets.all(20),
      child: Column(
        children: [
          _kindSwitcher(vox),
          SizedBox(height: 14),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: vox.inputFill,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: vox.border),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _asStory ? Iconsax.story : Iconsax.gallery_add,
                    size: 48,
                    color: vox.muted,
                  ),
                  SizedBox(height: 12),
                  Text(
                    _asStory ? 'Add a story' : 'Add a photo',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      color: vox.ink,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    _asStory
                        ? 'Visible for 24 hours on the feed'
                        : 'Gallery or camera — then pick a filter',
                    style: TextStyle(color: vox.muted, fontSize: 13.5),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 12),
          _doubleTapHint(vox),
          SizedBox(height: 12),
          if (_picking) ...[
            Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: LinearProgressIndicator(minHeight: 3),
            ),
          ],
          if (_error != null) ...[
            Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text(_error!,
                  style: TextStyle(
                      color: AppColors.brandPink, fontWeight: FontWeight.w600)),
            ),
          ],
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _picking ? null : () => _pick(ImageSource.gallery),
                  icon: Icon(Iconsax.gallery, size: 18),
                  label: Text(_picking ? 'Opening…' : 'Gallery'),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _picking ? null : () => _pick(ImageSource.camera),
                  icon: Icon(Iconsax.camera, size: 18, color: vox.ink),
                  label: Text('Camera', style: TextStyle(color: vox.ink)),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: vox.border),
                    padding: EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: AppStyles.pillRadius),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _filterStep(AmoraLivColors vox) {
    final file = File(_imagePath!);
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: _kindSwitcher(vox),
        ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: GestureDetector(
              onDoubleTap: () => _setKind(!_asStory, fromDoubleTap: true),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: AspectRatio(
                  aspectRatio: _asStory ? 9 / 16 : 1,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      RepaintBoundary(
                        key: _previewKey,
                        child: FilteredImage(
                          image: FileImage(file),
                          filter: _filter,
                        ),
                      ),
                      _kindFlashOverlay(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(height: 8),
        _doubleTapHint(vox),
        SizedBox(height: 12),
        SizedBox(
          height: 108,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: 14),
            itemCount: PostFilter.all.length,
            separatorBuilder: (_, _) => SizedBox(width: 10),
            itemBuilder: (_, i) {
              final f = PostFilter.all[i];
              final selected = f.id == _filter.id;
              return GestureDetector(
                onTap: () => setState(() => _filter = f),
                child: Column(
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected
                              ? Color(0xFFFA22CC)
                              : vox.border,
                          width: selected ? 2.5 : 1,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: ColorFiltered(
                        colorFilter: ColorFilter.matrix(f.matrix),
                        child: Image.file(file, fit: BoxFit.cover),
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      f.label,
                      style: TextStyle(
                        color: selected ? Color(0xFFFA22CC) : vox.muted,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        SizedBox(height: 8),
      ],
    );
  }

  Widget _captionStep(AmoraLivColors vox) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        children: [
          _kindSwitcher(vox),
          SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onDoubleTap: () => _setKind(!_asStory, fromDoubleTap: true),
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SizedBox(
                        width: 88,
                        height: _asStory ? 132 : 88,
                        child: FilteredImage(
                          image: FileImage(File(_imagePath!)),
                          filter: _filter,
                        ),
                      ),
                    ),
                    _kindFlashOverlay(),
                  ],
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _caption,
                  maxLength: 500,
                  maxLines: 5,
                  style: TextStyle(color: vox.ink, fontFamily: 'DM Sans'),
                  decoration: InputDecoration(
                    hintText: _asStory ? 'Add a line…' : 'Write a caption…',
                    hintStyle: TextStyle(color: vox.muted),
                    border: InputBorder.none,
                    counterStyle: TextStyle(color: vox.muted, fontSize: 11),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          _doubleTapHint(vox),
          if (_asStory) ...[
            SizedBox(height: 10),
            Row(
              children: [
                Icon(Iconsax.timer_1, size: 16, color: vox.muted),
                SizedBox(width: 6),
                Text(
                  'Disappears from the feed after 24 hours',
                  style: TextStyle(
                    fontFamily: 'DM Sans',
                    color: vox.muted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
          if (_error != null) ...[
            SizedBox(height: 8),
            Text(_error!,
                style: TextStyle(
                    color: AppColors.brandPink, fontWeight: FontWeight.w600)),
          ],
          SizedBox(height: 24),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: const LinearGradient(
                colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFA22CC).withValues(alpha: 0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ElevatedButton(
              onPressed: _uploading ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                _uploading
                    ? (_asStory ? 'Sharing…' : 'Posting…')
                    : (_asStory ? 'Share story' : 'Post'),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
