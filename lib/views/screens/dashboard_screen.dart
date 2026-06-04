import 'package:ushika/views/screens/backup_screen.dart';
import 'package:ushika/views/screens/customer_list_screen.dart';
import 'package:ushika/views/screens/map_view_screen.dart';
import 'package:ushika/views/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'add_customer_screen.dart';
import '../../services/database_helper.dart';
import '../../services/backup_service.dart';
import '../widgets/custom_bottom_nav.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _customerCount = 0;
  bool _isLoading = true;
  bool _isAdmin = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final role = prefs.getString('user_role') ?? 'admin';
    final customers = await DatabaseHelper().getCustomers();
    if (mounted) {
      setState(() {
        _isAdmin = role == 'admin';
        _customerCount = customers.length;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      bottomNavigationBar: CustomBottomNav(
        currentIndex: 0,
        onTap: (index) {
          if (index == 0) return;
          Widget screen;
          switch (index) {
            case 1: screen = const CustomerListScreen(); break;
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
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildStatusChip(),
                    const SizedBox(height: 24),
                    _buildSectionTitle('QUICK STATISTICS'),
                    const SizedBox(height: 12),
                    _buildStatsGrid(),
                    const SizedBox(height: 24),
                    _buildSectionTitle('QUICK ACTIONS'),
                    const SizedBox(height: 12),
                    _buildActionsGrid(context),
                    const SizedBox(height: 24),
                    _buildRecentActivitiesHeader(context),
                    const SizedBox(height: 12),
                    _buildRecentActivitiesList(),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor.withAlpha(204),
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Theme.of(context).cardColor,
              border: Border.all(color: Theme.of(context).dividerColor),
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/icons/ushika-app-icon.png',
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isAdmin ? 'System Administrator' : 'User',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: const Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  _isAdmin ? 'Welcome, Admin' : 'Welcome, User',
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFF4051B5).withAlpha(26),
        borderRadius: BorderRadius.circular(9999),
        border: Border.all(color: const Color(0xFF4051B5).withAlpha(51)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.storage, size: 10.5, color: Color(0xFF4051B5)),
          const SizedBox(width: 8),
          Text(
            'Offline Ready (SQLite)',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF4051B5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.bold,
        color: Theme.of(context).colorScheme.onSurface.withAlpha(160),
        letterSpacing: 0.7,
      ),
    );
  }

  Widget _buildStatsGrid() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Total Customers',
                _isLoading ? '...' : _customerCount.toString(),
                suffix: Row(
                  children: [
                    const Icon(Icons.people_outline, size: 12, color: Color(0xFF4051B5)),
                    const SizedBox(width: 4),
                    Text(
                      'Registered',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF4051B5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard('Today Visits', '0', progress: 0.0),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Pending Followups',
                '0',
                subtitle: 'No pending tasks',
                titleColor: const Color(0xFF4051B5),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                'Sync Status',
                'Local',
                suffix: Row(
                  children: [
                    const Icon(Icons.check_circle_outline, size: 10, color: Color(0xFF22C55E)),
                    const SizedBox(width: 4),
                    Text(
                      'Up to date',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF22C55E),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String title,
    String value, {
    Widget? suffix,
    double? progress,
    String? subtitle,
    Color? titleColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(17),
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
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Theme.of(context).colorScheme.onSurface.withAlpha(160),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: value.length > 10 ? 18 : 24,
              fontWeight: FontWeight.bold,
              color: titleColor ?? Theme.of(context).colorScheme.onSurface,
            ),
          ),
          if (progress != null) ...[
            const SizedBox(height: 8),
            Container(
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(9999),
              ),
              child: FractionallySizedBox(
                widthFactor: progress,
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF4051B5),
                    borderRadius: BorderRadius.circular(9999),
                  ),
                ),
              ),
            ),
          ],
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: GoogleFonts.inter(
                fontSize: 10,
                color: Theme.of(context).colorScheme.onSurface.withAlpha(120),
              ),
            ),
          ],
          if (suffix != null) ...[const SizedBox(height: 4), suffix],
        ],
      ),
    );
  }

  Widget _buildActionsGrid(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _buildActionButton(
            context,
            'Add Customer',
            Icons.person_add,
            isPrimary: true,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildActionButton(context, 'Map View', Icons.map_outlined),
        ),
        const SizedBox(width: 12),
        if (_isAdmin)
          Expanded(
            child: _buildActionButton(
              context,
              'Export CSV',
              Icons.description_outlined,
            ),
          )
        else
          Expanded(
            child: Opacity(
              opacity: 0.5,
              child: _buildActionButton(
                context,
                'Export CSV',
                Icons.description_outlined,
                isDisabled: true,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildActionButton(
    BuildContext context,
    String label,
    IconData icon, {
    bool isPrimary = false,
    bool isDisabled = false,
  }) {
    return GestureDetector(
      onTap: isDisabled
          ? () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Users do not have permission to export CSV.')),
              );
            }
          : () async {
        if (label == 'Add Customer') {
          final result = await Navigator.of(context).push(
            MaterialPageRoute(builder: (context) => const AddCustomerScreen()),
          );
          if (result == true) _loadData();
        } else if (label == 'Map View') {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (context) => const MapViewScreen()),
          );
        } else if (label == 'Export CSV') {
          try {
            await BackupService().exportToCsv();
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Backup exported successfully!')),
              );
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Export failed: $e')),
              );
            }
          }
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 17),
        decoration: BoxDecoration(
          color: isPrimary ? const Color(0xFF4051B5) : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(24),
          border: isPrimary ? null : Border.all(color: Theme.of(context).dividerColor),
          boxShadow: isPrimary
              ? [
                  BoxShadow(
                    color: const Color(0xFF4051B5).withAlpha(51),
                    offset: const Offset(0, 10),
                    blurRadius: 15,
                    spreadRadius: -3,
                  ),
                ]
              : null,
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isPrimary ? Colors.white : Theme.of(context).colorScheme.onSurface,
              size: 20,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: isPrimary ? Colors.white : Theme.of(context).colorScheme.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentActivitiesHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildSectionTitle('RECENT ACTIVITIES'),
        GestureDetector(
          onTap: () {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (context) => const CustomerListScreen(),
              ),
            );
          },
          child: Text(
            'View All',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF4051B5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRecentActivitiesList() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Center(
          child: Text(
            'No recent activities',
            style: GoogleFonts.inter(
              fontSize: 14,
              color: Theme.of(context).colorScheme.onSurface.withAlpha(120),
            ),
          ),
        ),
      ),
    );
  }


}
