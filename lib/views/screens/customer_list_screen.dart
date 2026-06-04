import 'package:ushika/views/screens/add_customer_screen.dart';
import 'package:ushika/views/screens/backup_screen.dart';
import 'package:ushika/views/screens/customer_details_screen.dart';
import 'package:ushika/views/screens/dashboard_screen.dart';
import 'package:ushika/views/screens/map_view_screen.dart';
import 'package:ushika/views/screens/search_filters_screen.dart';
import 'package:ushika/views/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';
import '../../models/customer.dart';
import '../../services/database_helper.dart';
import '../../utils/share_helper.dart';
import '../widgets/custom_bottom_nav.dart';
import '../../services/firestore_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CustomerListScreen extends StatefulWidget {
  const CustomerListScreen({super.key});

  @override
  State<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends State<CustomerListScreen> {
  List<Customer> _allCustomers = [];
  List<Customer> _filteredCustomers = [];
  bool _isLoading = true;
  bool _isAdmin = false;
  final TextEditingController _searchController = TextEditingController();
  FilterOptions _currentFilters = FilterOptions();

  @override
  void initState() {
    super.initState();
    _loadRoleAndCustomers();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadRoleAndCustomers() async {
    final prefs = await SharedPreferences.getInstance();
    _isAdmin = (prefs.getString('user_role') ?? 'staff') == 'admin';
    await _loadCustomers();
  }

  Future<void> _loadCustomers() async {
    setState(() => _isLoading = true);
    try {
      final customers = _isAdmin
          ? await FirestoreService.getAllCustomers()
          : await FirestoreService.getMyCustomers();
      setState(() {
        _allCustomers = customers;
        _applyFilters();
        _isLoading = false;
      });
    } catch (e) {
      // Firestore unavailable – fall back to local SQLite
      final customers = await DatabaseHelper().getCustomers();
      setState(() {
        _allCustomers = customers;
        _applyFilters();
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged() {
    _currentFilters.searchQuery = _searchController.text;
    _applyFilters();
  }

  void _applyFilters() {
    setState(() {
      _filteredCustomers = _allCustomers.where((customer) {
        // Search query filter
        bool matchesQuery = true;
        if (_currentFilters.searchQuery.isNotEmpty) {
          String query = _currentFilters.searchQuery.toLowerCase();
          matchesQuery = customer.name.toLowerCase().contains(query) ||
              customer.phone.toLowerCase().contains(query) ||
              customer.email.toLowerCase().contains(query) ||
              customer.address.toLowerCase().contains(query);
        }

        // Category filter
        bool matchesCategory = true;
        if (_currentFilters.category != 'All') {
          matchesCategory = customer.category == _currentFilters.category;
        }

        // Last Visit filter
        bool matchesVisit = true;
        if (_currentFilters.lastVisit != 'Any time') {
          try {
            final visitDate = DateTime.parse(customer.lastVisit);
            final now = DateTime.now();
            if (_currentFilters.lastVisit == 'Today') {
              matchesVisit = visitDate.year == now.year && visitDate.month == now.month && visitDate.day == now.day;
            } else if (_currentFilters.lastVisit == 'This Week') {
              matchesVisit = now.difference(visitDate).inDays <= 7;
            } else if (_currentFilters.lastVisit == 'This Month') {
              matchesVisit = visitDate.year == now.year && visitDate.month == now.month;
            }
          } catch (e) {
            matchesVisit = false;
          }
        }

        return matchesQuery && matchesCategory && matchesVisit;
      }).toList();

      // Sort
      if (_currentFilters.sortBy == 'Name (A-Z)') {
        _filteredCustomers.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      } else if (_currentFilters.sortBy == 'Last Visit (Newest)') {
        _filteredCustomers.sort((a, b) => b.lastVisit.compareTo(a.lastVisit));
      }
    });
  }

  Future<void> _makeCall(String phone) async {
    final Uri launchUri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    }
  }

  Future<void> _sendWhatsApp(String phone) async {
    // Remove non-numeric characters
    String cleanPhone = phone.replaceAll(RegExp(r'\D'), '');
    
    // Try universal wa.me link first (Primary)
    final Uri waMeUri = Uri.parse("https://wa.me/$cleanPhone");
    
    // Fallback direct intent scheme (Often more reliable on some Android versions)
    final Uri directUri = Uri.parse("whatsapp://send?phone=$cleanPhone");

    try {
      if (await canLaunchUrl(waMeUri)) {
        await launchUrl(waMeUri, mode: LaunchMode.externalApplication);
      } else if (await canLaunchUrl(directUri)) {
        await launchUrl(directUri);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not launch WhatsApp. Is it installed?')),
          );
        }
      }
    } catch (e) {
      debugPrint('Error launching WhatsApp: $e');
      // If wa.me fails because of the browser/intent issue, try the direct scheme
      if (await canLaunchUrl(directUri)) {
        await launchUrl(directUri);
      }
    }
  }


  String _formatDate(String isoString) {
    try {
      final dateTime = DateTime.parse(isoString);
      final now = DateTime.now();
      final difference = now.difference(dateTime);
      
      if (difference.inDays == 0) return 'Today';
      if (difference.inDays == 1) return 'Yesterday';
      if (difference.inDays < 7) return '${difference.inDays} days ago';
      return DateFormat('MMM dd, yyyy').format(dateTime);
    } catch (e) {
      return 'Never';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: CustomBottomNav(
        currentIndex: 1,
        onTap: (index) {
          if (index == 1) return;
          Widget screen;
          switch (index) {
            case 0: screen = const DashboardScreen(); break;
            case 2: screen = const MapViewScreen(); break;
            case 3: screen = const BackupScreen(); break;
            case 4: screen = const SettingsScreen(); break;
            default: return;
          }
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (context) => screen),
          );
        },
      ),
      body: SafeArea(
        child: Stack(
          children: [
            CustomScrollView(
              slivers: [
                _buildHeader(context),
                if (_isLoading)
                  const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))
                else if (_filteredCustomers.isEmpty)
                  SliverFillRemaining(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.people_outline, size: 64, color: Color(0xFF94A3B8)),
                          const SizedBox(height: 16),
                          Text(
                            'No customers found',
                            style: GoogleFonts.inter(fontSize: 16, color: const Color(0xFF64748B)),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final customer = _filteredCustomers[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: _buildCustomerCard(context: context, customer: customer),
                          );
                        },
                        childCount: _filteredCustomers.length,
                      ),
                    ),
                  ),
              ],
            ),
            Positioned(right: 16, bottom: 20, child: _buildFAB(context)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return SliverToBoxAdapter(
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor.withAlpha(204),
          border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Customers',
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: Stack(
                        children: [
                          const Icon(Icons.filter_list, color: Color(0xFF0F172A)),
                          if (_currentFilters.category != 'All' || _currentFilters.lastVisit != 'Any time')
                            Positioned(
                              right: 0,
                              top: 0,
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF4051B5),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                        ],
                      ),
                      onPressed: () async {
                        final result = await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => SearchFiltersScreen(initialFilters: _currentFilters),
                          ),
                        );
                        if (result is FilterOptions) {
                          setState(() {
                            _currentFilters = result;
                            _searchController.text = _currentFilters.searchQuery;
                          });
                          _applyFilters();
                        }
                      },
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search customers...',
                      hintStyle: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontSize: 14),
                      prefixIcon: const Icon(Icons.search, color: Color(0xFF94A3B8), size: 20),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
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

  Widget _buildCustomerCard({
    required BuildContext context,
    required Customer customer,
  }) {
    Color statusColor;
    Color statusBg;
    
    switch (customer.category.toLowerCase()) {
      case 'customer':
        statusColor = const Color(0xFF15803D);
        statusBg = const Color(0xFFDCFCE7);
        break;
      case 'banker':
        statusColor = const Color(0xFFB45309);
        statusBg = const Color(0xFFFEF3C7);
        break;
      case 'partner':
        statusColor = const Color(0xFF4051B5);
        statusBg = const Color(0xFF4051B5).withAlpha(26);
        break;
      default:
        statusColor = const Color(0xFF64748B);
        statusBg = const Color(0xFFF1F5F9);
    }

    return GestureDetector(
      onTap: () async {
        final result = await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => CustomerDetailsScreen(customer: customer),
          ),
        );
        if (result == true) _loadCustomers();
      },
      child: Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Theme.of(context).dividerColor.withAlpha(50)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            offset: Offset(0, 1),
            blurRadius: 2,
          ),
        ],
      ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              child: Container(
                height: 120, // Reduced height for better list density
                width: double.infinity,
                color: const Color(0xFFE2E8F0),
                child: Center(
                  child: Icon(
                    customer.category == 'Banker' ? Icons.account_balance : Icons.person,
                    size: 48,
                    color: const Color(0xFF94A3B8),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              customer.name,
                              style: GoogleFonts.inter(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            Text(
                              customer.address,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Last visit: ${_formatDate(customer.lastVisit)}',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: const Color(0xFF94A3B8),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          customer.category.toUpperCase(),
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: statusColor,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => _makeCall(customer.phone),
                          child: _buildActionButton(
                            label: 'Call',
                            icon: Icons.phone_outlined,
                            color: const Color(0xFF4051B5),
                            bgColor: const Color(0xFF4051B5).withAlpha(26),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: InkWell(
                          onTap: () => _sendWhatsApp(customer.phone),
                          child: _buildActionButton(
                            label: 'WhatsApp',
                            iconWidget: Image.asset('assets/icons/wp.png', width: 14, height: 14),
                            color: const Color(0xFF334155),
                            bgColor: const Color(0xFFF1F5F9),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => MapViewScreen(initialCustomer: customer),
                            ),
                          );
                        },
                        child: _buildIconActionButton(Icons.map_outlined),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => ShareHelper.showShareDialog(context, customer),
                        child: _buildIconActionButton(Icons.share_outlined),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required String label,
    Widget? iconWidget,
    IconData? icon,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (iconWidget != null) iconWidget else if (icon != null) Icon(icon, size: 14, color: color),
          const SizedBox(width: 8),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIconActionButton(IconData icon) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(icon, size: 18, color: const Color(0xFF334155)),
    );
  }

  Widget _buildFAB(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final result = await Navigator.of(context).push(
          MaterialPageRoute(builder: (context) => const AddCustomerScreen()),
        );
        if (result == true) _loadCustomers();
      },
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: const Color(0xFF4051B5),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(26),
              offset: const Offset(0, 4),
              blurRadius: 6,
              spreadRadius: -4,
            ),
          ],
        ),
        child: const Icon(Icons.add, color: Colors.white, size: 24),
      ),
    );
  }


}
