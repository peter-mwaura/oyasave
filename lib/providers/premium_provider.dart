import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PremiumProvider with ChangeNotifier {
  bool _isPremium = false;
  DateTime? _premiumExpiry;
  DateTime? _lastPremiumExpiry;
  Timer? _timer;
  
  static const Duration _cooldownPeriod = Duration(minutes: 5);

  bool get isPremium => _isPremium;
  DateTime? get premiumExpiry => _premiumExpiry;
  int get remainingHours {
    if (_premiumExpiry == null) return 0;
    final difference = _premiumExpiry!.difference(DateTime.now());
    return difference.inHours > 0 ? difference.inHours : 0;
  }

  PremiumProvider() {
    _loadPremiumStatus();
    _startTimer();
  }

  Future<void> _loadPremiumStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final expiryString = prefs.getString('premium_expiry');
      
      if (expiryString != null) {
        _premiumExpiry = DateTime.parse(expiryString);
        _checkPremiumStatus();
      }
    } catch (e) {
      print('Error loading premium status: $e');
    }
  }

  Future<void> _savePremiumStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_premiumExpiry != null) {
        await prefs.setString('premium_expiry', _premiumExpiry!.toIso8601String());
      } else {
        await prefs.remove('premium_expiry');
      }
    } catch (e) {
      print('Error saving premium status: $e');
    }
  }

  void _checkPremiumStatus() {
    final wasPremium = _isPremium;
    _isPremium = _premiumExpiry != null && DateTime.now().isBefore(_premiumExpiry!);
    
    // Call onPremiumExpiry when premium expires
    if (wasPremium && !_isPremium) {
      onPremiumExpiry();
    }
    
    if (wasPremium != _isPremium) {
      notifyListeners();
    }
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      _checkPremiumStatus();
    });
  }

  Future<void> activatePremium({int hours = 3}) async {
    _premiumExpiry = DateTime.now().add(Duration(hours: hours));
    _isPremium = true;
    await _savePremiumStatus();
    notifyListeners();
  }

  // Cooldown management methods
  bool canWatchRewardedAd() {
    if (_lastPremiumExpiry == null) return true;
    
    final timeSinceExpiry = DateTime.now().difference(_lastPremiumExpiry!);
    return timeSinceExpiry >= _cooldownPeriod;
  }

  void onPremiumExpiry() {
    _lastPremiumExpiry = DateTime.now();
  }

  String get premiumStatusText {
    if (_isPremium) {
      final hours = remainingHours;
      if (hours > 24) {
        final days = hours ~/ 24;
        return 'Premium: $days day${days > 1 ? 's' : ''} remaining';
      }
      return 'Premium: $hours hour${hours > 1 ? 's' : ''} remaining';
    }
    return 'Free Version';
  }

  bool canSaveHD() {
    return _isPremium;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
