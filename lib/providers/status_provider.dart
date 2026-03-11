import 'package:flutter/material.dart';
import 'dart:io';
import '../models/status_model.dart';
import '../services/whatsapp_service.dart';
import 'package:permission_handler/permission_handler.dart';

class StatusProvider with ChangeNotifier {
  List<StatusModel> _imageStatuses = [];
  List<StatusModel> _videoStatuses = [];
  List<StatusModel> _savedStatuses = [];
  bool _isLoading = false;
  bool _hasPermission = false;
  String? _errorMessage;

  List<StatusModel> get imageStatuses => _imageStatuses;
  List<StatusModel> get videoStatuses => _videoStatuses;
  List<StatusModel> get savedStatuses => _savedStatuses;
  bool get isLoading => _isLoading;
  bool get hasPermission => _hasPermission;
  String? get errorMessage => _errorMessage;

  Future<bool> checkPermissionStatus() async {
    // This method should ONLY check permissions, NEVER request them
    if (Platform.isAndroid) {
      try {
        // Check individual permissions without requesting
        List<Permission> permissionsToCheck = [
          Permission.photos,
          Permission.videos,
          Permission.audio,
          Permission.storage,
          Permission.manageExternalStorage,
        ];
        
        for (Permission permission in permissionsToCheck) {
          final status = await permission.status;
          if (status.isGranted) {
            print('🔐 Permission check: ${permission.toString()} is granted');
            return true; // Found at least one granted permission
          }
        }
        
        print('🔐 Permission check: No permissions granted');
        return false; // No permissions found
      } catch (e) {
        print('🔐 Permission check error: $e');
        return false;
      }
    }
    return true; // iOS doesn't need these permissions
  }

  Future<void> requestPermission() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _hasPermission = await WhatsAppService.requestStoragePermission();
      
      if (_hasPermission) {
        await loadStatuses();
      } else {
        _errorMessage = '❌ Storage permission required. OyaSave needs storage access to read WhatsApp statuses.\n\nPlease:\n• Grant storage permission when prompted\n• Ensure WhatsApp has active statuses\n• Try refreshing the app';
      }
    } catch (e) {
      _errorMessage = '❌ Failed to check permission: $e\n\nPlease try:\n• Restarting the app\n• Checking app settings';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadStatuses() async {
    if (!_hasPermission) {
      _errorMessage = '❌ Storage permission required. Please grant permission first.';
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final statuses = await WhatsAppService.getStatuses();
      
      _imageStatuses = statuses.where((s) => s.isImage).toList();
      _videoStatuses = statuses.where((s) => s.isVideo).toList();
      
      await _loadSavedStatuses();
      
      if (statuses.isEmpty) {
        _errorMessage = '⚠️ No WhatsApp statuses found.\n\nMake sure:\n• WhatsApp has active statuses\n• WhatsApp is installed and updated\n• Storage permission is granted\n• Try refreshing the app\n\n💡 Tip: Statuses appear after viewing them in WhatsApp';
      } else {
        _errorMessage = null; // Clear any previous error
      }
    } catch (e) {
      _errorMessage = '❌ Failed to load statuses: $e\n\nTry:\n• Granting storage permission\n• Restarting the app\n• Checking WhatsApp has statuses';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> refreshStatuses() async {
    await loadStatuses();
  }

  Future<void> _loadSavedStatuses() async {
    try {
      final saved = await WhatsAppService.getSavedStatuses();
      _savedStatuses = saved;
    } catch (e) {
      print('Error loading saved statuses: $e');
    }
  }

  Future<bool> saveStatus(StatusModel status) async {
    try {
      final success = await WhatsAppService.saveStatus(status);
      if (success) {
        await _loadSavedStatuses();
      }
      return success;
    } catch (e) {
      _errorMessage = 'Failed to save status: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteSavedStatus(StatusModel status) async {
    try {
      final success = await WhatsAppService.deleteSavedStatus(status);
      if (success) {
        _savedStatuses.removeWhere((s) => s.id == status.id);
        notifyListeners();
      }
      return success;
    } catch (e) {
      _errorMessage = 'Failed to delete saved status: $e';
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
