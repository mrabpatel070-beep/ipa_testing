import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  UserModel? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;

  // Getters
  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _currentUser != null;
  bool get isAdmin => _currentUser?.isAdmin ?? false;
  bool get isStaff => _currentUser?.isStaff ?? false;
  String? get companyId => _currentUser?.companyId;

  // Initialize auth state
  Future<void> initializeAuth() async {
    User? firebaseUser = _authService.currentUser;
    if (firebaseUser != null) {
      await loadUserData(firebaseUser.uid);
    }
  }

  // Load user data
  Future<void> loadUserData(String uid) async {
    _isLoading = true;
    notifyListeners();

    try {
      _currentUser = await _authService.getUserData(uid);
      _errorMessage = null;
    } catch (e) {
      _errorMessage = 'Failed to load user data';
      _currentUser = null;
    }

    _isLoading = false;
    notifyListeners();
  }

  // Sign in
  Future<bool> signIn({required String email, required String password}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _authService.signIn(
        email: email,
        password: password,
      );

      if (result['success']) {
        _currentUser = result['user'];
        _errorMessage = null;
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = result['message'];
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'An unexpected error occurred';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Register user (Admin only)
  Future<bool> registerUser({
    required String email,
    required String password,
    required String name,
    required String role,
    required String companyId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _authService.registerUser(
        email: email,
        password: password,
        name: name,
        role: role,
        companyId: companyId,
      );

      _errorMessage = result['success'] ? null : result['message'];
      _isLoading = false;
      notifyListeners();

      return result['success'];
    } catch (e) {
      _errorMessage = 'An unexpected error occurred';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Sign out
  Future<void> signOut() async {
    _isLoading = true;
    notifyListeners();

    try {
      await _authService.signOut();
      _currentUser = null;
      _errorMessage = null;
    } catch (e) {
      _errorMessage = 'Failed to sign out';
    }

    _isLoading = false;
    notifyListeners();
  }

  // Reset password
  Future<bool> resetPassword(String email) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _authService.resetPassword(email);
      _errorMessage = result['success'] ? null : result['message'];
      _isLoading = false;
      notifyListeners();
      return result['success'];
    } catch (e) {
      _errorMessage = 'An unexpected error occurred';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Update profile
  Future<bool> updateProfile(String name) async {
    if (_currentUser == null) return false;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _authService.updateUserProfile(
        uid: _currentUser!.uid,
        companyId: _currentUser!.companyId,
        name: name,
      );

      if (result['success']) {
        // Reload user data
        await loadUserData(_currentUser!.uid);
        return true;
      } else {
        _errorMessage = result['message'];
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'An unexpected error occurred';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
