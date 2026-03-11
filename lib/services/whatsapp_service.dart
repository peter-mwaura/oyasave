import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path/path.dart' as path;
import '../models/status_model.dart';

class WhatsAppService {
  static const List<String> _whatsappPaths = [
    // WhatsApp Business paths (priority first since user has Business)
    '/storage/emulated-0/WhatsApp Business/Media/.Statuses',  // User's exact path
    '/storage/emulated/0/Android/media/com.whatsapp.w4b/WhatsApp Business/Media/.Statuses',
    '/storage/emulated/0/WhatsApp Business/Media/.Statuses',
    '/Android/media/com.whatsapp.w4b/WhatsApp Business/Media/.Statuses',
    
    // Regular WhatsApp paths
    '/Android/media/com.whatsapp/WhatsApp/Media/.Statuses',
    '/WhatsApp/Media/.Statuses',
    '/storage/emulated/0/Android/media/com.whatsapp/WhatsApp/Media/.Statuses',
    '/storage/emulated/0/WhatsApp/Media/.Statuses',
    
    // Alternative paths
    '/storage/emulated/0/Android/data/com.whatsapp/WhatsApp/Media/.Statuses',
    '/storage/emulated/0/Android/data/com.whatsapp.w4b/WhatsApp Business/Media/.Statuses',
    '/sdcard/Android/media/com.whatsapp/WhatsApp/Media/.Statuses',
    '/sdcard/WhatsApp/Media/.Statuses',
    '/sdcard/Android/media/com.whatsapp.w4b/WhatsApp Business/Media/.Statuses',
    '/storage/emulated/0/Android/data/com.whatsapp/files/Statuses',
    '/storage/emulated/0/Android/data/com.whatsapp.w4b/files/Statuses',
    '/storage/emulated/0/WhatsApp/Media/WhatsApp Images',
    '/storage/emulated/0/WhatsApp/Media/WhatsApp Video',
    '/storage/emulated/0/WhatsApp/Media/.statuses',
    '/storage/emulated/0/WhatsApp/Media/Statuses',
    '/sdcard/Android/data/com.whatsapp/files/Statuses',
    '/sdcard/Android/data/com.whatsapp.w4b/files/Statuses',
  ];

  static Future<bool> requestStoragePermission() async {
    if (Platform.isAndroid) {
      final androidInfo = await _getAndroidVersion();
      
      if (androidInfo >= 33) {
        // Android 13+ - Use new media permissions
        final imagesPermission = await Permission.photos.request();
        final videosPermission = await Permission.videos.request();
        
        return imagesPermission.isGranted && videosPermission.isGranted;
      } else {
        // Android 12 and below - Use storage permission
        final storagePermission = await Permission.storage.request();
        return storagePermission.isGranted;
      }
    }
    return true; // iOS doesn't need these permissions for this use case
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
      // Try multiple approaches to find the WhatsApp directory
      List<String> possiblePaths = [
        relativePath,
        '/storage/emulated/0$relativePath',
        '/sdcard$relativePath',
      ];
      
      for (String path in possiblePaths) {
        final directory = Directory(path);
        if (await directory.exists()) {
          return directory;
        }
      }
      
      // Try using external storage directory as base
      final externalDir = await getExternalStorageDirectory();
      if (externalDir != null) {
        final fullPath = path.join(externalDir.path.split('Android')[0], relativePath);
        final directory = Directory(fullPath);
        
        if (await directory.exists()) {
          return directory;
        }
      }
    } catch (e) {
      print('Error getting WhatsApp directory: $e');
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
