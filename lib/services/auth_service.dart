import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';

/// Talks to Firebase only. No UI, no GetX, no snackbars.
/// Passwords are verified by Firebase Auth and nowhere else.
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static UserModel? currentUserData;

  // Stream of auth state changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Current Firebase user
  User? get currentUser => _auth.currentUser;

  // ---------------------------------------------------------------------------
  // SIGN UP
  // ---------------------------------------------------------------------------
  Future<UserModel> signUp({
    required String email,
    required String password,
    required String fullName,
    required String studentId,
    required String role,
  }) async {
    final cleanEmail = email.trim().toLowerCase();

    try {
      // 1. Create Firebase Auth user
      final credential = await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );

      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw Exception('User registration failed.');
      }

      await firebaseUser.updateDisplayName(fullName.trim());

      // 2. Build the profile model
      final newUser = UserModel(
        uid: firebaseUser.uid,
        email: cleanEmail,
        fullName: fullName.trim(),
        studentId: studentId.trim(),
        deptId: studentId.trim(),
        role: role,
        createdAt: DateTime.now(),
      );

      // 3. Save profile in Firestore: users/{uid}
      await _firestore
          .collection('users')
          .doc(firebaseUser.uid)
          .set(newUser.toMap());

      currentUserData = newUser;
      return newUser;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'email-already-in-use':
          throw Exception('An account already exists for this email.');
        case 'invalid-email':
          throw Exception('Please enter a valid email address.');
        case 'weak-password':
          throw Exception('Password is too weak. Use at least 6 characters.');
        case 'network-request-failed':
          throw Exception('No internet connection. Please try again.');
        default:
          throw Exception(e.message ?? 'Registration failed.');
      }
    }
  }

  // ---------------------------------------------------------------------------
  // SIGN IN
  // ---------------------------------------------------------------------------
  Future<UserModel> signIn({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    final cleanEmail = email.trim().toLowerCase();

    try {
      // 1. Firebase Auth verifies the password. If it is wrong this THROWS.
      //    There is intentionally no fallback of any kind.
      final credential = await _auth.signInWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );

      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw Exception('User authentication failed.');
      }

      // 2. Remember-me preference (email only, never the password)
      if (rememberMe) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('saved_email', cleanEmail);
        await prefs.setBool('remember_me', true);
      }

      // 3. Load the student profile from Firestore
      final userModel =
      await _fetchUserModelFromFirestore(firebaseUser.uid, cleanEmail);

      if (userModel != null) {
        currentUserData = userModel;
        return userModel;
      }

      // 4. No profile document yet: create a default one
      final defaultUser = UserModel(
        uid: firebaseUser.uid,
        email: firebaseUser.email ?? cleanEmail,
        fullName: firebaseUser.displayName ?? _nameFromEmail(cleanEmail),
        studentId: '',
        deptId: '',
        role: 'Student',
      );

      try {
        await _firestore
            .collection('users')
            .doc(firebaseUser.uid)
            .set(defaultUser.toMap());
      } catch (e) {
        debugPrint('Could not create default profile: $e');
      }

      currentUserData = defaultUser;
      return defaultUser;
    } on FirebaseAuthException catch (e) {
      // Translate the error only. Never return a user from here.
      switch (e.code) {
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          throw Exception(
              'Invalid email or password. Please check your credentials.');
        case 'invalid-email':
          throw Exception('Please enter a valid email address.');
        case 'user-disabled':
          throw Exception('This student account has been disabled.');
        case 'too-many-requests':
          throw Exception('Too many attempts. Please try again later.');
        case 'network-request-failed':
          throw Exception('No internet connection. Please try again.');
        default:
          throw Exception(e.message ?? 'Login failed. Please try again.');
      }
    }
  }

  // ---------------------------------------------------------------------------
  // PROFILE LOOKUP
  // ---------------------------------------------------------------------------

  /// Looks for the profile by uid first (fast, exact), then by email.
  /// Checks both 'users' and 'students' collections.
  Future<UserModel?> _fetchUserModelFromFirestore(
      String uid, String email) async {
    try {
      // 1. users/{uid}
      if (uid.isNotEmpty) {
        final userDoc = await _firestore.collection('users').doc(uid).get();
        if (userDoc.exists && userDoc.data() != null) {
          return UserModel.fromMap(userDoc.data()!, uid);
        }

        // 2. students/{uid}
        final studentDoc =
        await _firestore.collection('students').doc(uid).get();
        if (studentDoc.exists && studentDoc.data() != null) {
          return UserModel.fromMap(studentDoc.data()!, uid);
        }
      }

      if (email.isNotEmpty) {
        // 3. users where email == ...
        final userQuery = await _firestore
            .collection('users')
            .where('email', isEqualTo: email)
            .limit(1)
            .get();
        if (userQuery.docs.isNotEmpty) {
          final doc = userQuery.docs.first;
          return UserModel.fromMap(doc.data(), doc.id);
        }

        // 4. students where email == ...
        final studentQuery = await _firestore
            .collection('students')
            .where('email', isEqualTo: email)
            .limit(1)
            .get();
        if (studentQuery.docs.isNotEmpty) {
          final doc = studentQuery.docs.first;
          return UserModel.fromMap(doc.data(), doc.id);
        }
      }
    } catch (e) {
      debugPrint('Error fetching student details from Firestore: $e');
    }
    return null;
  }

  // Public helper to fetch student data by uid or email
  Future<UserModel?> fetchUserDataByIdOrEmail(String uid, String email) {
    return _fetchUserModelFromFirestore(uid, email);
  }

  // Current logged-in user's profile (cached, then Firestore)
  Future<UserModel?> fetchUserData() async {
    if (currentUserData != null) return currentUserData;

    try {
      final user = _auth.currentUser;
      if (user != null) {
        final fetched =
        await _fetchUserModelFromFirestore(user.uid, user.email ?? '');
        if (fetched != null) {
          currentUserData = fetched;
          return fetched;
        }
      }
    } catch (e) {
      debugPrint('fetchUserData error: $e');
    }

    return currentUserData;
  }

  // ---------------------------------------------------------------------------
  // SIGN OUT
  // ---------------------------------------------------------------------------
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      debugPrint('signOut error: $e');
    }
    currentUserData = null;
  }

  // ---------------------------------------------------------------------------
  // HELPERS
  // ---------------------------------------------------------------------------
  String _nameFromEmail(String email) {
    if (!email.contains('@')) return 'Student';
    final prefix = email.split('@')[0];
    return prefix
        .replaceAll('.', ' ')
        .replaceAll('_', ' ')
        .split(' ')
        .where((s) => s.isNotEmpty)
        .map((str) => '${str[0].toUpperCase()}${str.substring(1)}')
        .join(' ');
  }
}