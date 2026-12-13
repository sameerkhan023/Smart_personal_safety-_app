
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class AuthService {
  final FirebaseAuth _auth;
  final FirebaseDatabase _database;

  AuthService({FirebaseAuth? auth, FirebaseDatabase? database})
      : _auth = auth ?? FirebaseAuth.instance,
        _database = database ?? FirebaseDatabase.instance;

  User? get currentUser => _auth.currentUser;

  DatabaseReference _profileRef(String uid) =>
      _database.ref('users/$uid/profile');

  Future<void> _saveProfile(User user, {String? name}) async {
    final displayName = (name?.trim().isNotEmpty == true)
        ? name!.trim()
        : (user.displayName?.trim().isNotEmpty == true
        ? user.displayName!.trim()
        : 'User');

    await _profileRef(user.uid).update({
      'uid': user.uid,
      'email': user.email,
      'name': displayName,
      'emailVerified': user.emailVerified,
      'phoneNumber': user.phoneNumber,
      'updatedAt': ServerValue.timestamp,
      'createdAt':
      user.metadata.creationTime?.millisecondsSinceEpoch ??
          ServerValue.timestamp,
    });
  }

  Future<UserCredential> createEmailAccount({
    required String email,
    required String password,
    required String name,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-create-failed',
        message: 'Firebase did not return a created user.',
      );
    }

    await user.updateDisplayName(name.trim());
    await user.reload();

    final refreshedUser = _auth.currentUser ?? user;
    await _saveProfile(refreshedUser, name: name);
    await refreshedUser.sendEmailVerification();

    return credential;
  }

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    if (credential.user != null) {
      await _saveProfile(credential.user!);
    }

    return credential;
  }

  Future<void> refreshProfileInDatabase() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'Please sign in first.',
      );
    }

    await user.reload();
    await _saveProfile(_auth.currentUser ?? user);
  }

  Future<void> sendPhoneOtp({
    required String phoneNumber,
    int? resendToken,
    required void Function(String verificationId, int? token) onCodeSent,
    required void Function(PhoneAuthCredential credential) onAutoVerified,
    required void Function(FirebaseAuthException error) onFailed,
  }) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      forceResendingToken: resendToken,
      timeout: const Duration(seconds: 60),
      verificationCompleted: onAutoVerified,
      verificationFailed: onFailed,
      codeSent: onCodeSent,
      codeAutoRetrievalTimeout: (verificationId) {},
    );
  }

  Future<UserCredential> linkPhoneWithOtp({
    required String verificationId,
    required String smsCode,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'Please sign in before linking your phone.',
      );
    }

    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode,
    );

    final linked = await user.linkWithCredential(credential);

    if (linked.user != null) {
      await _saveProfile(linked.user!);
    }

    return linked;
  }

  Future<UserCredential> linkPhoneCredential(
      PhoneAuthCredential credential,
      ) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'No authenticated user found.',
      );
    }

    final linked = await user.linkWithCredential(credential);

    if (linked.user != null) {
      await _saveProfile(linked.user!);
    }

    return linked;
  }

  Future<void> resendEmailVerification() async {
    await _auth.currentUser?.sendEmailVerification();
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }
}
