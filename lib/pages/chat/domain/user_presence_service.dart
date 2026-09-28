import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UserPresenceService {
  static final DatabaseReference _database = FirebaseDatabase.instance.ref();
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  // Set user online when app starts
  static Future<void> setUserOnline() async {
    final user = _auth.currentUser;
    if (user != null) {
      final userStatusRef = _database.child('status/${user.uid}');

      // Set user as online
      await userStatusRef.set({
        'state': 'online',
        'lastSeen': ServerValue.timestamp,
      });

      // Set user as offline when disconnected
      await userStatusRef.onDisconnect().set({
        'state': 'offline',
        'lastSeen': ServerValue.timestamp,
      });
    }
  }

  // Set user offline manually
  static Future<void> setUserOffline() async {
    final user = _auth.currentUser;
    if (user != null) {
      await _database.child('status/${user.uid}').set({
        'state': 'offline',
        'lastSeen': ServerValue.timestamp,
      });
    }
  }

  // Listen to user's online status
  static Stream<bool> getUserOnlineStatus(String userId) {
    return _database.child('status/$userId/state').onValue.map((event) {
      if (event.snapshot.exists) {
        return event.snapshot.value == 'online';
      }
      return false;
    });
  }

  // Get last seen timestamp
  static Stream<DateTime?> getUserLastSeen(String userId) {
    return _database.child('status/$userId/lastSeen').onValue.map((event) {
      if (event.snapshot.exists) {
        final timestamp = event.snapshot.value as int;
        return DateTime.fromMillisecondsSinceEpoch(timestamp);
      }
      return null;
    });
  }
}
