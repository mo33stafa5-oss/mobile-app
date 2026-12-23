import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/models.dart';

/// Phone (OTP) authentication + the current app user and role.
class AuthService extends ChangeNotifier {
  AuthService() {
    _sub = _auth.authStateChanges().listen(_onAuthChanged);
  }

  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;
  StreamSubscription<User?>? _sub;

  AppUser? currentUser;
  bool ready = false; // first auth state resolved
  bool get isLoggedIn => currentUser != null;
  bool get isAdmin => currentUser?.isAdmin ?? false;

  String? _verificationId;
  int? _resendToken;
  String _pendingName = '';
  String _pendingPhone = '';

  String get pendingPhone => _pendingPhone;

  /// Accepts 01012345678 / +201012345678 / 1012345678 and returns +20XXXXXXXXXX.
  static String? normalizePhone(String input) {
    var p = input.replaceAll(RegExp(r'[\s\-()]'), '');
    if (p.startsWith('+20')) p = p.substring(3);
    if (p.startsWith('0020')) p = p.substring(4);
    if (p.startsWith('0')) p = p.substring(1);
    if (!RegExp(r'^1[0125]\d{8}$').hasMatch(p)) return null;
    return '+20$p';
  }

  Future<void> _onAuthChanged(User? user) async {
    if (user == null) {
      currentUser = null;
    } else {
      try {
        final ref = _db.collection('users').doc(user.uid);
        var snap = await ref.get();
        if (!snap.exists) {
          await ref.set({
            'name': _pendingName,
            'phone': user.phoneNumber ?? _pendingPhone,
            'role': 'donor',
            'createdAt': FieldValue.serverTimestamp(),
          });
          snap = await ref.get();
        }
        currentUser = AppUser.fromMap(user.uid, snap.data() ?? {});
      } catch (_) {
        currentUser = AppUser(
          uid: user.uid,
          name: _pendingName,
          phone: user.phoneNumber ?? '',
          role: 'donor',
        );
      }
    }
    ready = true;
    notifyListeners();
  }

  /// Step 1: send the SMS code. Calls [onCodeSent] when the OTP screen can be shown.
  Future<void> sendCode({
    required String name,
    required String phone,
    required VoidCallback onCodeSent,
    required void Function(String message) onError,
    bool resend = false,
  }) async {
    final normalized = normalizePhone(phone);
    if (normalized == null) {
      onError('invalidPhone');
      return;
    }
    _pendingName = name.trim();
    _pendingPhone = normalized;
    await _auth.verifyPhoneNumber(
      phoneNumber: normalized,
      forceResendingToken: resend ? _resendToken : null,
      verificationCompleted: (cred) async {
        // Instant verification / auto-retrieval on Android.
        try {
          await _auth.signInWithCredential(cred);
        } catch (_) {}
      },
      verificationFailed: (e) => onError(e.message ?? 'error'),
      codeSent: (id, token) {
        _verificationId = id;
        _resendToken = token;
        onCodeSent();
      },
      codeAutoRetrievalTimeout: (id) => _verificationId = id,
    );
  }

  /// Step 2: confirm the SMS code.
  Future<bool> verifyCode(String code) async {
    final id = _verificationId;
    if (id == null) return false;
    try {
      final cred = PhoneAuthProvider.credential(verificationId: id, smsCode: code.trim());
      await _auth.signInWithCredential(cred);
      return true;
    } on FirebaseAuthException {
      return false;
    }
  }

  Future<void> signOut() => _auth.signOut();

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
