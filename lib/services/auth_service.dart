import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../models/user_model.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final auth.FirebaseAuth _auth = auth.FirebaseAuth.instance;
  GoogleSignIn? _googleSignIn;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  User? _currentUser;
  User? get currentUser => _currentUser;
  
  bool get isAuthenticated => _auth.currentUser != null;
  Stream<auth.User?> get authStateChanges => _auth.authStateChanges();

  String _friendlyAuthErrorMessage(auth.FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Invalid email address.';
      case 'user-disabled':
        return 'This user account has been disabled.';
      case 'user-not-found':
        return 'No user found for that email.';
      case 'wrong-password':
        return 'Incorrect password.';
      case 'email-already-in-use':
        return 'That email is already registered. Try signing in.';
      case 'operation-not-allowed':
        return 'Email/password sign-in is not enabled for this Firebase project.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'network-request-failed':
        return 'Network error. Check your internet connection and try again.';
      default:
        return e.message ?? 'Authentication failed.';
    }
  }

  // Initialize auth service
  Future<void> initialize() async {
    _auth.authStateChanges().listen((user) async {
      if (user != null) {
        _currentUser = await _getUserData(user.uid);
      } else {
        _currentUser = null;
      }
    });
  }

  // Get user data from Firestore
  Future<User?> _getUserData(String uid) async {
    try {
      DocumentSnapshot doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        return User.fromJson(doc.data() as Map<String, dynamic>);
      }
    } catch (e) {
      print('Error getting user data: $e');
    }
    return null;
  }

  Future<User?> getUserData(String uid) async {
    return _getUserData(uid);
  }

  // Sign up with email and password
  Future<AuthResult> signUpWithEmail({
    required String email,
    required String password,
    required String username,
    required String fullName,
  }) async {
    try {
      // Check if username is already taken
      QuerySnapshot usernameCheck = await _firestore
          .collection('users')
          .where('username', isEqualTo: username.toLowerCase())
          .get();
      
      if (usernameCheck.docs.isNotEmpty) {
        return AuthResult(
          success: false,
          error: 'Username is already taken',
        );
      }

      // Create user with email and password
      auth.UserCredential credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Create user profile in Firestore
      User userProfile = User(
        id: credential.user!.uid,
        username: username.toLowerCase(),
        email: email,
        fullName: fullName,
        bio: '',
        avatarUrl: 'https://picsum.photos/seed/${credential.user!.uid}/200/200.jpg',
        createdAt: DateTime.now(),
        lastActiveAt: DateTime.now(),
      );

      await _firestore.collection('users').doc(credential.user!.uid).set(userProfile.toJson());
      
      _currentUser = userProfile;
      
      return AuthResult(
        success: true,
        user: userProfile,
      );
    } on auth.FirebaseAuthException catch (e) {
      return AuthResult(
        success: false,
        error: _friendlyAuthErrorMessage(e),
      );
    } catch (e) {
      return AuthResult(
        success: false,
        error: 'Failed to sign up: $e',
      );
    }
  }

  // Sign in with email and password
  Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      auth.UserCredential credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      User? userProfile = await _getUserData(credential.user!.uid);
      _currentUser = userProfile;

      return AuthResult(
        success: true,
        user: userProfile,
      );
    } on auth.FirebaseAuthException catch (e) {
      return AuthResult(
        success: false,
        error: _friendlyAuthErrorMessage(e),
      );
    } catch (e) {
      return AuthResult(
        success: false,
        error: 'An error occurred: $e',
      );
    }
  }

  // Sign in with Google
  Future<AuthResult> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        return AuthResult(
          success: false,
          error: 'Google sign-in is not configured for web. Enable it in Firebase Console and add the web client ID.',
        );
      }

      _googleSignIn ??= GoogleSignIn();
      final google = _googleSignIn!;
      final GoogleSignInAccount? googleUser = await google.signIn();
      if (googleUser == null) {
        return AuthResult(
          success: false,
          error: 'Google sign in cancelled',
        );
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      auth.AuthCredential credential = auth.GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      auth.UserCredential userCredential = await _auth.signInWithCredential(credential);

      // Check if user exists in Firestore
      User? userProfile = await _getUserData(userCredential.user!.uid);
      
      if (userProfile == null) {
        // Create new user profile
        userProfile = User(
          id: userCredential.user!.uid,
          username: googleUser.email.split('@')[0].toLowerCase(),
          email: googleUser.email,
          fullName: googleUser.displayName ?? 'Google User',
          bio: '',
          avatarUrl: googleUser.photoUrl ?? 'https://picsum.photos/seed/${userCredential.user!.uid}/200/200.jpg',
          createdAt: DateTime.now(),
          lastActiveAt: DateTime.now(),
        );

        await _firestore.collection('users').doc(userCredential.user!.uid).set(userProfile.toJson());
      }

      _currentUser = userProfile;

      return AuthResult(
        success: true,
        user: userProfile,
      );
    } catch (e) {
      return AuthResult(
        success: false,
        error: 'Google sign in failed: $e',
      );
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await _auth.signOut();
      await _googleSignIn?.signOut();
      _currentUser = null;
    } catch (e) {
      print('Error signing out: $e');
    }
  }

  // Reset password
  Future<AuthResult> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return AuthResult(
        success: true,
        message: 'Password reset email sent',
      );
    } catch (e) {
      return AuthResult(
        success: false,
        error: 'Failed to send password reset email: $e',
      );
    }
  }

  // Update user profile
  Future<AuthResult> updateProfile({
    String? fullName,
    String? bio,
    String? avatarUrl,
    String? coverImageUrl,
    bool? isPrivate,
  }) async {
    try {
      if (_currentUser == null) {
        return AuthResult(
          success: false,
          error: 'No user logged in',
        );
      }

      User updatedUser = _currentUser!.copyWith(
        fullName: fullName,
        bio: bio,
        avatarUrl: avatarUrl,
        coverImageUrl: coverImageUrl,
        isPrivate: isPrivate,
        lastActiveAt: DateTime.now(),
      );

      await _firestore.collection('users').doc(_currentUser!.id).update(updatedUser.toJson());
      _currentUser = updatedUser;

      return AuthResult(
        success: true,
        user: updatedUser,
      );
    } catch (e) {
      return AuthResult(
        success: false,
        error: 'Failed to update profile: $e',
      );
    }
  }

  // Delete account
  Future<AuthResult> deleteAccount() async {
    try {
      if (_currentUser == null) {
        return AuthResult(
          success: false,
          error: 'No user logged in',
        );
      }

      // Delete user data from Firestore
      await _firestore.collection('users').doc(_currentUser!.id).delete();
      
      // Delete user authentication
      await _auth.currentUser!.delete();
      
      _currentUser = null;

      return AuthResult(
        success: true,
        message: 'Account deleted successfully',
      );
    } catch (e) {
      return AuthResult(
        success: false,
        error: 'Failed to delete account: $e',
      );
    }
  }
}

class AuthResult {
  final bool success;
  final User? user;
  final String? error;
  final String? message;

  AuthResult({
    required this.success,
    this.user,
    this.error,
    this.message,
  });
}
