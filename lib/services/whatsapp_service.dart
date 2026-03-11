import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path/path.dart' as path;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/status_model.dart';

class WhatsAppService {
  // COMPREHENSIVE WhatsApp paths - covers ALL devices and versions
  static const List<String> _whatsappPaths = [
    
    // WHATSAPP BUSINESS - Most common paths (priority)
    '/storage/emulated-0/WhatsApp Business/Media/.Statuses',  // User's device
    '/storage/emulated/0/WhatsApp Business/Media/.Statuses',  // Standard
    '/storage/emulated/0/Android/media/com.whatsapp.w4b/WhatsApp Business/Media/.Statuses',
    '/storage/emulated/0/Android/data/com.whatsapp.w4b/WhatsApp Business/Media/.Statuses',
    '/Android/media/com.whatsapp.w4b/WhatsApp Business/Media/.Statuses',
    '/Android/data/com.whatsapp.w4b/WhatsApp Business/Media/.Statuses',
    '/sdcard/WhatsApp Business/Media/.Statuses',
    '/sdcard/Android/media/com.whatsapp.w4b/WhatsApp Business/Media/.Statuses',
    '/sdcard/Android/data/com.whatsapp.w4b/WhatsApp Business/Media/.Statuses',
    
    // NORMAL WHATSAPP - Most common paths
    '/storage/emulated-0/WhatsApp/Media/.Statuses',  // User's device format
    '/storage/emulated/0/WhatsApp/Media/.Statuses',  // Standard
    '/storage/emulated/0/Android/media/com.whatsapp/WhatsApp/Media/.Statuses',
    '/storage/emulated/0/Android/data/com.whatsapp/WhatsApp/Media/.Statuses',
    '/Android/media/com.whatsapp/WhatsApp/Media/.Statuses',
    '/Android/data/com.whatsapp/WhatsApp/Media/.Statuses',
    '/sdcard/WhatsApp/Media/.Statuses',
    '/sdcard/Android/media/com.whatsapp/WhatsApp/Media/.Statuses',
    '/sdcard/Android/data/com.whatsapp/WhatsApp/Media/.Statuses',
    
    // ALTERNATIVE PATHS - Different device manufacturers
    '/storage/emulated-0/WhatsApp/Media/WhatsApp Images',
    '/storage/emulated-0/WhatsApp/Media/WhatsApp Video',
    '/storage/emulated-0/WhatsApp/Media/.statuses',
    '/storage/emulated-0/WhatsApp/Media/Statuses',
    '/storage/emulated-0/Android/data/com.whatsapp/files/Statuses',
    '/storage/emulated-0/Android/data/com.whatsapp.w4b/files/Statuses',
    '/sdcard/Android/data/com.whatsapp/files/Statuses',
    '/sdcard/Android/data/com.whatsapp.w4b/files/Statuses',
    
    // LEGACY PATHS - Older Android versions
    '/storage/emulated/legacy/WhatsApp/Media/.Statuses',
    '/storage/emulated/legacy/WhatsApp Business/Media/.Statuses',
    '/storage/WhatsApp/Media/.Statuses',
    '/storage/WhatsApp Business/Media/.Statuses',
    
    // MANUFACTURER SPECIFIC - Samsung, Xiaomi, etc.
    '/storage/emulated/0/Android/data/com.whatsapp.w4b/files/Statuses',
    '/storage/emulated/0/Android/data/com.whatsapp/files/Statuses',
    '/sdcard/Android/obb/com.whatsapp/files/Statuses',
    '/sdcard/Android/obb/com.whatsapp.w4b/files/Statuses',
  ];

  static Future<bool> requestStoragePermission() async {
    if (Platform.isAndroid) {
      // Check if we previously granted permissions
      final prefs = await SharedPreferences.getInstance();
      bool previouslyGranted = prefs.getBool('storage_permission_granted') ?? false;
      
      print('🔐 Permission Check - Previously granted: $previouslyGranted');
      
      if (previouslyGranted) {
        // Verify we still have permission
        bool hasAnyPermission = false;
        List<Permission> permissionsToCheck = [
          Permission.photos,
          Permission.videos,
          Permission.audio,
          Permission.storage,
          Permission.manageExternalStorage,
        ];
        
        for (Permission permission in permissionsToCheck) {
          final status = await permission.status;
          print('🔐 Checking ${permission.toString()}: ${status.toString()}');
          if (status.isGranted) {
            hasAnyPermission = true;
            break;
          }
        }
        
        if (hasAnyPermission) {
          print('🔐 Permission still valid, skipping dialog');
          return true; // Permission still valid, skip dialog
        } else {
          // Permission was revoked, reset state
          print('🔐 Permission was revoked, resetting state');
          await prefs.setBool('storage_permission_granted', false);
        }
      }
      
      // ADDITIONAL CHECK: Try to get permission status without requesting
      try {
        bool hasAnyPermission = false;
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
            hasAnyPermission = true;
            break;
          }
        }
        
        if (hasAnyPermission) {
          print('🔐 Found existing permission on second check, saving state');
          await prefs.setBool('storage_permission_granted', true);
          return true;
        }
      } catch (e) {
        print('🔐 Error checking permissions: $e');
      }
      
      print('🔐 No permissions found, requesting permissions');
      // Only request if no permissions are granted
      List<Permission> permissionsToRequest = [
        Permission.storage,
        Permission.photos,
        Permission.videos,
        Permission.manageExternalStorage,
      ];
      
      Map<Permission, PermissionStatus> statuses = await permissionsToRequest.request();
      bool hasPermission = statuses.values.any((status) => status.isGranted);
      
      if (hasPermission) {
        print('🔐 Permission granted by user, saving state');
        await prefs.setBool('storage_permission_granted', true);
      } else {
        print('🔐 Permission denied by user, saving state');
        await prefs.setBool('storage_permission_granted', false);
      }
      
      return hasPermission;
    }
    return true; // iOS doesn't need these permissions
  }

  static Future<int> _getAndroidVersion() async {
    // This is a simplified version - in production you'd use device_info_plus
    return 33; // Assume Android 13 for now
  }

  static Future<List<StatusModel>> getStatuses() async {
    List<StatusModel> statuses = [];
    
    for (String whatsappPath in _whatsappPaths) {
      try {
        final directory = await _getWhatsAppDirectory(whatsappPath);
        if (directory != null) {
          final folderStatuses = await _scanDirectory(directory);
          statuses.addAll(folderStatuses);
        }
      } catch (e) {
        // Continue with other paths if one fails
        continue;
      }
    }
    
    // Remove duplicates (same file from different paths)
    final uniqueStatuses = <String, StatusModel>{};
    for (final status in statuses) {
      uniqueStatuses[status.fileName] = status;
    }
    final finalStatuses = uniqueStatuses.values.toList();
    
    // Sort by modified date (newest first)
    finalStatuses.sort((a, b) => b.modifiedDate.compareTo(a.modifiedDate));
    
    return finalStatuses;
  }

  static Future<Directory?> _getWhatsAppDirectory(String relativePath) async {
    try {
      // Try multiple path variations for this relative path
      List<String> possiblePaths = [
        relativePath,  // Direct path
        '/storage/emulated-0$relativePath',  // User's device format
        '/storage/emulated/0$relativePath',  // Standard format
        '/sdcard$relativePath',  // Alternative format
        '/storage$relativePath',  // Base storage
      ];
      
      for (String path in possiblePaths) {
        final directory = Directory(path);
        
        try {
          final exists = await directory.exists();
          
          if (exists) {
            // Verify we can access and list files
            try {
              final files = await directory.list().toList();
              
              if (files.isNotEmpty) {
                return directory;
              }
            } catch (e) {
              // Even if listing fails, return the directory
              return directory;
            }
          }
        } catch (e) {
          // Continue with next path
          continue;
        }
      }
      
      // Try using external storage directory as base
      try {
        final externalDir = await getExternalStorageDirectory();
        if (externalDir != null) {
          final fullPath = path.join(externalDir.path.split('Android')[0], relativePath);
          final directory = Directory(fullPath);
          
          if (await directory.exists()) {
            return directory;
          }
        }
      } catch (e) {
        // Continue and return null
      }
    } catch (e) {
      // Return null on any error
    }
    
    return null;
  }

  static Future<List<StatusModel>> _scanDirectory(Directory directory) async {
    List<StatusModel> statuses = [];
    
    try {
      final files = await directory.list().toList();
      
      for (FileSystemEntity entity in files) {
        if (entity is File) {
          final fileName = path.basename(entity.path);
          final extension = path.extension(fileName).toLowerCase();
          
          if (_isValidStatusFile(extension)) {
            final stat = await entity.stat();
            final type = _isImageFile(extension) ? 'image' : 'video';
            
            statuses.add(StatusModel(
              id: entity.path,
              path: entity.path,
              fileName: fileName,
              type: type,
              modifiedDate: stat.modified,
              size: stat.size,
            ));
          }
        }
      }
    } catch (e) {
      print('Error scanning directory: $e');
    }
    
    return statuses;
  }

  static bool _isValidStatusFile(String extension) {
    return _isImageFile(extension) || _isVideoFile(extension);
  }

  static bool _isImageFile(String extension) {
    return ['.jpg', '.jpeg', '.png', '.gif', '.webp'].contains(extension);
  }

  static bool _isVideoFile(String extension) {
    return ['.mp4', '.3gp', '.mov', '.avi'].contains(extension);
  }

  static Future<bool> saveStatus(StatusModel status) async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final saveDir = status.isImage 
          ? Directory(path.join(appDir.path, 'OyaSave', 'Images'))
          : Directory(path.join(appDir.path, 'OyaSave', 'Videos'));
      
      if (!await saveDir.exists()) {
        await saveDir.create(recursive: true);
      }
      
      final sourceFile = File(status.path);
      final destinationPath = path.join(saveDir.path, status.fileName);
      final destinationFile = File(destinationPath);
      
      if (await destinationFile.exists()) {
        // Generate unique filename if already exists
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final nameWithoutExt = path.basenameWithoutExtension(status.fileName);
        final ext = path.extension(status.fileName);
        final newFileName = '${nameWithoutExt}_$timestamp$ext';
        final newDestinationPath = path.join(saveDir.path, newFileName);
        await sourceFile.copy(newDestinationPath);
      } else {
        await sourceFile.copy(destinationPath);
      }
      
      return true;
    } catch (e) {
      print('Error saving status: $e');
      return false;
    }
  }

  static Future<List<StatusModel>> getSavedStatuses() async {
    List<StatusModel> savedStatuses = [];
    
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final imagesDir = Directory(path.join(appDir.path, 'OyaSave', 'Images'));
      final videosDir = Directory(path.join(appDir.path, 'OyaSave', 'Videos'));
      
      if (await imagesDir.exists()) {
        final images = await _scanDirectory(imagesDir);
        savedStatuses.addAll(images);
      }
      
      if (await videosDir.exists()) {
        final videos = await _scanDirectory(videosDir);
        savedStatuses.addAll(videos);
      }
      
      // Sort by modified date (newest first)
      savedStatuses.sort((a, b) => b.modifiedDate.compareTo(a.modifiedDate));
      
    } catch (e) {
      print('Error loading saved statuses: $e');
    }
    
    return savedStatuses;
  }

  static Future<bool> deleteSavedStatus(StatusModel status) async {
    try {
      final file = File(status.path);
      if (await file.exists()) {
        await file.delete();
        return true;
      }
      return false;
    } catch (e) {
      print('Error deleting saved status: $e');
      return false;
    }
  }
}
