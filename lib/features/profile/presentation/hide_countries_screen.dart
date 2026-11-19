import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_theme.dart';

import '../../../../core/constants/countries.dart';

class HideCountriesScreen extends StatefulWidget {
  const HideCountriesScreen({super.key});

  @override
  State<HideCountriesScreen> createState() => _HideCountriesScreenState();
}

class _HideCountriesScreenState extends State<HideCountriesScreen> {
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _selectedCountries = {};

  final List<Map<String, String>> _allCountries = AppCountries.all;

  List<Map<String, String>> _filteredCountries = [];

  @override
  void initState() {
    super.initState();
    _filteredCountries = _allCountries;
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredCountries = _allCountries.where((country) {
        return country['name']!.toLowerCase().contains(query);
      }).toList();
    });
  }

  void _toggleCountry(String name) {
    setState(() {
      if (_selectedCountries.contains(name)) {
        _selectedCountries.remove(name);
      } else {
        _selectedCountries.add(name);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.isDark ? Theme.of(context).scaffoldBackgroundColor : Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Color(0xFFFA22CC),
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        centerTitle: false,
        title: Text(
          'Hide Countries',
          style: TextStyle(
            color: Colors.white,
            fontFamily: 'Roboto',
            fontSize: 20,
            fontWeight: FontWeight.w500,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.info_outline_rounded, color: Colors.white),
            onPressed: () {},
          ),
          SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: EdgeInsets.all(16.0),
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: context.isDark ? Color(0xFF2C2C2E) : Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: context.isDark ? Color(0xFF3A3A3C) : Color(0xFFE5E7EB)),
              ),
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Icon(Icons.search, color: Color(0xFF9CA3AF), size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      textAlignVertical: TextAlignVertical.center,
                      style: TextStyle(
                        fontSize: 16,
                        fontFamily: 'Roboto',
                        color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search',
                        hintStyle: TextStyle(
                          color: Color(0xFF9CA3AF),
                          fontFamily: 'Roboto',
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        filled: false,
                        contentPadding: EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          // Country List
          Expanded(
            child: ListView.builder(
              itemCount: _filteredCountries.length,
              itemBuilder: (context, index) {
                final country = _filteredCountries[index];
                final isSelected = _selectedCountries.contains(country['name']);
                
                return InkWell(
                  onTap: () => _toggleCountry(country['name']!),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    child: Row(
                      children: [
                        // Radio / Check box
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSelected ? Color(0xFFFA22CC) : Color(0xFFD1D5DB),
                              width: 2,
                            ),
                          ),
                          child: isSelected
                              ? Center(
                                  child: Icon(Icons.check, size: 16, color: Color(0xFFFA22CC)),
                                )
                              : null,
                        ),
                        SizedBox(width: 16),
                        
                        // Flag
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: context.isDark ? Color(0xFF2C2C2E) : Colors.grey.shade100,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            country['flag']!,
                            style: TextStyle(fontSize: 20),
                          ),
                        ),
                        SizedBox(width: 16),
                        
                        // Country Name
                        Expanded(
                          child: Text(
                            country['name']!,
                            style: TextStyle(
                              fontSize: 16,
                              fontFamily: 'Roboto',
                              color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          
          if (_selectedCountries.isNotEmpty)
            // Bottom Sticky Section
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: context.isDark ? Color(0xFF1C1A2A) : Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 10,
                    offset: Offset(0, -2),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${_selectedCountries.length} countr${_selectedCountries.length > 1 ? 'ies' : 'y'} selected',
                    style: TextStyle(
                      color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Roboto',
                      fontSize: 16,
                    ),
                  ),
                  SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    height: 52,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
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
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(26),
                        ),
                      ),
                      child: Text(
                        'Apply',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Roboto',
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
