import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/customer.dart';
import 'n8n_service.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() => _instance;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'customer_database.db');
    return await openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE customers ADD COLUMN email TEXT');
    }
  }

  Future _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE customers(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT,
        phone TEXT,
        email TEXT,
        address TEXT,
        category TEXT,
        notes TEXT,
        latitude REAL,
        longitude REAL,
        lastVisit TEXT
      )
    ''');
  }

  Future<int> insertCustomer(Customer customer) async {
    Database db = await database;
    int id = await db.insert('customers', customer.toMap());
    
    // Auto-sync new customer to n8n
    final createdCustomer = Customer(
      id: id,
      name: customer.name,
      phone: customer.phone,
      email: customer.email,
      address: customer.address,
      category: customer.category,
      notes: customer.notes,
      latitude: customer.latitude,
      longitude: customer.longitude,
      lastVisit: customer.lastVisit,
    );
    N8nService.sendCustomerData(createdCustomer);
    
    return id;
  }

  Future<List<Customer>> getCustomers() async {
    Database db = await database;
    List<Map<String, dynamic>> maps = await db.query('customers', orderBy: 'name ASC');
    return List.generate(maps.length, (i) {
      return Customer.fromMap(maps[i]);
    });
  }

  Future<int> updateCustomer(Customer customer) async {
    Database db = await database;
    int count = await db.update(
      'customers',
      customer.toMap(),
      where: 'id = ?',
      whereArgs: [customer.id],
    );
    
    // Auto-sync updated customer to n8n
    N8nService.sendCustomerData(customer);
    
    return count;
  }

  Future<int> deleteCustomer(int id) async {
    Database db = await database;
    return await db.delete(
      'customers',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteAll() async {
    Database db = await database;
    await db.delete('customers');
  }
}
