import 'dart:io';
import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/customer.dart';
import 'database_helper.dart';
import 'firestore_service.dart';

class BackupService {
  static final BackupService _instance = BackupService._internal();
  factory BackupService() => _instance;
  BackupService._internal();

  /// Exports ALL customers from Firestore (admin) or local SQLite (fallback).
  Future<void> exportToCsv() async {
    List<Customer> customers;
    try {
      customers = await FirestoreService.getAllCustomers();
    } catch (e) {
      customers = await DatabaseHelper().getCustomers();
    }
    
    List<List<dynamic>> rows = [];
    // Header
    rows.add([
      "firestoreId",
      "name",
      "phone",
      "email",
      "address",
      "category",
      "latitude",
      "longitude",
      "notes",
      "lastVisit",
      "deviceId"
    ]);

    for (var customer in customers) {
      rows.add([
        customer.firestoreId ?? customer.id,
        customer.name,
        customer.phone,
        customer.email,
        customer.address,
        customer.category,
        customer.latitude,
        customer.longitude,
        customer.notes,
        customer.lastVisit,
        customer.deviceId ?? '',
      ]);
    }

    String csvData = csv.encode(rows);
    
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/customer_backup_${DateTime.now().millisecondsSinceEpoch}.csv');
    
    await file.writeAsString(csvData);
    
    await Share.shareXFiles([XFile(file.path)], text: 'Customer Backup CSV');
  }

  Future<String?> importFromCsv() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );

      if (result != null) {
        File file = File(result.files.single.path!);
        String csvString = await file.readAsString();
        
        List<List<dynamic>> rows = csv.decode(csvString);
        
        if (rows.isEmpty) return "File is empty";
        
        // Skip header if it exists
        int startRow = 1;
        if (rows[0][0].toString().toLowerCase() != "id" && rows[0][1].toString().toLowerCase() != "name") {
           startRow = 0;
        }

        int count = 0;
        for (int i = startRow; i < rows.length; i++) {
          final row = rows[i];
          if (row.length < 5) continue;

          final customer = Customer(
            name: row[1]?.toString() ?? "Unknown",
            phone: row[2]?.toString() ?? "",
            email: row.length > 3 ? (row[3]?.toString() ?? "") : "",
            address: row.length > 4 ? (row[4]?.toString() ?? "") : "",
            category: row.length > 5 ? (row[5]?.toString() ?? "Retailer") : "Retailer",
            latitude: double.tryParse(row.length > 6 ? (row[6]?.toString() ?? "0.0") : "0.0") ?? 0.0,
            longitude: double.tryParse(row.length > 7 ? (row[7]?.toString() ?? "0.0") : "0.0") ?? 0.0,
            notes: row.length > 8 ? (row[8]?.toString() ?? "") : "",
            lastVisit: row.length > 9 ? (row[9]?.toString() ?? "") : "",
          );

          await DatabaseHelper().insertCustomer(customer);
          count++;
        }
        
        return "Successfully imported $count customers";
      }
      return null;
    } catch (e) {
      return "Error importing: $e";
    }
  }
}
