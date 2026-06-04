import 'package:cloud_firestore/cloud_firestore.dart';

class Customer {
  final int? id;          // SQLite local ID
  final String? firestoreId; // Firestore document ID
  final String name;
  final String phone;
  final String email;
  final String address;
  final String category;
  final String notes;
  final double latitude;
  final double longitude;
  final String lastVisit; // ISO8601 string
  final String? deviceId; // Which device/staff added this

  Customer({
    this.id,
    this.firestoreId,
    required this.name,
    required this.phone,
    this.email = '',
    required this.address,
    required this.category,
    this.notes = '',
    required this.latitude,
    required this.longitude,
    required this.lastVisit,
    this.deviceId,
  });

  /// Converts to a SQLite-compatible map.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'email': email,
      'address': address,
      'category': category,
      'notes': notes,
      'latitude': latitude,
      'longitude': longitude,
      'lastVisit': lastVisit,
    };
  }

  /// Creates a Customer from a SQLite map.
  factory Customer.fromMap(Map<String, dynamic> map) {
    return Customer(
      id: map['id'],
      name: map['name'],
      phone: map['phone'],
      email: map['email'] ?? '',
      address: map['address'],
      category: map['category'],
      notes: map['notes'] ?? '',
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      lastVisit: map['lastVisit'],
    );
  }

  /// Creates a Customer from a Firestore document snapshot.
  factory Customer.fromFirestore(DocumentSnapshot doc) {
    final map = doc.data() as Map<String, dynamic>;
    return Customer(
      firestoreId: doc.id,
      name: map['name'] ?? '',
      phone: map['phone'] ?? '',
      email: map['email'] ?? '',
      address: map['address'] ?? '',
      category: map['category'] ?? 'Customer',
      notes: map['notes'] ?? '',
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
      lastVisit: map['lastVisit'] ?? DateTime.now().toIso8601String(),
      deviceId: map['deviceId'],
    );
  }

  /// Returns a copy of this Customer with updated fields.
  Customer copyWith({
    int? id,
    String? firestoreId,
    String? name,
    String? phone,
    String? email,
    String? address,
    String? category,
    String? notes,
    double? latitude,
    double? longitude,
    String? lastVisit,
    String? deviceId,
  }) {
    return Customer(
      id: id ?? this.id,
      firestoreId: firestoreId ?? this.firestoreId,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      address: address ?? this.address,
      category: category ?? this.category,
      notes: notes ?? this.notes,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      lastVisit: lastVisit ?? this.lastVisit,
      deviceId: deviceId ?? this.deviceId,
    );
  }
}
