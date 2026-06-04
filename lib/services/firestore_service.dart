import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/customer.dart';
import 'database_helper.dart';

class FirestoreService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const String _defaultPin = '8100';
  static const String _settingsCollection = 'app_settings';
  static const String _customersCollection = 'customers';
  static const String _pinDocId = 'admin_pin';

  // ─── PIN Management ──────────────────────────────────────────────────────────

  /// Fetches the admin PIN from Firestore, falling back to local prefs or default.
  static Future<String> getAdminPin() async {
    try {
      final doc = await _db.collection(_settingsCollection).doc(_pinDocId).get();
      if (doc.exists && doc.data()?['pin'] != null) {
        final pin = doc.data()!['pin'] as String;
        // Cache locally for offline access
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('login_pin', pin);
        return pin;
      }
    } catch (e) {
      // Firestore unavailable – fall back to local cache
      final prefs = await SharedPreferences.getInstance();
      final localPin = prefs.getString('login_pin');
      if (localPin != null) return localPin;
    }
    return _defaultPin;
  }

  /// Updates the admin PIN in Firestore (propagates to all devices instantly).
  static Future<void> setAdminPin(String newPin) async {
    // Cache locally first
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('login_pin', newPin);

    // Sync to Firestore for cross-device propagation
    await _db.collection(_settingsCollection).doc(_pinDocId).set({
      'pin': newPin,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ─── Device ID ────────────────────────────────────────────────────────────

  static Future<String> getDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    String? deviceId = prefs.getString('device_id');
    if (deviceId == null) {
      deviceId = 'device_${DateTime.now().millisecondsSinceEpoch}';
      await prefs.setString('device_id', deviceId);
    }
    return deviceId;
  }

  // ─── Customer Operations ─────────────────────────────────────────────────

  /// Saves or updates a customer in Firestore.
  static Future<String?> saveCustomer(Customer customer, {bool isAdmin = false}) async {
    final deviceId = await getDeviceId();
    final data = {
      ...customer.toMap(),
      'deviceId': deviceId,
      'isAdmin': isAdmin,
      'syncedAt': FieldValue.serverTimestamp(),
    };
    data.remove('id'); // Firestore manages its own IDs

    if (customer.firestoreId != null) {
      await _db.collection(_customersCollection).doc(customer.firestoreId).set(data);
      return customer.firestoreId;
    } else {
      final docRef = await _db.collection(_customersCollection).add(data);
      return docRef.id;
    }
  }

  /// Deletes a customer from Firestore.
  static Future<void> deleteCustomer(String firestoreId) async {
    await _db.collection(_customersCollection).doc(firestoreId).delete();
  }

  /// Fetches all customers (for admin use).
  static Future<List<Customer>> getAllCustomers() async {
    final snap = await _db
        .collection(_customersCollection)
        .orderBy('syncedAt', descending: true)
        .get();
    return snap.docs.map((doc) => Customer.fromFirestore(doc)).toList();
  }

  /// Fetches only customers added from this device (for staff use).
  static Future<List<Customer>> getMyCustomers() async {
    final deviceId = await getDeviceId();
    final snap = await _db
        .collection(_customersCollection)
        .where('deviceId', isEqualTo: deviceId)
        .orderBy('syncedAt', descending: true)
        .get();
    return snap.docs.map((doc) => Customer.fromFirestore(doc)).toList();
  }

  /// Listens to customers in real-time for the given role.
  static Stream<List<Customer>> streamCustomers({required bool isAdmin}) async* {
    if (isAdmin) {
      yield* _db
          .collection(_customersCollection)
          .orderBy('syncedAt', descending: true)
          .snapshots()
          .map((snap) => snap.docs.map((doc) => Customer.fromFirestore(doc)).toList());
    } else {
      final deviceId = await getDeviceId();
      yield* _db
          .collection(_customersCollection)
          .where('deviceId', isEqualTo: deviceId)
          .orderBy('syncedAt', descending: true)
          .snapshots()
          .map((snap) => snap.docs.map((doc) => Customer.fromFirestore(doc)).toList());
    }
  }

  // ─── Migration ────────────────────────────────────────────────────────────

  /// Migrates existing local SQLite customers to Firestore (one-time operation).
  static Future<void> migrateLocalCustomers() async {
    final prefs = await SharedPreferences.getInstance();
    final alreadyMigrated = prefs.getBool('firestore_migrated') ?? false;
    if (alreadyMigrated) return;

    try {
      final localCustomers = await DatabaseHelper().getCustomers();
      for (final customer in localCustomers) {
        await saveCustomer(customer);
      }
      await prefs.setBool('firestore_migrated', true);
    } catch (e) {
      // Migration failed – will retry next launch
    }
  }
}
