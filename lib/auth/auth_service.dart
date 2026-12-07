import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';


String mapAuthError(String code) {
  switch (code) {
    case 'email-already-in-use':
      return 'An account with this email already exists.';
    case 'invalid-email':
      return 'Enter a valid email address.';
    case 'weak-password':
      return 'Password must be at least 6 characters.';
    case 'network-request-failed':
      return 'No connection. Check your internet and try again.';
    case 'too-many-requests':
      return 'Too many attempts. Try again later.';
    case 'user-disabled':
      return 'This account has been disabled.';
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
      return 'Incorrect email or password.';
    default:
      return 'Something went wrong. Please try again.';
  }
}

class AuthService {
  Future<void> signUp(String email, String pw) async {
    try {
      await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email.trim(), password: pw);
    } on FirebaseAuthException catch (e) {
      throw mapAuthError(e.code);
    }
  }

  Future<void> signIn(String email, String pw) async {
    try {
      await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email.trim(), password: pw);
    } on FirebaseAuthException catch (e) {
      throw mapAuthError(e.code);
    }
  }

  Future<void> signOut() async {
    await GoogleSignIn.instance.signOut();
    await FirebaseAuth.instance.signOut();
  }

  Future<void> signInWithGoogle() async {
    try {
      final account = await GoogleSignIn.instance.authenticate();
      final token = account.authentication.idToken;
      final cred = GoogleAuthProvider.credential(idToken: token);
      await FirebaseAuth.instance.signInWithCredential(cred);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return; // user closed the dialog
      throw 'Google sign-in failed. Please try again.';
    } on FirebaseAuthException catch (e) {
      throw mapAuthError(e.code);
    }
  }
}