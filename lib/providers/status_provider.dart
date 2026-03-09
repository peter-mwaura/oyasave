import 'package:flutter/material.dart';
import '../models/status_model.dart';
import '../services/whatsapp_service.dart';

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

  Future<void> requestPermission() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _hasPermission = await WhatsAppService.requestStoragePermission();
      if (_hasPermission) {
        await loadStatuses();
      } else {
        _errorMessage = 'Storage permission is required to access WhatsApp statuses. Please grant permission to continue.';
      }
    } catch (e) {
      _errorMessage = 'Failed to request permission: $e';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadStatuses() async {
    if (!_hasPermission) {
      _errorMessage = 'Storage permission is required to access WhatsApp statuses. Please grant permission to continue.';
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
      
      // If no statuses found, show helpful message
      if (statuses.isEmpty) {
        _errorMessage = 'No WhatsApp statuses found. Make sure WhatsApp has active statuses and try refreshing.';
      }
    } catch (e) {
      _errorMessage = 'Failed to load statuses: $e';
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
