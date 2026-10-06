import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amoraliv_widgets.dart';
import 'auth_page_shell.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'auth_providers.dart';

class ProfileStep3Screen extends ConsumerStatefulWidget {
  final VoidCallback onBack;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  const ProfileStep3Screen({
    super.key,
    required this.onBack,
    required this.onNext,
    required this.onSkip,
  });

  @override
  ConsumerState<ProfileStep3Screen> createState() => _ProfileStep3ScreenState();
}

class _ProfileStep3ScreenState extends ConsumerState<ProfileStep3Screen> {
  void _persistAndNext(VoidCallback next) {
    final draft = ref.read(profileDraftProvider);
    draft.interestedIn = _selectedGenderInterest;
    // Parse "20-25" / "35-40" into ints.
    final startLabel = _ageStops[_ageRangeValues.start.round()];
    final endLabel = _ageStops[_ageRangeValues.end.round()];
    draft.ageMin = int.tryParse(startLabel.split('-').first) ?? 18;
    draft.ageMax = int.tryParse(endLabel.split('-').last) ?? 35;
    // Distance in km at the current end stop
    final distStr = _distanceStops[_distanceRangeValues.end.round()];
    final km = double.tryParse(distStr.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 5;
    draft.distanceKm = distStr.toLowerCase().contains('m') && !distStr.toLowerCase().contains('km')
        ? 1
        : km.round().clamp(1, 500);
    draft.relationshipGoal = _selectedRelationshipGoal;
    next();
  }
  // Section 1: Interested In
  String _selectedGenderInterest = 'Women';

  // Section 2: Age Range
  RangeValues _ageRangeValues = RangeValues(0, 1);
  final List<String> _ageStops = ['20-25', '25-30', '30-35', '35-40', '45-45'];

  // Section 3: Distance
  RangeValues _distanceRangeValues = RangeValues(0, 3);
  final List<String> _distanceStops = ['500 m', '1 km', '2 km', '3 km', '5 km'];
  final List<String> _distanceValues = ['500 m', '1 KM', '2 KM', '3 KM', '5 KM'];

  // Section 4: Relationship Goal
  String _selectedRelationshipGoal = 'Serious Dating';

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
                '3/3',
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
        // Segmented Progress Bar - All 3 parts filled
        Row(
          children: List.generate(3, (index) {
            return Expanded(
              child: Container(
                margin: EdgeInsets.only(right: index < 2 ? 8.0 : 0.0),
                height: 5,
                decoration: BoxDecoration(
                  color: Color(0xFFFA22CC),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildDiscreteSlider({
    required List<String> stops,
    required RangeValues values,
    required ValueChanged<RangeValues> onChanged,
  }) {
    final startIdx = values.start.round();
    final endIdx = values.end.round();

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth;
        final stepWidth = totalWidth / (stops.length - 1);

        return Column(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                // Inactive Track background line
                Container(
                  width: double.infinity,
                  height: 4,
                  color: context.amoraliv.border,
                ),
                
                // Active Track highlight line
                Positioned(
                  left: startIdx * stepWidth,
                  width: (endIdx - startIdx) * stepWidth,
                  child: Container(
                    height: 4,
                    color: Color(0xFFFA22CC),
                  ),
                ),
                
                // Track circular dots background stops
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(stops.length, (idx) {
                    return Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFFFA22CC),
                        border: Border.all(
                          color: Colors.white,
                          width: 2.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: context.amoraliv.ink.withValues(alpha: 0.1),
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                    );
                  }),
                ),

                // Transparent RangeSlider overlay for native touch and drag gestures
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: Colors.transparent,
                    inactiveTrackColor: Colors.transparent,
                    thumbColor: Color(0xFFFA22CC),
                    activeTickMarkColor: Colors.transparent,
                    inactiveTickMarkColor: Colors.transparent,
                    thumbShape: RoundSliderThumbShape(enabledThumbRadius: 10),
                    overlayShape: RoundSliderOverlayShape(overlayRadius: 16),
                  ),
                  child: RangeSlider(
                    values: values,
                    min: 0.0,
                    max: (stops.length - 1).toDouble(),
                    divisions: stops.length - 1,
                    onChanged: onChanged,
                  ),
                ),
              ],
            ),
            SizedBox(height: 8),
            // Text stops row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(stops.length, (idx) {
                final isSelectedPoint = idx == startIdx || idx == endIdx;
                return Text(
                  stops[idx],
                  style: TextStyle(
                    color: isSelectedPoint ? context.amoraliv.ink : context.amoraliv.muted,
                    fontSize: 12,
                    fontWeight: isSelectedPoint ? FontWeight.bold : FontWeight.w500,
                  ),
                  textAlign: idx == 0 
                      ? TextAlign.left 
                      : (idx == stops.length - 1 
                          ? TextAlign.right 
                          : TextAlign.center),
                );
              }),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
// Selected text labels for display
    final String selectedAgeLabel = _ageStops[_ageRangeValues.start.round()];
    final String selectedDistanceLabel = _distanceValues[_distanceRangeValues.end.round()];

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
                          'Set Your Preferences',
                          style: TextStyle(
                            color: context.amoraliv.ink,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 24),

                        // Section 1: Interested In
                        Text(
                          'Interested In',
                          style: TextStyle(
                            color: context.amoraliv.ink,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 12),
                        Row(
                          children: [
                            // Men Card
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedGenderInterest = 'Men';
                                  });
                                },
                                child: Container(
                                  padding: EdgeInsets.symmetric(vertical: 20),
                                  decoration: BoxDecoration(
                                    color: _selectedGenderInterest == 'Men' ? (context.isDark ? AppColors.brandAccent.withValues(alpha: 0.18) : Color(0xFFE8F3FC)) : context.amoraliv.card,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: _selectedGenderInterest == 'Men' ? AppColors.brandAccent : context.amoraliv.border,
                                      width: 1.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: context.amoraliv.ink.withValues(alpha: 0.02),
                                        blurRadius: 10,
                                        offset: Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    children: [
                                      Image.asset(
                                        'assets/images/wlcm1.png',
                                        width: 56,
                                        height: 56,
                                        errorBuilder: (context, error, stackTrace) {
                                          return Icon(Icons.person, size: 56, color: context.amoraliv.muted);
                                        },
                                      ),
                                      SizedBox(height: 12),
                                      Text(
                                        'Men',
                                        style: TextStyle(
                                          color: _selectedGenderInterest == 'Men' ? AppColors.brandAccent : context.amoraliv.muted,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: 16),
                            // Women Card
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedGenderInterest = 'Women';
                                  });
                                },
                                child: Container(
                                  padding: EdgeInsets.symmetric(vertical: 20),
                                  decoration: BoxDecoration(
                                    color: _selectedGenderInterest == 'Women' ? (context.isDark ? Color(0xFFFA22CC).withValues(alpha: 0.18) : Color(0xFFFDE7F9)) : context.amoraliv.card,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: _selectedGenderInterest == 'Women' ? Color(0xFFFA22CC) : context.amoraliv.border,
                                      width: 1.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: context.amoraliv.ink.withValues(alpha: 0.02),
                                        blurRadius: 10,
                                        offset: Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    children: [
                                      Image.asset(
                                        'assets/images/wlcm2.png',
                                        width: 56,
                                        height: 56,
                                        errorBuilder: (context, error, stackTrace) {
                                          return Icon(Icons.person_2, size: 56, color: Color(0xFFFA22CC));
                                        },
                                      ),
                                      SizedBox(height: 12),
                                      Text(
                                        'Women',
                                        style: TextStyle(
                                          color: _selectedGenderInterest == 'Women' ? Color(0xFFFA22CC) : context.amoraliv.muted,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 28),

                        // Section 2: Age Range
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Age Range',
                              style: TextStyle(
                                color: context.amoraliv.ink,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              selectedAgeLabel,
                              style: TextStyle(
                                color: Color(0xFFFA22CC),
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 16),
                        _buildDiscreteSlider(
                          stops: _ageStops,
                          values: _ageRangeValues,
                          onChanged: (val) {
                            setState(() {
                              _ageRangeValues = val;
                            });
                          },
                        ),
                        SizedBox(height: 28),

                        // Section 3: Distance
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Distance',
                              style: TextStyle(
                                color: context.amoraliv.ink,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              selectedDistanceLabel,
                              style: TextStyle(
                                color: Color(0xFFFA22CC),
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 16),
                        _buildDiscreteSlider(
                          stops: _distanceStops,
                          values: _distanceRangeValues,
                          onChanged: (val) {
                            setState(() {
                              _distanceRangeValues = val;
                            });
                          },
                        ),
                        SizedBox(height: 28),

                        // Section 4: Relationship Goal
                        Text(
                          'Relationship Goal',
                          style: TextStyle(
                            color: context.amoraliv.ink,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 12),
                        Row(
                          children: [
                            // Friendship Card
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedRelationshipGoal = 'Friendship';
                                  });
                                },
                                child: Container(
                                  padding: EdgeInsets.symmetric(vertical: 16, horizontal: 4),
                                  decoration: BoxDecoration(
                                    color: _selectedRelationshipGoal == 'Friendship' ? (context.isDark ? Color(0xFFFA22CC).withValues(alpha: 0.18) : Color(0xFFE8F3FC)) : context.amoraliv.card,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: _selectedRelationshipGoal == 'Friendship' ? Color(0xFFFA22CC) : context.amoraliv.border,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Icon(Icons.people_outline, size: 36, color: Color(0xFFFA22CC)),
                                      SizedBox(height: 8),
                                      Text(
                                        'Friendship',
                                        style: TextStyle(
                                          color: context.amoraliv.subtle,
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: 8),
                            // Casual Dating Card
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedRelationshipGoal = 'Casual Dating';
                                  });
                                },
                                child: Container(
                                  padding: EdgeInsets.symmetric(vertical: 16, horizontal: 4),
                                  decoration: BoxDecoration(
                                    color: _selectedRelationshipGoal == 'Casual Dating' ? (context.isDark ? Color(0xFFFA22CC).withValues(alpha: 0.18) : Color(0xFFFDE7F9)) : context.amoraliv.card,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: _selectedRelationshipGoal == 'Casual Dating' ? Color(0xFFFA22CC) : context.amoraliv.border,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Icon(Icons.favorite_border, size: 36, color: Color(0xFFFA22CC)),
                                      SizedBox(height: 8),
                                      Text(
                                        'Casual Dating',
                                        style: TextStyle(
                                          color: context.amoraliv.subtle,
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: 8),
                            // Serious Dating Card
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedRelationshipGoal = 'Serious Dating';
                                  });
                                },
                                child: Container(
                                  padding: EdgeInsets.symmetric(vertical: 16, horizontal: 4),
                                  decoration: BoxDecoration(
                                    color: _selectedRelationshipGoal == 'Serious Dating' ? (context.isDark ? Color(0xFFFA22CC).withValues(alpha: 0.18) : Color(0xFFFDE7F9)) : context.amoraliv.card,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: _selectedRelationshipGoal == 'Serious Dating' ? Color(0xFFFA22CC) : context.amoraliv.border,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Icon(Icons.star_border, size: 36, color: Color(0xFFFA22CC)),
                                      SizedBox(height: 8),
                                      Text(
                                        'Serious Dating',
                                        style: TextStyle(
                                          color: context.amoraliv.subtle,
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),

                // Bottom skip & complete buttons
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: EdgeInsets.only(left: 24.0, right: 24.0, bottom: 20.0),
                    child: Row(
                      children: [
                        // Skip Button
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
                        
                        // Complete Button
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
                              onPressed: () => _persistAndNext(widget.onNext),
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
