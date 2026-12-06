import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../models/user_model.dart' as models;
import '../core/app_log.dart';

/// Login, sign-up, password reset and session restore.
///
/// Copied from Speech Elephant (Mobile-Speech-Elephant lib/services/auth_service.dart)
/// and stripped: no SLP user types, no test account, own reset redirect, and
/// the cached user only counts as signed in while a live Supabase session
/// exists (the SE copy could show a stale login).
class AuthService {
  static const String _userKey = 'user_data';
  static const String _isLoggedInKey = 'is_logged_in';

  // Singleton pattern
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  // Supabase client (nullable if not configured)
  SupabaseClient? get _supabase => SupabaseConfig.isConfigured ? Supabase.instance.client : null;

  models.User? _currentUser;
  bool _isLoggedIn = false;

  models.User? get currentUser => _currentUser;
  bool get isLoggedIn => _isLoggedIn;

  /// Called when Supabase signs the user in or out on its own (token expiry,
  /// recovery link), so the provider can tell the UI.
  void Function()? onChange;

  /// Human-readable (Thai) reason for the last failed login or sign-up, so the
  /// screen can show the real cause instead of a generic message.
  String? lastAuthError;

  static String thaiAuthMessage(Object e) {
    final code = e is AuthException ? (e.code ?? '') : '';
    final text = e is AuthException ? e.message : e.toString();
    switch (code) {
      case 'email_address_invalid':
        return 'อีเมลนี้ใช้สมัครไม่ได้ กรุณาตรวจสอบรูปแบบอีเมล';
      case 'user_already_exists':
      case 'email_exists':
        return 'อีเมลนี้มีบัญชีอยู่แล้ว กรุณาเข้าสู่ระบบ';
      case 'invalid_credentials':
        return 'อีเมลหรือรหัสผ่านไม่ถูกต้อง';
      case 'email_not_confirmed':
        return 'กรุณายืนยันอีเมลที่ส่งไปให้ ก่อนเข้าสู่ระบบ';
      case 'over_email_send_rate_limit':
      case 'over_request_rate_limit':
        return 'ระบบส่งอีเมลยืนยันถึงขีดจำกัดชั่วคราว กรุณาลองใหม่ภายหลัง';
      case 'weak_password':
        return 'รหัสผ่านสั้นหรือง่ายเกินไป กรุณาตั้งใหม่';
      case 'signup_disabled':
        return 'ระบบปิดรับสมัครชั่วคราว';
    }
    if (text.contains('SocketException') || text.contains('Failed host lookup')) {
      return 'เชื่อมต่อเซิร์ฟเวอร์ไม่ได้ กรุณาตรวจสอบอินเทอร์เน็ต';
    }
    return 'ดำเนินการไม่สำเร็จ: $text';
  }
  Session? get session => _supabase?.auth.currentSession;
  User? get supabaseUser => _supabase?.auth.currentUser;

  // Initialize auth service
  Future<void> initialize() async {
    final client = _supabase;
    if (client != null) {
      // Check if there's an active Supabase session
      final session = client.auth.currentSession;
      if (session != null) {
        await _loadUserFromSupabase(session.user);
      } else {
        // No live session: a cached user from an old login must not count.
        // Only a local guest (made while offline) is restored.
        await _loadUserFromStorage();
        if (_currentUser != null && !_currentUser!.guest) {
          _currentUser = null;
          _isLoggedIn = false;
        }
      }

      // Listen to auth state changes
      client.auth.onAuthStateChange.listen((data) {
        final event = data.event;
        final session = data.session;

        if (event == AuthChangeEvent.signedIn && session != null) {
          _loadUserFromSupabase(session.user).then((_) => onChange?.call());
        } else if (event == AuthChangeEvent.signedOut) {
          _currentUser = null;
          _isLoggedIn = false;
          onChange?.call();
        }
      });
    } else {
      // No Supabase, just load from local storage
      await _loadUserFromStorage();
    }
  }

  // Load user data from Supabase user
  Future<void> _loadUserFromSupabase(User user) async {
    try {
      _currentUser = models.User(
        id: user.id,
        email: user.email ?? '',
        name: user.userMetadata?['name'] as String? ?? '',
        createdAt: DateTime.tryParse(user.createdAt) ?? DateTime.now(),
      );
      _isLoggedIn = true;
      await _saveUserToStorage(_currentUser!);
    } catch (e) {
      appLog('Error loading user from Supabase: $e');
      _isLoggedIn = false;
      _currentUser = null;
    }
  }

  // Load user data from local storage (fallback)
  Future<void> _loadUserFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isLoggedIn = prefs.getBool(_isLoggedInKey) ?? false;

      if (isLoggedIn) {
        final userJson = prefs.getString(_userKey);
        if (userJson != null) {
          final userMap = json.decode(userJson);
          _currentUser = models.User.fromJson(userMap);
          _isLoggedIn = true;
        }
      }
    } catch (e) {
      appLog('Error loading user from storage: $e');
      _isLoggedIn = false;
      _currentUser = null;
    }
  }

  // Save user data to local storage
  Future<void> _saveUserToStorage(models.User user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_userKey, json.encode(user.toJson()));
      await prefs.setBool(_isLoggedInKey, true);
    } catch (e) {
      appLog('Error saving user to storage: $e');
    }
  }

  // Login with email and password
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    final client = _supabase;
    if (client == null) {
      lastAuthError = 'ยังไม่ได้ตั้งค่าเซิร์ฟเวอร์ ใช้โหมดทดลองแทน';
      return false;
    }

    try {
      final response = await client.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (response.user != null) {
        lastAuthError = null;
        await _loadUserFromSupabase(response.user!);
        return true;
      }
      lastAuthError = 'อีเมลหรือรหัสผ่านไม่ถูกต้อง';
      return false;
    } catch (e) {
      lastAuthError = thaiAuthMessage(e);
      appLog('Error logging in: ${e.runtimeType}');
      return false;
    }
  }

  // Register new user with Supabase
  /// True after a sign-up that created the account but must wait for the
  /// user to click the confirmation email before they can sign in.
  bool needsEmailConfirmation = false;

  /// Where the reset email link lands. Set PASSWORD_RESET_URL at build time;
  /// the app scheme opens the app on the phone.
  static const String _resetRedirect =
      String.fromEnvironment('PASSWORD_RESET_URL', defaultValue: 'com.uphasia.openlawlingo://reset');

  /// Email a password-reset link. The link opens the web app, which notices
  /// the recovery session and shows the new-password screen.
  Future<bool> sendPasswordReset(String email) async {
    final client = _supabase;
    if (client == null) return false;
    try {
      await client.auth.resetPasswordForEmail(email.trim(), redirectTo: _resetRedirect);
      lastAuthError = null;
      return true;
    } catch (e) {
      lastAuthError = thaiAuthMessage(e);
      return false;
    }
  }

  /// Set a new password for the signed-in (recovery) session.
  Future<bool> updatePassword(String password) async {
    final client = _supabase;
    if (client == null) return false;
    try {
      await client.auth.updateUser(UserAttributes(password: password));
      lastAuthError = null;
      return true;
    } catch (e) {
      lastAuthError = thaiAuthMessage(e);
      return false;
    }
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String name,
  }) async {
    final client = _supabase;
    if (client == null) {
      return startGuest(name: name);
    }

    try {
      final response = await client.auth.signUp(
        email: email,
        password: password,
        data: {'name': name},
      );

      if (response.user != null && response.session == null) {
        // Email confirmation is on: the account exists but cannot be used yet.
        needsEmailConfirmation = true;
        lastAuthError = 'สมัครแล้ว กรุณายืนยันอีเมลที่ส่งไปให้ ก่อนเข้าสู่ระบบ';
        return false;
      }
      needsEmailConfirmation = false;
      if (response.user != null) {
        lastAuthError = null;
        await _loadUserFromSupabase(response.user!);
        return true;
      }
      lastAuthError = 'การสมัครสมาชิกไม่สำเร็จ';
      return false;
    } catch (e) {
      lastAuthError = thaiAuthMessage(e);
      appLog('Error signing up: ${e.runtimeType}');
      return false;
    }
  }

  /// Local-only player for the offline demo: progress stays on the phone.
  Future<bool> startGuest({String name = 'ผู้เล่นทดลอง'}) async {
    final user = models.User(
      id: 'guest_${DateTime.now().millisecondsSinceEpoch}',
      email: '',
      name: name,
      guest: true,
      createdAt: DateTime.now(),
    );
    _currentUser = user;
    _isLoggedIn = true;
    await _saveUserToStorage(user);
    return true;
  }

  // Sign out
  Future<void> signOut() async {
    try {
      // Sign out from Supabase
      await _supabase?.auth.signOut();

      // Clear local storage
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_userKey);
      await prefs.setBool(_isLoggedInKey, false);

      _currentUser = null;
      _isLoggedIn = false;
    } catch (e) {
      appLog('Error signing out: $e');
    }
  }

  /// Permanently deletes the signed-in user's account and data.
  ///
  /// Calls the `delete_my_account()` database function, which removes only the
  /// caller's own profile, progress, attempts and login (App Store requires
  /// in-app deletion). Local data is
  /// wiped afterwards. Returns false, and deletes nothing locally, if the
  /// server call fails, so a network error never looks like a deletion.
  Future<bool> deleteAccount() async {
    if (_currentUser?.guest == true) {
      await clearAllData();
      return true;
    }
    final client = _supabase;
    if (client == null || client.auth.currentUser == null) return false;
    try {
      await client.rpc('delete_my_account');
    } catch (e) {
      appLog('Error deleting account: $e');
      return false;
    }
    await clearAllData();
    return true;
  }

  // Clear all stored data
  Future<void> clearAllData() async {
    try {
      await _supabase?.auth.signOut();

      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      _currentUser = null;
      _isLoggedIn = false;
    } catch (e) {
      appLog('Error clearing data: $e');
    }
  }
}
