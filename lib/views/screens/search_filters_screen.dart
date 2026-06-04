import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class FilterOptions {
  String searchQuery;
  String category;
  String sortBy;
  String lastVisit;

  FilterOptions({
    this.searchQuery = '',
    this.category = 'All',
    this.sortBy = 'Name (A-Z)',
    this.lastVisit = 'Any time',
  });
}

class SearchFiltersScreen extends StatefulWidget {
  final FilterOptions initialFilters;
  const SearchFiltersScreen({super.key, required this.initialFilters});

  @override
  State<SearchFiltersScreen> createState() => _SearchFiltersScreenState();
}

class _SearchFiltersScreenState extends State<SearchFiltersScreen> {
  late TextEditingController _searchController;
  late String _selectedCategory;
  late String _selectedSort;
  late String _selectedVisit;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialFilters.searchQuery);
    _selectedCategory = widget.initialFilters.category;
    _selectedSort = widget.initialFilters.sortBy;
    _selectedVisit = widget.initialFilters.lastVisit;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Color(0xFF0F172A)),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Search & Filters',
          style: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        centerTitle: true,
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                _searchController.clear();
                _selectedCategory = 'All';
                _selectedSort = 'Name (A-Z)';
                _selectedVisit = 'Any time';
              });
            },
            child: Text(
              'Clear All',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF4051B5),
              ),
            ),
          ),
        ],
        shape: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSearchBar(),
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSectionTitle('Filter By'),
                      const SizedBox(height: 24),
                      _buildLabel('Category'),
                      const SizedBox(height: 8),
                      _buildTagsRow(),
                      const SizedBox(height: 24),
                      _buildVisitDropdown(),
                      const SizedBox(height: 32),
                      _buildSectionTitle('Sort By'),
                      const SizedBox(height: 12),
                      _buildSortOption(
                        label: 'Name (A-Z)',
                        icon: Icons.sort_by_alpha,
                      ),
                      const SizedBox(height: 8),
                      _buildSortOption(
                        label: 'Last Visit (Newest)',
                        icon: Icons.access_time,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: _buildApplyButton(),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFF4051B5), width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(13),
              offset: const Offset(0, 1),
              blurRadius: 2,
            ),
          ],
        ),
        child: TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'Search by name or phone...',
            hintStyle: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontSize: 16),
            prefixIcon: const Icon(Icons.search, color: Color(0xFF4051B5), size: 18),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 16),
          ),
          style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.inter(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );
  }

  Widget _buildLabel(String label) {
    return Text(
      label,
      style: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: Theme.of(context).colorScheme.onSurface.withAlpha(200),
      ),
    );
  }

  Widget _buildVisitDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Last Visit'),
        const SizedBox(height: 8),
        Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedVisit,
              isExpanded: true,
              icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF94A3B8)),
              onChanged: (String? newValue) {
                if (newValue != null) {
                  setState(() => _selectedVisit = newValue);
                }
              },
              items: <String>['Any time', 'Today', 'This Week', 'This Month']
                  .map<DropdownMenuItem<String>>((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(value, style: GoogleFonts.inter(fontSize: 16, color: Theme.of(context).colorScheme.onSurface)),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTagsRow() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _buildTagChip('All'),
        _buildTagChip('Customer'),
        _buildTagChip('Banker'),
        _buildTagChip('Partner'),
      ],
    );
  }

  Widget _buildTagChip(String label) {
    bool isSelected = _selectedCategory == label;
    return GestureDetector(
      onTap: () => setState(() => _selectedCategory = label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 9),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF4051B5).withAlpha(26) : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(9999),
          border: Border.all(
            color: isSelected ? const Color(0xFF4051B5) : Theme.of(context).dividerColor,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? const Color(0xFF4051B5) : Theme.of(context).colorScheme.onSurface.withAlpha(180),
          ),
        ),
      ),
    );
  }

  Widget _buildSortOption({required String label, required IconData icon}) {
    bool isSelected = _selectedSort == label;
    return GestureDetector(
      onTap: () => setState(() => _selectedSort = label),
      child: Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Theme.of(context).dividerColor),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, color: const Color(0xFF4051B5), size: 20),
                const SizedBox(width: 12),
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? const Color(0xFF4051B5) : const Color(0x4D4051B5),
                  width: isSelected ? 6 : 1,
                ),
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildApplyButton() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor.withAlpha(204),
        border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: SafeArea(
        child: GestureDetector(
          onTap: () {
            final result = FilterOptions(
              searchQuery: _searchController.text,
              category: _selectedCategory,
              sortBy: _selectedSort,
              lastVisit: _selectedVisit,
            );
            Navigator.of(context).pop(result);
          },
          child: Container(
            width: double.infinity,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFF4051B5),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(26),
                  offset: const Offset(0, 10),
                  blurRadius: 15,
                  spreadRadius: -3,
                ),
              ],
            ),
            child: Center(
              child: Text(
                'Apply Filters',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
