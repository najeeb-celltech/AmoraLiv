import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amoraliv_widgets.dart';
import 'auth_page_shell.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'auth_providers.dart';

class InterestData {
  final String label;
  final IconData icon;
  final Color activeBgColor;
  final Color activeContentColor;

  InterestData({
    required this.label,
    required this.icon,
    required this.activeBgColor,
    required this.activeContentColor,
  });
}

class ProfileStep2Screen extends ConsumerStatefulWidget {
  final VoidCallback onBack;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  const ProfileStep2Screen({
    super.key,
    required this.onBack,
    required this.onNext,
    required this.onSkip,
  });

  @override
  ConsumerState<ProfileStep2Screen> createState() => _ProfileStep2ScreenState();
}

class _ProfileStep2ScreenState extends ConsumerState<ProfileStep2Screen> {
  void _persistAndNext(VoidCallback next) {
    final draft = ref.read(profileDraftProvider);
    draft.interests = _selectedIndices.map((i) => _interests[i].label).toList();
    next();
  }
  final Set<int> _selectedIndices = {};

  final List<InterestData> _interests = [
    InterestData(
      label: 'Music',
      icon: Icons.music_note,
      activeBgColor: Color(0xFFFDE7F9), // Pink active background
      activeContentColor: Color(0xFFFA22CC), // Pink/Magenta active icon/text
    ),
    InterestData(
      label: 'Travel',
      icon: Icons.flight,
      activeBgColor: Color(0xFFE8F3FC), // Cyan active background
      activeContentColor: Color(0xFF0284C7), // Cyan active icon/text
    ),
    InterestData(
      label: 'Food',
      icon: Icons.lunch_dining,
      activeBgColor: Color(0xFFE8F3FC),
      activeContentColor: Color(0xFF0284C7),
    ),
    InterestData(
      label: 'Movie',
      icon: Icons.movie_outlined,
      activeBgColor: Color(0xFFE8F3FC),
      activeContentColor: Color(0xFF0284C7),
    ),
    InterestData(
      label: 'Fitness',
      icon: Icons.self_improvement,
      activeBgColor: Color(0xFFFDE7F9),
      activeContentColor: Color(0xFFFA22CC),
    ),
    InterestData(
      label: 'Gaming',
      icon: Icons.sports_esports_outlined,
      activeBgColor: Color(0xFFE8F3FC),
      activeContentColor: Color(0xFF0284C7),
    ),
    InterestData(
      label: 'Art',
      icon: Icons.palette_outlined,
      activeBgColor: Color(0xFFFDE7F9),
      activeContentColor: Color(0xFFFA22CC),
    ),
    InterestData(
      label: 'Reading',
      icon: Icons.menu_book_outlined,
      activeBgColor: Color(0xFFE8F3FC),
      activeContentColor: Color(0xFF0284C7),
    ),
    InterestData(
      label: 'Photography',
      icon: Icons.camera_alt_outlined,
      activeBgColor: Color(0xFFE8F3FC),
      activeContentColor: Color(0xFF0284C7),
    ),
  ];

  Widget _buildStepHeader() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            AmoraLivBackButton(
              onPressed: widget.onBack,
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
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Color(0xFFFA22CC),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '2/3',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 16),
        // Segmented Progress Bar
        Row(
          children: List.generate(3, (index) {
            final isFilled = index < 2;
            return Expanded(
              child: Container(
                margin: EdgeInsets.only(right: index < 2 ? 8.0 : 0.0),
                height: 5,
                decoration: BoxDecoration(
                  color: isFilled ? Color(0xFFFA22CC) : context.amoraliv.border,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildInterestItem(int index) {
    final interest = _interests[index];
    final isSelected = _selectedIndices.contains(index);

    return GestureDetector(
      onTap: () {
        setState(() {
          if (isSelected) {
            _selectedIndices.remove(index);
          } else {
            _selectedIndices.add(index);
          }
        });
      },
      child: AnimatedContainer(
        duration: Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: isSelected ? interest.activeBgColor : context.amoraliv.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? interest.activeContentColor.withValues(alpha: 0.5) : context.amoraliv.border,
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: context.amoraliv.ink.withValues(alpha: isSelected ? 0.04 : 0.01),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? Colors.white : context.amoraliv.inputFill,
              ),
              child: Icon(
                interest.icon,
                color: isSelected ? interest.activeContentColor : Color(0xFFFA22CC),
                size: 28,
              ),
            ),
            SizedBox(height: 8),
            Text(
              interest.label,
              style: TextStyle(
                color: isSelected ? interest.activeContentColor : context.amoraliv.subtle,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(height: 24),
                        Text(
                          'Interest Categories',
                          style: TextStyle(
                            color: context.amoraliv.ink,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Select your interests to personalize your experience and discover people who share your passions.',
                          style: TextStyle(
                            color: context.amoraliv.subtle,
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            height: 1.4,
                          ),
                        ),
                        SizedBox(height: 20),
                        
                        // Select interests alert bar
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: Color(0xFFE8F3FC),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                  Icons.check_circle,
                                color: Color(0xFF0284C7),
                                size: 20,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _selectedIndices.length >= 3 
                                      ? 'Success: Selected ${_selectedIndices.length} Interests!'
                                      : 'Select At Least 3 Interests',
                                  style: TextStyle(
                                    color: Color(0xFF0369A1),
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 24),
                        
                        GridView.builder(
                          shrinkWrap: true,
                          physics: NeverScrollableScrollPhysics(),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.82,
                          ),
                          itemCount: _interests.length,
                          itemBuilder: (context, index) => _buildInterestItem(index),
                        ),
                        SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
                
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: EdgeInsets.only(left: 24.0, right: 24.0, bottom: 20.0),
                    child: Row(
                      children: [
                        Container(
                          width: 104,
                          height: 56,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: context.amoraliv.border,
                              width: 1.5,
                            ),
                          ),
                          child: ElevatedButton(
                            onPressed: () => _persistAndNext(widget.onSkip),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              foregroundColor: context.amoraliv.ink,
                              elevation: 0,
                              shadowColor: Colors.transparent,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(28),
                              ),
                            ),
                            child: Text(
                              'skip',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 16),
                        
                        Expanded(
                          child: Container(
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
                              onPressed: _selectedIndices.length >= 3 ? () => _persistAndNext(widget.onNext) : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(28),
                                ),
                              ),
                              child: Text(
                                'Complete & Continue',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                ),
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
        ],
      ),
    );
  }
}
