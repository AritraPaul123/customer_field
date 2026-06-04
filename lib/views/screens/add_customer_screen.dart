import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../models/customer.dart';
import '../../services/database_helper.dart';
import 'package:country_picker/country_picker.dart';
import 'package:geocoding/geocoding.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../../services/scan_service.dart';
import '../../services/firestore_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AddCustomerScreen extends StatefulWidget {
  const AddCustomerScreen({super.key});

  @override
  State<AddCustomerScreen> createState() => _AddCustomerScreenState();
}

class _AddCustomerScreenState extends State<AddCustomerScreen> {
  String _selectedCategory = 'Customer';
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  String _selectedCountryCode = '91';
  String _selectedCountryFlag = '🇮🇳';
  
  double _latitude = 34.0522;
  double _longitude = -118.2437;
  final TextEditingController _latController = TextEditingController();
  final TextEditingController _longController = TextEditingController();
  bool _isLoadingGps = false;
  bool _isGeocoding = false;
  bool _isScanning = false;
  GoogleMapController? _mapController;
  Set<Marker> _markers = {};
  final ImagePicker _picker = ImagePicker();
  final ScanService _scanService = ScanService();

  @override
  void initState() {
    super.initState();
    _latController.text = _latitude.toString();
    _longController.text = _longitude.toString();
    _markers.add(
      Marker(
        markerId: const MarkerId('customer_loc'),
        position: LatLng(_latitude, _longitude),
        draggable: true,
        onDragEnd: (newPosition) {
          _updateFromPosition(newPosition);
        },
      ),
    );
  }

  void _updateFromPosition(LatLng position) {
    setState(() {
      _latitude = position.latitude;
      _longitude = position.longitude;
      _latController.text = _latitude.toString();
      _longController.text = _longitude.toString();
      _markers = {
        Marker(
          markerId: const MarkerId('customer_loc'),
          position: position,
          draggable: true,
          onDragEnd: (newPosition) {
            _updateFromPosition(newPosition);
          },
        ),
      };
    });
    _getAddressFromLatLng(position);
  }

  Future<void> _getAddressFromLatLng(LatLng position) async {
    setState(() => _isGeocoding = true);
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        String address = "${place.street}, ${place.locality}, ${place.administrativeArea}, ${place.postalCode}, ${place.country}";
        _addressController.text = address;
      }
    } catch (e) {
      debugPrint("Geocoding error: $e");
    } finally {
      setState(() => _isGeocoding = false);
    }
  }

  Future<void> _scanCard() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.camera);
    if (image == null) return;

    setState(() => _isScanning = true);
    try {
      final result = await _scanService.scanBusinessCard(File(image.path));
      if (result != null) {
        setState(() {
          if (result['name']!.isNotEmpty) _nameController.text = result['name']!;
          if (result['email']!.isNotEmpty) _emailController.text = result['email']!;
          
          if (result['phone']!.isNotEmpty) {
            String phone = result['phone']!.replaceAll(RegExp(r'\D'), '');
            // Simple logic: if it starts with country code, try to match it
            // Otherwise just put it in the controller
            if (phone.length > 10) {
              // Very basic heuristic: if it's longer than 10 digits, it might have a country code
              // This is tricky because country codes vary in length.
              // For now, let's just put the last 10 digits and let user adjust country code
              // or try to match the first few digits.
              _phoneController.text = phone.substring(phone.length - 10);
            } else {
              _phoneController.text = phone;
            }
          }
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Card scanned and fields auto-filled!')),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to scan card. Please try again.')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      setState(() => _isScanning = false);
    }
  }

  void _onCoordinatesManualChange() {
    double? lat = double.tryParse(_latController.text);
    double? long = double.tryParse(_longController.text);

    if (lat != null && long != null) {
      LatLng newPos = LatLng(lat, long);
      setState(() {
        _latitude = lat;
        _longitude = long;
        _markers = {
          Marker(
            markerId: const MarkerId('customer_loc'),
            position: newPos,
            draggable: true,
            onDragEnd: (newPosition) {
              _updateFromPosition(newPosition);
            },
          ),
        };
      });
      _mapController?.animateCamera(CameraUpdate.newLatLng(newPos));
      _getAddressFromLatLng(newPos);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    _latController.dispose();
    _longController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isLoadingGps = true);
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      
      if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
        Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        );
        _updateFromPosition(LatLng(position.latitude, position.longitude));

        _mapController?.animateCamera(
          CameraUpdate.newLatLng(LatLng(_latitude, _longitude)),
        );

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('GPS coordinates and address updated!')),
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location permission denied.')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error getting location: $e')),
      );
    } finally {
      setState(() => _isLoadingGps = false);
    }
  }

  Future<void> _saveCustomer() async {
    if (_nameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a name.')),
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final isAdmin = (prefs.getString('user_role') ?? 'staff') == 'admin';

    final customer = Customer(
      name: _nameController.text,
      phone: '+$_selectedCountryCode ${_phoneController.text}',
      email: _emailController.text,
      address: _addressController.text,
      category: _selectedCategory,
      notes: _notesController.text,
      latitude: _latitude,
      longitude: _longitude,
      lastVisit: DateTime.now().toIso8601String(),
    );

    // Save locally
    await DatabaseHelper().insertCustomer(customer);
    // Sync to Firestore for cross-device access
    FirestoreService.saveCustomer(customer, isAdmin: isAdmin);
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Customer information saved successfully!')),
      );
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor.withAlpha(204),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Theme.of(context).colorScheme.onSurface),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Add New Customer',
          style: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        centerTitle: false,
        shape: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 100), // Space for sticky button
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildGpsCard(),
                  const SizedBox(height: 24),
                  _buildScanButton(),
                  const SizedBox(height: 16),
                  _buildInputField(
                    controller: _nameController,
                    label: 'Full Name',
                    hint: 'Enter customer name',
                  ),
                  const SizedBox(height: 12),
                  _buildPhoneField(),
                  const SizedBox(height: 12),
                  _buildInputField(
                    controller: _emailController,
                    label: 'Email Address',
                    hint: 'Enter email address',
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 12),
                  _buildInputField(
                    controller: _addressController,
                    label: 'Full Address',
                    hint: 'Enter street, city, state, zip',
                    maxLines: 4,
                    suffix: _isGeocoding ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : null,
                  ),
                  const SizedBox(height: 12),
                  _buildCategorySection(),
                  const SizedBox(height: 12),
                  _buildInputField(
                    controller: _notesController,
                    label: 'Notes',
                    hint: 'Additional details about the customer...',
                    maxLines: 3,
                  ),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: _buildStickyFooter(),
          ),
        ],
      ),
    );
  }

  Widget _buildScanButton() {
    return InkWell(
      onTap: _isScanning ? null : _scanCard,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF4051B5).withAlpha(26),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFF4051B5).withAlpha(128)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _isScanning 
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF4051B5)))
              : const Icon(Icons.document_scanner_outlined, color: Color(0xFF4051B5), size: 20),
            const SizedBox(width: 12),
            Text(
              _isScanning ? 'Scanning Card...' : 'Scan Card',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF4051B5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGpsCard() {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Theme.of(context).dividerColor),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            offset: Offset(0, 1),
            blurRadius: 2,
          ),
        ],
      ),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: GoogleMap(
                initialCameraPosition: CameraPosition(
                  target: LatLng(_latitude, _longitude),
                  zoom: 15,
                ),
                onMapCreated: (controller) => _mapController = controller,
                markers: _markers,
                onTap: (LatLng position) {
                  _updateFromPosition(position);
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.location_on, size: 16, color: Color(0xFF4051B5)),
                    const SizedBox(width: 8),
                    Text(
                      'Current Location',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Latitude',
                            style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[500]),
                          ),
                          const SizedBox(height: 4),
                          TextField(
                            controller: _latController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            onChanged: (_) => _onCoordinatesManualChange(),
                            decoration: InputDecoration(
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Longitude',
                            style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[500]),
                          ),
                          const SizedBox(height: 4),
                          TextField(
                            controller: _longController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            onChanged: (_) => _onCoordinatesManualChange(),
                            decoration: InputDecoration(
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: _isLoadingGps ? null : _getCurrentLocation,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4051B5).withAlpha(26),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _isLoadingGps 
                          ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF4051B5)))
                          : const Icon(Icons.refresh, size: 14, color: Color(0xFF4051B5)),
                        const SizedBox(width: 8),
                        Text(
                          'Refresh GPS',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF4051B5),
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

  Widget _buildPhoneField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8.0, left: 4),
          child: Text(
            'Phone Number',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () {
                showCountryPicker(
                  context: context,
                  showPhoneCode: true,
                  onSelect: (Country country) {
                    setState(() {
                      _selectedCountryCode = country.phoneCode;
                      _selectedCountryFlag = country.flagEmoji;
                    });
                  },
                );
              },
              child: Container(
                height: 56,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_selectedCountryFlag, style: const TextStyle(fontSize: 20)),
                    const SizedBox(width: 8),
                    Text(
                      '+$_selectedCountryCode',
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const Icon(Icons.keyboard_arrow_down, size: 16),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _phoneController,
                style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface),
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  hintText: '555 000-0000',
                  hintStyle: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontSize: 16),
                  filled: true,
                  fillColor: Theme.of(context).cardColor,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide(color: Theme.of(context).dividerColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide(color: Theme.of(context).dividerColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: const BorderSide(color: Color(0xFF4051B5)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildInputField({
    required String label,
    required String hint,
    required TextEditingController controller,
    IconData? icon,
    int maxLines = 1,
    Widget? suffix,
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8.0, left: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              if (suffix != null) suffix,
            ],
          ),
        ),
        TextField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontSize: 16),
            prefixIcon: icon != null ? Icon(icon, color: const Color(0xFF94A3B8), size: 18) : null,
            filled: true,
            fillColor: Theme.of(context).cardColor,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: BorderSide(color: Theme.of(context).dividerColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: BorderSide(color: Theme.of(context).dividerColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: const BorderSide(color: Color(0xFF4051B5)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategorySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12.0, left: 4),
          child: Text(
            'Category',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        Row(
          children: [
            _buildCategoryChip('Customer'),
            const SizedBox(width: 8),
            _buildCategoryChip('Banker'),
            const SizedBox(width: 8),
            _buildCategoryChip('Partner'),
          ],
        ),
      ],
    );
  }

  Widget _buildCategoryChip(String label) {
    bool isSelected = _selectedCategory == label;
    return GestureDetector(
      onTap: () => setState(() => _selectedCategory = label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF4051B5).withAlpha(26) : Colors.transparent,
          borderRadius: BorderRadius.circular(9999),
          border: Border.all(
            color: isSelected ? const Color(0xFF4051B5) : Theme.of(context).dividerColor,
            width: 2,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? const Color(0xFF4051B5) : const Color(0xFF94A3B8),
          ),
        ),
      ),
    );
  }

  Widget _buildStickyFooter() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F6F8).withAlpha(230),
        border: const Border(
          top: BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      child: SafeArea(
        child: Container(
          width: double.infinity,
          height: 56,
          decoration: BoxDecoration(
            color: const Color(0xFF4051B5),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF4051B5).withAlpha(64),
                offset: const Offset(0, 10),
                blurRadius: 15,
                spreadRadius: -3,
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _saveCustomer,
              borderRadius: BorderRadius.circular(24),
              child: Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.person_add, color: Colors.white, size: 22),
                    const SizedBox(width: 8),
                    Text(
                      'Save Customer',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
