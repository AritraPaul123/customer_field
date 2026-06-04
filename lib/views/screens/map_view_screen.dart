import 'package:ushika/views/screens/backup_screen.dart';
import 'package:ushika/views/screens/customer_details_screen.dart';
import 'package:ushika/views/screens/customer_list_screen.dart';
import 'package:ushika/views/screens/dashboard_screen.dart';
import 'package:ushika/views/screens/search_filters_screen.dart';
import 'package:ushika/views/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/customer.dart';
import '../../services/database_helper.dart';
import '../../utils/share_helper.dart';
import '../widgets/custom_bottom_nav.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';

class MapViewScreen extends StatefulWidget {
  final Customer? initialCustomer;
  const MapViewScreen({super.key, this.initialCustomer});

  @override
  State<MapViewScreen> createState() => _MapViewScreenState();
}

class _MapViewScreenState extends State<MapViewScreen> {
  List<Customer> _allCustomers = [];
  List<Customer> _filteredCustomers = [];
  Customer? _selectedCustomer;
  bool _isLoading = true;
  String _activeFilter = 'All';
  FilterOptions _currentFilters = FilterOptions();
  final TextEditingController _searchController = TextEditingController();
  
  GoogleMapController? _mapController;
  final Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};
  final PageController _pageController = PageController(viewportFraction: 0.85);

  @override
  void initState() {
    super.initState();
    _loadCustomers();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCustomers() async {
    final customers = await DatabaseHelper().getCustomers();
    if (mounted) {
      setState(() {
        _allCustomers = customers;
        _applyFilter(_activeFilter);
        
        if (widget.initialCustomer != null) {
          int index = _filteredCustomers.indexWhere((c) => c.id == widget.initialCustomer!.id);
          if (index != -1) {
            _selectedCustomer = _filteredCustomers[index];
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (_pageController.hasClients) {
                _pageController.jumpToPage(index);
              }
            });
          }
        }
        
        _isLoading = false;
      });
    }
  }

  void _applyFilter(String category) {
    _currentFilters.category = category;
    _applyAllFilters();
  }

  void _applyAllFilters() {
    setState(() {
      _filteredCustomers = _allCustomers.where((customer) {
        // Search query filter
        bool matchesQuery = true;
        if (_currentFilters.searchQuery.isNotEmpty) {
          String query = _currentFilters.searchQuery.toLowerCase();
          matchesQuery = customer.name.toLowerCase().contains(query) ||
              customer.phone.toLowerCase().contains(query) ||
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

      _activeFilter = _currentFilters.category;
      
      _polylines.clear();
      if (_filteredCustomers.isNotEmpty) {
        if (_selectedCustomer == null || !_filteredCustomers.contains(_selectedCustomer)) {
          _selectedCustomer = _filteredCustomers.first;
        }
      } else {
        _selectedCustomer = null;
      }
      _createMarkers();
      
      if (_selectedCustomer != null && _mapController != null) {
        _mapController!.animateCamera(
          CameraUpdate.newLatLng(LatLng(_selectedCustomer!.latitude, _selectedCustomer!.longitude)),
        );
      }
    });
  }

  void _createMarkers() {
    _markers.clear();
    for (int i = 0; i < _filteredCustomers.length; i++) {
      final customer = _filteredCustomers[i];
      _markers.add(
        Marker(
          markerId: MarkerId(customer.id?.toString() ?? customer.name),
          position: LatLng(customer.latitude, customer.longitude),
          infoWindow: InfoWindow(
            title: customer.name,
            snippet: customer.category,
          ),
          onTap: () {
            setState(() {
              _selectedCustomer = customer;
            });
            _pageController.animateToPage(
              i,
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeInOut,
            );
            _mapController?.animateCamera(
              CameraUpdate.newLatLng(LatLng(customer.latitude, customer.longitude)),
            );
          },
          icon: BitmapDescriptor.defaultMarkerWithHue(
            customer.category == 'Banker' 
              ? BitmapDescriptor.hueOrange 
              : (customer.category == 'Partner' ? BitmapDescriptor.hueViolet : BitmapDescriptor.hueBlue),
          ),
        ),
      );
    }
  }

  Future<void> _navigateToCustomer(Customer customer) async {
    setState(() => _isLoading = true);
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever) {
        throw 'Location permissions are permanently denied.';
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final LatLng start = LatLng(position.latitude, position.longitude);
      final LatLng destination = LatLng(customer.latitude, customer.longitude);

      setState(() {
        _polylines.clear();
        _polylines.add(
          Polyline(
            polylineId: const PolylineId('route'),
            points: [start, destination],
            color: const Color(0xFF4051B5),
            width: 5,
            jointType: JointType.round,
            startCap: Cap.roundCap,
            endCap: Cap.roundCap,
          ),
        );

        _markers.add(
          Marker(
            markerId: const MarkerId('current_pos'),
            position: start,
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
            infoWindow: const InfoWindow(title: 'Your Location'),
          ),
        );
      });

      LatLngBounds bounds;
      if (start.latitude > destination.latitude && start.longitude > destination.longitude) {
        bounds = LatLngBounds(southwest: destination, northeast: start);
      } else if (start.longitude > destination.longitude) {
        bounds = LatLngBounds(
          southwest: LatLng(start.latitude, destination.longitude),
          northeast: LatLng(destination.latitude, start.longitude),
        );
      } else if (start.latitude > destination.latitude) {
        bounds = LatLngBounds(
          southwest: LatLng(destination.latitude, start.longitude),
          northeast: LatLng(start.latitude, destination.longitude),
        );
      } else {
        bounds = LatLngBounds(southwest: start, northeast: destination);
      }

      _mapController?.animateCamera(CameraUpdate.newLatLngBounds(bounds, 100));

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Navigation Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      bottomNavigationBar: CustomBottomNav(
        currentIndex: 2,
        onTap: (index) {
          if (index == 2) return;
          Widget screen;
          switch (index) {
            case 0: screen = const DashboardScreen(); break;
            case 1: screen = const CustomerListScreen(); break;
            case 3: screen = const BackupScreen(); break;
            case 4: screen = const SettingsScreen(); break;
            default: return;
          }
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (context) => screen),
          );
        },
      ),
      body: Stack(
        children: [
          _isLoading 
            ? Container(color: Theme.of(context).scaffoldBackgroundColor)
            : GoogleMap(
                initialCameraPosition: CameraPosition(
                  target: _filteredCustomers.isNotEmpty 
                    ? LatLng(_filteredCustomers.first.latitude, _filteredCustomers.first.longitude)
                    : const LatLng(34.0522, -118.2437),
                  zoom: 12,
                ),
                onMapCreated: (controller) {
                  _mapController = controller;
                  if (_selectedCustomer != null) {
                    _mapController!.animateCamera(
                      CameraUpdate.newLatLng(LatLng(_selectedCustomer!.latitude, _selectedCustomer!.longitude)),
                    );
                  }
                },
                markers: _markers,
                polylines: _polylines,
                myLocationEnabled: true,
                myLocationButtonEnabled: false,
                zoomControlsEnabled: false,
                mapToolbarEnabled: false,
              ),
          _buildTopOverlay(context),
          _buildFloatingButtons(),
          Align(
            alignment: Alignment.bottomCenter,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!_isLoading && _filteredCustomers.isNotEmpty)
                  _buildCustomerList()
                else if (!_isLoading && _filteredCustomers.isEmpty)
                  _buildEmptyState(),
              ],
            ),
          ),
          if (_isLoading)
            const Center(child: CircularProgressIndicator(color: Color(0xFF4051B5))),
        ],
      ),
    );
  }

  Widget _buildTopOverlay(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Container(
              height: 56,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor.withAlpha(230),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Theme.of(context).dividerColor),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(26),
                    offset: const Offset(0, 4),
                    blurRadius: 10,
                    spreadRadius: -3,
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(Icons.search, color: Theme.of(context).colorScheme.onSurface.withAlpha(160), size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (value) {
                        _currentFilters.searchQuery = value;
                        _applyAllFilters();
                      },
                      style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface),
                      decoration: InputDecoration(
                        hintText: 'Search customers...',
                        border: InputBorder.none,
                        hintStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withAlpha(128)),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.tune, color: Color(0xFF4051B5)),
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
                        _applyAllFilters();
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('All', const Color(0xFF475569), Icons.groups),
                  const SizedBox(width: 8),
                  _buildFilterChip('Customer', const Color(0xFF15803D), Icons.person),
                  const SizedBox(width: 8),
                  _buildFilterChip('Banker', const Color(0xFFF59E0B), Icons.account_balance),
                  const SizedBox(width: 8),
                  _buildFilterChip('Partner', const Color(0xFF4051B5), Icons.handshake),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, Color color, IconData icon) {
    bool isSelected = _activeFilter == label;
    return GestureDetector(
      onTap: () => _applyFilter(label),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: isSelected ? color : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(9999),
          border: Border.all(color: isSelected ? color : Theme.of(context).dividerColor),
          boxShadow: [
            if (isSelected)
              BoxShadow(
                color: color.withAlpha(51),
                offset: const Offset(0, 4),
                blurRadius: 8,
              ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: isSelected ? Colors.white : color, size: 14),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? Colors.white : Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingButtons() {
    return Positioned(
      right: 16,
      bottom: 260,
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Theme.of(context).dividerColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(26),
                  offset: const Offset(0, 4),
                  blurRadius: 10,
                  spreadRadius: -3,
                ),
              ],
            ),
            child: const Icon(Icons.my_location, color: Color(0xFF4051B5), size: 22),
          ),
          const SizedBox(height: 12),
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0x1A4051B5)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(26),
                  offset: const Offset(0, 4),
                  blurRadius: 10,
                  spreadRadius: -3,
                ),
              ],
            ),
            child: const Icon(Icons.layers_outlined, color: Color(0xFF4051B5), size: 22),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Text(
            'No customers found',
            style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600, color: const Color(0xFF64748B)),
          ),
          const SizedBox(height: 8),
          Text(
            'Add customers to see them on the map.',
            style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF94A3B8)),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerList() {
    return Container(
      height: 220,
      margin: const EdgeInsets.only(bottom: 20),
      child: PageView.builder(
        controller: _pageController,
        onPageChanged: (index) {
          final customer = _filteredCustomers[index];
          setState(() {
            _selectedCustomer = customer;
          });
          _mapController?.animateCamera(
            CameraUpdate.newLatLng(LatLng(customer.latitude, customer.longitude)),
          );
        },
        itemCount: _filteredCustomers.length,
        itemBuilder: (context, index) {
          return _buildCustomerCard(_filteredCustomers[index]);
        },
      ),
    );
  }

  Widget _buildCustomerCard(Customer customer) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(26),
            offset: const Offset(0, 1),
            blurRadius: 10,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: const Color(0xFF4051B5).withAlpha(20),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(Icons.person_outline, color: Color(0xFF4051B5)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        customer.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
                      ),
                      Text(
                        customer.category,
                        style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF22C55E).withAlpha(26),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Active',
                    style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold, color: const Color(0xFF22C55E)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(Icons.phone_outlined, size: 14, color: Theme.of(context).colorScheme.onSurface.withAlpha(160)),
                const SizedBox(width: 8),
                Text(
                  customer.phone,
                  style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF475569)),
                ),
              ],
            ),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _navigateToCustomer(customer),
                    icon: const Icon(Icons.near_me_outlined, size: 18),
                    label: const Text('Navigate'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4051B5),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => CustomerDetailsScreen(customer: customer),
                        ),
                      );
                    },
                    icon: const Icon(Icons.person_outline, size: 18),
                    label: const Text('Profile'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF4051B5),
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: IconButton(
                    onPressed: () => ShareHelper.showShareDialog(context, customer),
                    icon: const Icon(Icons.share_outlined, color: Color(0xFF334155), size: 18),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
