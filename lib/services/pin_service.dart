import 'firestore_service.dart';

/// Thin wrapper around FirestoreService for PIN management.
/// This keeps backward compatibility with screens that import PinService.
class PinService {
  static const String defaultPin = '8100';

  static Future<String> getAdminPin() => FirestoreService.getAdminPin();

  static Future<void> setAdminPin(String newPin) => FirestoreService.setAdminPin(newPin);
}
