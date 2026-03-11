import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path/path.dart' as path;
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
      // Try multiple permission approaches for maximum compatibility
      List<Permission> permissions = [];
      
      // Android 13+ (API 33+) needs media permissions
      permissions.add(Permission.photos);
      permissions.add(Permission.videos);
      permissions.add(Permission.audio);
      
      // Android 12 and below needs storage permission
      permissions.add(Permission.storage);
      
      // Additional permissions for better access
      permissions.add(Permission.manageExternalStorage);
      
      print('Requesting permissions: ${permissions.map((p) => p.toString()).toList()}');
      
      // Request all permissions
      Map<Permission, PermissionStatus> statuses = await permissions.request();
      
      // Check if we have at least one of the required permissions
      bool hasPermission = statuses[Permission.photos]?.isGranted == true ||
                          statuses[Permission.videos]?.isGranted == true ||
                          statuses[Permission.storage]?.isGranted == true ||
                          statuses[Permission.manageExternalStorage]?.isGranted == true;
      
      print('Permission granted: $hasPermission');
      print('Permission statuses: $statuses');
      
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
    
    print('Starting to scan for WhatsApp statuses...');
    
    for (String whatsappPath in _whatsappPaths) {
      try {
        print('Trying path: $whatsappPath');
        final directory = await _getWhatsAppDirectory(whatsappPath);
        if (directory != null) {
          print('Found directory: ${directory.path}');
          final folderStatuses = await _scanDirectory(directory);
          print('Found ${folderStatuses.length} statuses in ${directory.path}');
          statuses.addAll(folderStatuses);
        } else {
          print('Directory not found: $whatsappPath');
        }
      } catch (e) {
        print('Error scanning $whatsappPath: $e');
      }
    }
    
    print('Total statuses found: ${statuses.length}');
    
    // Sort by modified date (newest first)
    statuses.sort((a, b) => b.modifiedDate.compareTo(a.modifiedDate));
    
    return statuses;
  }

  static Future<Directory?> _getWhatsAppDirectory(String relativePath) async {
    try {
      print('🔍 CHECKING PATH: $relativePath');
      
      // Try multiple path variations for this relative path
      List<String> possiblePaths = [
        relativePath,  // Direct path
        '/storage/emulated-0$relativePath',  // User's device format
        '/storage/emulated/0$relativePath',  // Standard format
        '/sdcard$relativePath',  // Alternative format
        '/storage$relativePath',  // Base storage
      ];
      
      for (String path in possiblePaths) {
        print('🔎 TRYING: $path');
        final directory = Directory(path);
        
        try {
          final exists = await directory.exists();
          print('📁 EXISTS: $exists');
          
          if (exists) {
            print('✅ FOUND DIRECTORY: $path');
            
            // Verify we can access and list files
            try {
              final files = await directory.list().toList();
              print('📂 FILES COUNT: ${files.length}');
              
              if (files.isNotEmpty) {
                print('📋 SAMPLE FILES:');
                for (var file in files.take(3)) {
                  print('   - ${file.path}');
                }
                print('✅ SUCCESS: Directory accessible with files');
                return directory;
              } else {
                print('⚠️  WARNING: Directory exists but empty');
                return directory; // Still return, might be temporary
              }
            } catch (e) {
              print('❌ ERROR listing files: $e');
              print('⚠️  Returning directory anyway (might be permission issue)');
              return directory;
            }
          }
        } catch (e) {
          print('❌ ERROR checking path $path: $e');
        }
      }
      
      // Try using external storage directory as base
      try {
        final externalDir = await getExternalStorageDirectory();
        if (externalDir != null) {
          final fullPath = path.join(externalDir.path.split('Android')[0], relativePath);
          print('🔎 TRYING EXTERNAL: $fullPath');
          final directory = Directory(fullPath);
          
          if (await directory.exists()) {
            print('✅ FOUND EXTERNAL: $fullPath');
            return directory;
          }
        }
      } catch (e) {
        print('❌ ERROR with external storage: $e');
      }
      
    } catch (e) {
      print('❌ FATAL ERROR getting WhatsApp directory: $e');
    }
    
    print('❌ NO DIRECTORY FOUND for: $relativePath');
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
