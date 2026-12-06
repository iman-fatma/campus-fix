import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../utils/validators.dart';

/// Thrown when a password account hasn't clicked its verification link yet.
/// The user stays signed in so the verify screen can check and resend.
class EmailNotVerifiedException implements Exception {
  const EmailNotVerifiedException();
}

/// Thrown when the signed-in account belongs to an admin.
/// Admins use the admin web app, never the student app.
class AdminAccountException implements Exception {
  const AdminAccountException();

  @override
  String toString() => 'This is an admin account. Please use the admin app.';
}

/// Thrown when someone else already claimed the chosen name.
class NameTakenException implements Exception {
  const NameTakenException();

  @override
  String toString() => 'That name is already taken. Please choose another.';
}

/// Talks to Firebase only. No UI, no GetX, no snackbars.
/// Students: students/{uid}. Admins: admins/{uid} (created in the console).
/// Claimed names: usernames/{nameKey} -> { uid, name }.
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static UserModel? currentUserData;

  // Replace with the EXACT domain after the @ in your uni email.
  static const String uniDomain = 'kfueit.edu.pk';

  // Separate collections so students and admins never get mixed up.
  static const String studentsCollection = 'students';
  static const String adminsCollection = 'admins';
  // One document per claimed name, so availability is a single lookup.
  static const String usernamesCollection = 'usernames';

  // true  = students must click the emailed link before they can use the app
  // false = demo/testing mode: dummy emails work, but ownership is NOT proven
  static const bool requireEmailVerification = true;

  bool _googleInitialized = false;

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  CollectionReference<Map<String, dynamic>> get _usernames =>
      _firestore.collection(usernamesCollection);

  bool _isUniEmail(String email) => email.endsWith('@$uniDomain');

  // ---------------------------------------------------------------------------
  // NAME AVAILABILITY
  // ---------------------------------------------------------------------------

  /// True if nobody else has claimed this name.
  /// Works before sign-in too (used on the register form).
  /// [excludeUid] defaults to the signed-in user, so keeping your own name
  /// counts as available.
  static Future<bool> isNameAvailable(String name, {String? excludeUid}) async {
    final key = NameRules.keyOf(name);
    if (key.isEmpty) return false;

    final myUid = excludeUid ?? FirebaseAuth.instance.currentUser?.uid;

    try {
      final doc = await FirebaseFirestore.instance
          .collection(usernamesCollection)
          .doc(key)
          .get();
      if (!doc.exists) return true;
      return myUid != null && doc.data()?['uid'] == myUid;
    } on FirebaseException catch (e) {
      if (e.code == 'unavailable' || e.code == 'network-request-failed') {
        throw Exception('No internet connection. Please try again.');
      }
      throw Exception('Could not check the name right now. Try again.');
    }
  }

  /// Best effort: claims the name for older accounts that predate the feature.
  Future<void> _ensureNameClaimed(String uid, String name) async {
    try {
      final key = NameRules.keyOf(name);
      if (key.isEmpty) return;
      final ref = _usernames.doc(key);
      final snap = await ref.get();
      if (!snap.exists) {
        await ref.set({'uid': uid, 'name': NameRules.clean(name)});
      }
    } catch (e) {
      debugPrint('ensureNameClaimed skipped: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // GOOGLE SIGN IN (sign-in and sign-up are the same button)
  // ---------------------------------------------------------------------------
  Future<void> _ensureGoogleInit() async {
    if (_googleInitialized) return;
    // hostedDomain only hints the account picker. It is NOT security.
    await GoogleSignIn.instance.initialize(hostedDomain: uniDomain);
    _googleInitialized = true;
  }

  /// Returns the student's profile, or null if the person cancelled the picker.
  /// Throws Exception(message) for every real failure.
  Future<UserModel?> signInWithGoogle() async {
    await _ensureGoogleInit();
    final google = GoogleSignIn.instance;

    final GoogleSignInAccount account;
    try {
      account = await google.authenticate();
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      throw Exception(
          'Google sign-in failed (${e.code.name}). Please try again.');
    }

    final email = account.email.toLowerCase();

    if (!_isUniEmail(email)) {
      await google.signOut();
      throw Exception('Please sign in with your university email.');
    }

    final UserCredential result;
    try {
      final credential = GoogleAuthProvider.credential(
        idToken: account.authentication.idToken,
      );
      result = await _auth.signInWithCredential(credential);
    } on FirebaseAuthException catch (e) {
      await google.signOut();
      switch (e.code) {
        case 'network-request-failed':
          throw Exception('No internet connection. Please try again.');
        case 'user-disabled':
          throw Exception('This student account has been disabled.');
        default:
          throw Exception(e.message ?? 'Sign-in failed. Please try again.');
      }
    }

    final firebaseUser = result.user;
    if (firebaseUser == null) {
      await signOutAll();
      throw Exception('Sign-in failed. Please try again.');
    }

    return _loadProfileOrThrow(firebaseUser, fullName: account.displayName);
  }

  // ---------------------------------------------------------------------------
  // EMAIL + PASSWORD: REGISTER
  // ---------------------------------------------------------------------------

  /// Creates the account and sends the verification email.
  /// - requireEmailVerification = true : stays signed in (unverified), returns
  ///   null. The app shows the "check your inbox" screen.
  /// - requireEmailVerification = false: creates the profile and returns it.
  Future<UserModel?> signUpWithEmail({
    required String email,
    required String password,
    String? fullName,
    String? studentId,
  }) async {
    final cleanEmail = email.trim().toLowerCase();

    if (!_isUniEmail(cleanEmail)) {
      throw Exception('Please use your university email (@$uniDomain).');
    }

    // Second line of defence: the form already checks this.
    final passwordError = PasswordRules.validate(password);
    if (passwordError != null) throw Exception(passwordError);

    // The name must be valid and unclaimed before we create anything.
    final typedName = NameRules.clean(fullName ?? '');
    if (typedName.isNotEmpty) {
      final nameError = NameRules.validate(typedName);
      if (nameError != null) throw Exception(nameError);
      if (!await isNameAvailable(typedName)) throw const NameTakenException();
    }

    UserCredential credential;
    try {
      credential = await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'email-already-in-use':
          throw Exception(
              'An account already exists for this email. Try logging in.');
        case 'invalid-email':
          throw Exception('Please enter a valid email address.');
        case 'weak-password':
          throw Exception('Password is too weak. Use at least 8 characters.');
        case 'network-request-failed':
          throw Exception('No internet connection. Please try again.');
        default:
          throw Exception(e.message ?? 'Registration failed.');
      }
    }

    final firebaseUser = credential.user!;

    if (typedName.isNotEmpty) {
      try {
        await firebaseUser.updateDisplayName(typedName);
      } catch (_) {}
    }

    if (requireEmailVerification) {
      // Best effort. The verify screen has a Resend button if this fails.
      try {
        await firebaseUser.sendEmailVerification();
      } catch (e) {
        debugPrint('sendEmailVerification error: $e');
      }
      return null;
    }

    // Demo mode: create the profile right away.
    try {
      final profile = await _loadProfileOrThrow(
        firebaseUser,
        fullName: typedName,
        studentId: studentId,
      );
      currentUserData = profile;
      return profile;
    } catch (e) {
      try {
        await firebaseUser.delete();
      } catch (_) {}
      await signOutAll();
      rethrow;
    }
  }

  // ---------------------------------------------------------------------------
  // EMAIL VERIFICATION HELPERS (used by the verify screen)
  // ---------------------------------------------------------------------------

  /// Re-reads the account from Firebase. True once the link was clicked.
  Future<bool> refreshEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    await user.reload();
    final refreshed = _auth.currentUser;
    if (refreshed != null && refreshed.emailVerified) {
      await refreshed.getIdToken(true); // refresh token claims
      return true;
    }
    return false;
  }

  Future<void> resendVerificationEmail() async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Please log in again.');
    try {
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'too-many-requests') {
        throw Exception('Too many requests. Please wait a minute and retry.');
      }
      if (e.code == 'network-request-failed') {
        throw Exception('No internet connection. Please try again.');
      }
      throw Exception(e.message ?? 'Could not send the email.');
    }
  }

  // ---------------------------------------------------------------------------
  // EMAIL + PASSWORD: LOGIN
  // ---------------------------------------------------------------------------
  Future<UserModel> signInWithEmail({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    final cleanEmail = email.trim().toLowerCase();

    if (!_isUniEmail(cleanEmail)) {
      throw Exception('Please use your university email (@$uniDomain).');
    }

    UserCredential credential;
    try {
      credential = await _auth.signInWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          throw Exception('Invalid email or password.');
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

    final firebaseUser = credential.user!;

    if (requireEmailVerification) {
      await firebaseUser.reload();
      if (!(_auth.currentUser?.emailVerified ?? false)) {
        // Stay signed in: the verify screen takes it from here.
        throw const EmailNotVerifiedException();
      }
    }

    final profile = await _loadProfileOrThrow(firebaseUser);

    final prefs = await SharedPreferences.getInstance();
    if (rememberMe) {
      await prefs.setString('saved_email', cleanEmail);
      await prefs.setBool('remember_me', true);
    } else {
      await prefs.remove('saved_email');
      await prefs.setBool('remember_me', false);
    }

    return profile;
  }

  // ---------------------------------------------------------------------------
  // PASSWORD RESET
  // ---------------------------------------------------------------------------
  Future<void> sendPasswordReset(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    if (!_isUniEmail(cleanEmail)) {
      throw Exception('Please enter your university email (@$uniDomain).');
    }
    try {
      await _auth.sendPasswordResetEmail(email: cleanEmail);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'network-request-failed') {
        throw Exception('No internet connection. Please try again.');
      }
      if (e.code == 'invalid-email') {
        throw Exception('Please enter a valid email address.');
      }
      // For user-not-found we stay silent on purpose.
    }
  }

  // ---------------------------------------------------------------------------
  // NAME / DEPARTMENT PARSING
  // ---------------------------------------------------------------------------

  // Department codes found at the start of registration numbers.
  // Add your uni's other codes here. Unknown codes show as the raw code.
  static const Map<String, String> _deptCodes = {
    'COSC': 'Computer Science',
    'DASC': 'Data Science',
    'SWEN': 'Software Engineering',
    'INFT': 'Information Technology',
    'Huss': 'Bs English',




  };

  String _deptFromCode(String code) =>
      _deptCodes[code.toUpperCase()] ?? code.toUpperCase();

  /// "COSC231101093" -> "Computer Science"
  String _deptFromRegNo(String regNo) {
    final m = RegExp(r'^[A-Za-z]+').firstMatch(regNo.trim());
    return m == null ? '' : _deptFromCode(m.group(0)!);
  }

  String _titleCase(String s) => s
      .trim()
      .split(RegExp(r'\s+'))
      .map((w) => w.isEmpty
      ? w
      : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
      .join(' ');

  /// Reads "COSC231101093 iman fatima" -> regNo, name, department.
  /// Returns null if the text doesn't follow that pattern.
  _UniName? _parseUniName(String? raw) {
    if (raw == null) return null;
    final m = RegExp(r'^\s*([A-Za-z]{2,6}\d{5,})\s+(.+?)\s*$').firstMatch(raw);
    if (m == null) return null;
    final regNo = m.group(1)!.toUpperCase();
    return _UniName(
      regNo: regNo,
      name: _titleCase(m.group(2)!),
      department: _deptFromRegNo(regNo),
    );
  }

  // ---------------------------------------------------------------------------
  // PROFILE: students/{uid}   (admins live in admins/{uid})
  // ---------------------------------------------------------------------------

  /// True if this uid has a document in the admins collection.
  Future<bool> _isAdminAccount(String uid) async {
    final doc = await _firestore.collection(adminsCollection).doc(uid).get();
    return doc.exists;
  }

  /// Reads students/{uid}. If it doesn't exist yet, creates it with the
  /// Student role and claims the name. Used on every sign-in and at startup.
  /// Throws AdminAccountException for admin accounts.
  /// Other Firestore errors (offline, permission-denied) are rethrown.
  Future<UserModel> loadOrCreateProfile(
      User firebaseUser, {
        String? fullName,
        String? studentId,
      }) async {
    final uid = firebaseUser.uid;

    // Admins never get a student profile.
    if (await _isAdminAccount(uid)) {
      throw const AdminAccountException();
    }

    final ref = _firestore.collection(studentsCollection).doc(uid);
    final email = (firebaseUser.email ?? '').toLowerCase();

    // Uni Google names look like "COSC231101093 iman fatima"
    final parsed = _parseUniName(fullName ?? firebaseUser.displayName);

    final snap = await ref.get();

    // ---- Existing profile ----
    if (snap.exists && snap.data() != null) {
      var profile = UserModel.fromMap(snap.data()!, uid);

      // Fill in anything missing (also fixes older accounts)
      if (parsed != null &&
          (profile.studentId.trim().isEmpty ||
              profile.department.trim().isEmpty)) {
        final updates = <String, dynamic>{};
        if (profile.studentId.trim().isEmpty) {
          updates['studentId'] = parsed.regNo;
          updates['deptId'] = parsed.regNo;
        }
        if (profile.department.trim().isEmpty) {
          updates['department'] = parsed.department;
        }
        if (profile.fullName.toUpperCase().contains(parsed.regNo)) {
          updates['fullName'] = parsed.name;
        }
        await ref.update(updates);

        final fresh = await ref.get();
        profile = UserModel.fromMap(fresh.data()!, uid);
      }

      // Older accounts: make sure their name is claimed too.
      await _ensureNameClaimed(uid, profile.fullName);

      currentUserData = profile;
      return profile;
    }

    // ---- New profile ----
    final typedSid = (studentId ?? '').trim();
    final sid = typedSid.isNotEmpty ? typedSid : (parsed?.regNo ?? '');
    final typedName = NameRules.clean(fullName ?? '');

    final String baseName;
    if (parsed != null) {
      baseName = parsed.name;
    } else if (typedName.isNotEmpty) {
      baseName = typedName;
    } else if ((firebaseUser.displayName ?? '').trim().isNotEmpty) {
      baseName = NameRules.clean(firebaseUser.displayName!);
    } else {
      baseName = _nameFromEmail(email);
    }

    // Creates the profile and claims the name in ONE transaction, so two
    // students can never end up with the same name.
    Future<UserModel> create(String finalName) async {
      final claimRef = _usernames.doc(NameRules.keyOf(finalName));
      final newUser = UserModel(
        uid: uid,
        email: email,
        fullName: finalName,
        studentId: sid,
        deptId: sid,
        role: 'Student', // ALWAYS Student here. Admins live in admins/{uid}.
        department: parsed?.department ?? _deptFromRegNo(sid),
        createdAt: DateTime.now(),
      );

      await _firestore.runTransaction((tx) async {
        final claim = await tx.get(claimRef);
        if (claim.exists && claim.data()?['uid'] != uid) {
          throw const NameTakenException();
        }
        if (!claim.exists) {
          tx.set(claimRef, {'uid': uid, 'name': finalName});
        }
        tx.set(ref, newUser.toMap());
      });
      return newUser;
    }

    UserModel created;
    try {
      created = await create(baseName);
    } on NameTakenException {
      // Someone already has this name: add the reg no so both stay unique.
      final suffix = sid.isNotEmpty ? sid : uid.substring(0, 6);
      created = await create('$baseName ($suffix)');
    }

    currentUserData = created;
    return created;
  }

  /// Saves the "complete your profile" form. Role is never touched.
  /// Throws NameTakenException if the name now belongs to someone else.
  Future<UserModel> completeProfile({
    required String fullName,
    required String studentId,
    required String department,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('You are not signed in.');

    final nameError = NameRules.validate(fullName);
    if (nameError != null) throw Exception(nameError);

    final name = NameRules.clean(fullName);
    final sid = studentId.trim();
    final newKey = NameRules.keyOf(name);
    final profileRef =
    _firestore.collection(studentsCollection).doc(user.uid);

    try {
      await _firestore.runTransaction((tx) async {
        // ---- all reads first ----
        final newClaimRef = _usernames.doc(newKey);
        final newClaim = await tx.get(newClaimRef);
        if (newClaim.exists && newClaim.data()?['uid'] != user.uid) {
          throw const NameTakenException();
        }

        final profileSnap = await tx.get(profileRef);
        final oldName = (profileSnap.data()?['fullName'] ?? '').toString();
        final oldKey = NameRules.keyOf(oldName);

        DocumentReference<Map<String, dynamic>>? oldClaimRef;
        if (oldKey.isNotEmpty && oldKey != newKey) {
          final ref = _usernames.doc(oldKey);
          final oldClaim = await tx.get(ref);
          if (oldClaim.exists && oldClaim.data()?['uid'] == user.uid) {
            oldClaimRef = ref; // release the old name
          }
        }

        // ---- then writes ----
        if (!newClaim.exists) {
          tx.set(newClaimRef, {'uid': user.uid, 'name': name});
        }
        if (oldClaimRef != null) tx.delete(oldClaimRef);

        tx.update(profileRef, {
          'fullName': name,
          'studentId': sid,
          'deptId': sid,
          'department': department,
        });
      });
    } on NameTakenException {
      rethrow;
    } on FirebaseException catch (e) {
      if (e.code == 'network-request-failed' || e.code == 'unavailable') {
        throw Exception('No internet connection. Please try again.');
      }
      throw Exception('Could not save your profile. Please try again.');
    }

    try {
      await user.updateDisplayName(name);
    } catch (_) {}

    final updated = await loadOrCreateProfile(user);
    currentUserData = updated;
    return updated;
  }

  /// Wraps loadOrCreateProfile with friendly errors and cleanup.
  Future<UserModel> _loadProfileOrThrow(
      User firebaseUser, {
        String? fullName,
        String? studentId,
      }) async {
    try {
      return await loadOrCreateProfile(
        firebaseUser,
        fullName: fullName,
        studentId: studentId,
      );
    } on AdminAccountException {
      await signOutAll();
      rethrow;
    } on FirebaseException catch (e) {
      await signOutAll();
      if (e.code == 'permission-denied') {
        throw Exception('Access denied. Use your university email.');
      }
      throw Exception('Could not load your account. Check your connection.');
    }
  }

  // Kept so old call sites keep working.
  Future<UserModel?> fetchUserDataByIdOrEmail(String uid, String email) async {
    if (uid.isEmpty) return null;
    final doc =
    await _firestore.collection(studentsCollection).doc(uid).get();
    if (doc.exists && doc.data() != null) {
      return UserModel.fromMap(doc.data()!, uid);
    }
    return null;
  }

  Future<UserModel?> fetchUserData() async {
    if (currentUserData != null) return currentUserData;
    try {
      final user = _auth.currentUser;
      if (user != null) {
        return await fetchUserDataByIdOrEmail(user.uid, user.email ?? '');
      }
    } catch (e) {
      debugPrint('fetchUserData error: $e');
    }
    return currentUserData;
  }

  // ---------------------------------------------------------------------------
  // SIGN OUT (Firebase AND Google, so the picker doesn't reuse the account)
  // ---------------------------------------------------------------------------
  Future<void> signOutAll() async {
    try {
      await _ensureGoogleInit();
      await GoogleSignIn.instance.signOut();
    } catch (e) {
      debugPrint('Google signOut error: $e');
    }
    try {
      await _auth.signOut();
    } catch (e) {
      debugPrint('Firebase signOut error: $e');
    }
    currentUserData = null;
  }

  Future<void> signOut() => signOutAll();

  // ---------------------------------------------------------------------------
  // HELPERS
  // ---------------------------------------------------------------------------
  String _nameFromEmail(String email) {
    if (!email.contains('@')) return 'Student';
    final prefix = email.split('@')[0];
    final name = prefix
        .replaceAll('.', ' ')
        .replaceAll('_', ' ')
        .split(' ')
        .where((s) => s.isNotEmpty)
        .map((str) => '${str[0].toUpperCase()}${str.substring(1)}')
        .join(' ');
    return name.isEmpty ? 'Student' : name;
  }
}

class _UniName {
  final String regNo;
  final String name;
  final String department;
  const _UniName(
      {required this.regNo, required this.name, required this.department});
}