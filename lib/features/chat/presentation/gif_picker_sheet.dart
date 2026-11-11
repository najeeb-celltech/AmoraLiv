import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/tap_bounce.dart';

class GifItem {
  final String id;
  final String title;
  final String category;
  final List<String> tags;
  final String url;

  const GifItem({
    required this.id,
    required this.title,
    required this.category,
    required this.tags,
    required this.url,
  });
}

const List<GifItem> _kCuratedGifs = [
  // Trending
  GifItem(
    id: 'dance_party',
    title: 'Dance Party',
    category: 'Trending',
    tags: ['dance', 'party', 'happy', 'excited', 'fun'],
    url: 'https://i.giphy.com/l0HlHFRbmaZtBRhXG.gif',
  ),
  GifItem(
    id: 'thumbs_up',
    title: 'Thumbs Up',
    category: 'Trending',
    tags: ['thumbs', 'up', 'yes', 'agree', 'cool', 'ok', 'good'],
    url: 'https://i.giphy.com/3o7abKhOpu0NwenH3O.gif',
  ),
  GifItem(
    id: 'happy_cat',
    title: 'Happy Cat',
    category: 'Trending',
    tags: ['cat', 'happy', 'cute', 'vibes', 'kitten'],
    url: 'https://i.giphy.com/blSTtZehjAZ8I.gif',
  ),
  GifItem(
    id: 'confetti_blast',
    title: 'Confetti Blast',
    category: 'Trending',
    tags: ['celebrate', 'confetti', 'party', 'congrats', 'hooray'],
    url: 'https://i.giphy.com/artj92V8o75VPL7AeQ.gif',
  ),
  GifItem(
    id: 'applause',
    title: 'Applause Clap',
    category: 'Trending',
    tags: ['clap', 'applause', 'bravo', 'congrats', 'cheer'],
    url: 'https://i.giphy.com/26FLdmIp6wJr91JAI.gif',
  ),
  GifItem(
    id: 'popcorn',
    title: 'Popcorn Eating',
    category: 'Trending',
    tags: ['popcorn', 'eating', 'watching', 'drama', 'movie'],
    url: 'https://i.giphy.com/111ebonMs90YLu.gif',
  ),

  // Reactions
  GifItem(
    id: 'shocked_wow',
    title: 'Shocked Wow',
    category: 'Reactions',
    tags: ['shocked', 'wow', 'omg', 'what', 'no way', 'gasp'],
    url: 'https://i.giphy.com/l3q2K5jinAlChoCLS.gif',
  ),
  GifItem(
    id: 'mind_blown',
    title: 'Mind Blown',
    category: 'Reactions',
    tags: ['mind', 'blown', 'boom', 'crazy', 'insane', 'whoa'],
    url: 'https://i.giphy.com/xT0xeJpnrWC4XWblEk.gif',
  ),
  GifItem(
    id: 'speechless',
    title: 'Speechless',
    category: 'Reactions',
    tags: ['speechless', 'blank', 'stare', 'huh', 'what'],
    url: 'https://i.giphy.com/26ufdipQqU2lhNA4g.gif',
  ),
  GifItem(
    id: 'nodding_yes',
    title: 'Nodding Yes',
    category: 'Reactions',
    tags: ['nod', 'yes', 'agree', 'exactly', 'sure', 'yup'],
    url: 'https://i.giphy.com/jpbnoe3UIa8TU8LM13.gif',
  ),
  GifItem(
    id: 'cheers_drink',
    title: 'Cheers Drink',
    category: 'Reactions',
    tags: ['cheers', 'drink', 'toast', 'celebrate', 'salute'],
    url: 'https://i.giphy.com/g9582DNuQppxC.gif',
  ),

  // Love
  GifItem(
    id: 'heart_eyes',
    title: 'Heart Eyes',
    category: 'Love',
    tags: ['heart', 'love', 'crush', 'cute', 'adore', 'romantic'],
    url: 'https://i.giphy.com/M90mJvfWfd5mbUuULX.gif',
  ),
  GifItem(
    id: 'blowing_kiss',
    title: 'Blowing Kiss',
    category: 'Love',
    tags: ['kiss', 'love', 'muah', 'sweet', 'hearts', 'babe'],
    url: 'https://i.giphy.com/l0MYt5jPR6QX5pnqM.gif',
  ),
  GifItem(
    id: 'hearts_floating',
    title: 'Hearts Floating',
    category: 'Love',
    tags: ['hearts', 'floating', 'love', 'romance', 'in love'],
    url: 'https://i.giphy.com/3oEjI6SIIHBdRxXI40.gif',
  ),
  GifItem(
    id: 'warm_hug',
    title: 'Warm Hug',
    category: 'Love',
    tags: ['hug', 'cuddle', 'warm', 'love', 'comfort', 'friend'],
    url: 'https://i.giphy.com/26Ff941gYwO6x142Y.gif',
  ),

  // Happy
  GifItem(
    id: 'groovy_dance',
    title: 'Groovy Dance',
    category: 'Happy',
    tags: ['dance', 'groovy', 'happy', 'joy', 'vibe', 'groove'],
    url: 'https://i.giphy.com/3o6Zt6KHxJTbXCnSvu.gif',
  ),
  GifItem(
    id: 'happy_sway',
    title: 'Happy Sway',
    category: 'Happy',
    tags: ['sway', 'happy', 'smile', 'joy', 'cute', 'cheerful'],
    url: 'https://i.giphy.com/l41lI4bCh3LUV9OXS.gif',
  ),

  // Funny
  GifItem(
    id: 'laughing_tears',
    title: 'Laughing Tears',
    category: 'Funny',
    tags: ['laugh', 'lol', 'rofl', 'haha', 'funny', 'tears', 'joke'],
    url: 'https://i.giphy.com/10JhviFuU2gWD6.gif',
  ),
  GifItem(
    id: 'giggle_lol',
    title: 'Giggle LOL',
    category: 'Funny',
    tags: ['giggle', 'lol', 'snicker', 'haha', 'funny'],
    url: 'https://i.giphy.com/bC9czlgCMtw4cj8RgH.gif',
  ),
  GifItem(
    id: 'silly_dance',
    title: 'Silly Dance',
    category: 'Funny',
    tags: ['silly', 'funny', 'dance', 'weird', 'lol'],
    url: 'https://i.giphy.com/26tP4145z3h0V8oc8.gif',
  ),
  GifItem(
    id: 'rolling_laugh',
    title: 'Rolling Laugh',
    category: 'Funny',
    tags: ['laugh', 'rolling', 'funny', 'hilarious', 'joke'],
    url: 'https://i.giphy.com/l0HlBO7ey56F288XY.gif',
  ),

  // Celebration
  GifItem(
    id: 'party_horns',
    title: 'Party Horns',
    category: 'Celebration',
    tags: ['party', 'horns', 'celebrate', 'birthday', 'yay'],
    url: 'https://i.giphy.com/26u4cqiYI30juCOGY.gif',
  ),
  GifItem(
    id: 'firework_spark',
    title: 'Firework Spark',
    category: 'Celebration',
    tags: ['fireworks', 'sparkler', 'celebrate', 'new year', 'party'],
    url: 'https://i.giphy.com/3o7TKDkDbIDJieKbVm.gif',
  ),

  // Cute
  GifItem(
    id: 'cute_cat_wiggle',
    title: 'Cute Cat Wiggle',
    category: 'Cute',
    tags: ['cat', 'wiggle', 'cute', 'kitten', 'paws', 'kitty'],
    url: 'https://i.giphy.com/JIX9t2j0ZTN9S.gif',
  ),
  GifItem(
    id: 'cute_dog_smile',
    title: 'Cute Dog Smile',
    category: 'Cute',
    tags: ['dog', 'puppy', 'smile', 'cute', 'doggo', 'happy'],
    url: 'https://i.giphy.com/BzyTuYCmvSORqs1ABM.gif',
  ),
  GifItem(
    id: 'puppy_eyes',
    title: 'Puppy Eyes',
    category: 'Cute',
    tags: ['puppy', 'eyes', 'cute', 'please', 'sweet', 'dog'],
    url: 'https://i.giphy.com/MDJ9IbxxvDUQM.gif',
  ),
  GifItem(
    id: 'fluffy_kitten',
    title: 'Fluffy Kitten',
    category: 'Cute',
    tags: ['kitten', 'cat', 'fluffy', 'cute', 'adorable', 'meow'],
    url: 'https://i.giphy.com/vFKqnCdLPNOKc.gif',
  ),
];

Future<void> showGifPickerSheet(
  BuildContext context, {
  required ValueChanged<String> onSelectGif,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _GifPickerSheetWidget(onSelectGif: onSelectGif),
  );
}

class _GifPickerSheetWidget extends StatefulWidget {
  final ValueChanged<String> onSelectGif;
  const _GifPickerSheetWidget({required this.onSelectGif});

  @override
  State<_GifPickerSheetWidget> createState() => _GifPickerSheetWidgetState();
}

class _GifPickerSheetWidgetState extends State<_GifPickerSheetWidget> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedCategory = 'All';
  String _searchQuery = '';

  static const List<String> _categories = [
    'All',
    'Trending',
    'Reactions',
    'Love',
    'Happy',
    'Funny',
    'Celebration',
    'Cute',
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<GifItem> get _filteredGifs {
    return _kCuratedGifs.where((item) {
      if (_selectedCategory != 'All' && item.category != _selectedCategory) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchTitle = item.title.toLowerCase().contains(q);
        final matchCategory = item.category.toLowerCase().contains(q);
        final matchTags = item.tags.any((t) => t.toLowerCase().contains(q));
        if (!matchTitle && !matchCategory && !matchTags) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final isDark = context.isDark;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      height: (screenHeight * 0.65) + bottomInset,
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1A2B) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            const SizedBox(height: 10),
            // Drag handle pill
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF3E3A52) : const Color(0xFFD1D5DB),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Header title row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Text(
                    'Send GIF',
                    style: TextStyle(
                      color: isDark ? vox.ink : const Color(0xFF1E1E1E),
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: Icon(
                      Icons.close_rounded,
                      color: isDark ? vox.muted : const Color(0xFF8E8E93),
                      size: 22,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Search bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF282338) : const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(21),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.search_rounded,
                      color: isDark ? vox.muted : const Color(0xFF9CA3AF),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        textAlignVertical: TextAlignVertical.center,
                        onChanged: (val) {
                          setState(() {
                            _searchQuery = val.trim();
                          });
                        },
                        style: TextStyle(
                          color: isDark ? vox.ink : const Color(0xFF1E1E1E),
                          fontSize: 14,
                          fontFamily: 'Roboto',
                        ),
                        decoration: InputDecoration(
                          hintText: 'Search GIFs...',
                          hintStyle: TextStyle(
                            color: isDark ? vox.muted : const Color(0xFF9CA3AF),
                            fontSize: 14,
                            fontFamily: 'Roboto',
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          filled: false,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                    if (_searchQuery.isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          _searchCtrl.clear();
                          setState(() => _searchQuery = '');
                        },
                        child: Icon(
                          Icons.cancel_rounded,
                          color: isDark ? vox.muted : const Color(0xFF9CA3AF),
                          size: 18,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Categories horizontal list
            SizedBox(
              height: 34,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                scrollDirection: Axis.horizontal,
                itemCount: _categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final cat = _categories[idx];
                  final isSel = cat == _selectedCategory;
                  return TapBounce(
                    onTap: () => setState(() => _selectedCategory = cat),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: isSel
                            ? const Color(0xFFFA22CC)
                            : (isDark ? const Color(0xFF282338) : const Color(0xFFF3F4F6)),
                        borderRadius: BorderRadius.circular(17),
                      ),
                      child: Center(
                        child: Text(
                          cat,
                          style: TextStyle(
                            color: isSel
                                ? Colors.white
                                : (isDark ? vox.ink : const Color(0xFF4B5563)),
                            fontSize: 12.5,
                            fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),

            // Grid of GIFs
            Expanded(
              child: _filteredGifs.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.sentiment_dissatisfied_rounded,
                            size: 44,
                            color: isDark ? vox.muted : const Color(0xFF9CA3AF),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'No GIFs found for "$_searchQuery"',
                            style: TextStyle(
                              color: isDark ? vox.muted : const Color(0xFF6B7280),
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                      itemCount: _filteredGifs.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 1.35,
                      ),
                      itemBuilder: (ctx, i) {
                        final item = _filteredGifs[i];
                        return TapBounce(
                          onTap: () {
                            Navigator.of(context).pop();
                            widget.onSelectGif(item.url);
                          },
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              color: isDark
                                  ? const Color(0xFF282338)
                                  : const Color(0xFFF3F4F6),
                              child: CachedNetworkImage(
                                imageUrl: item.url,
                                fit: BoxFit.cover,
                                placeholder: (_, _) => const Center(
                                  child: CupertinoActivityIndicator(),
                                ),
                                errorWidget: (_, _, _) => const Center(
                                  child: Icon(
                                    Icons.broken_image_rounded,
                                    color: Colors.grey,
                                    size: 28,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
