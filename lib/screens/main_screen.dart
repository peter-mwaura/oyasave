import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../providers/status_provider.dart';
import '../providers/ad_provider.dart';
import '../providers/premium_provider.dart';
import '../utils/theme.dart';
import '../widgets/status_grid.dart';
import '../widgets/banner_ad_widget.dart';
import 'preview_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with TickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeApp();
    });
  }

  Future<void> _initializeApp() async {
    final statusProvider = Provider.of<StatusProvider>(context, listen: false);
    final adProvider = Provider.of<AdProvider>(context, listen: false);
    
    print('🔐 App initialization started');
    
    // Reset ad session on app start
    adProvider.resetSession();
    
    // Check if we already have permission BEFORE requesting
    bool hasPermission = await statusProvider.checkPermissionStatus();
    
    if (hasPermission) {
      // Permission already granted, skip dialog and load statuses directly
      print('🔐 Permission already granted, skipping dialog and loading statuses');
      await statusProvider.loadStatuses();
    } else {
      // First time or permission revoked, show permission dialog
      print('🔐 No permission found, showing permission dialog');
      await statusProvider.requestPermission();
      
      // If permission granted after request, load statuses
      if (statusProvider.hasPermission) {
        print('🔐 Permission granted by user, loading statuses');
        await statusProvider.loadStatuses();
      } else {
        print('🔐 Permission denied by user');
      }
    }
    
    print('🔐 App initialization completed');
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('OyaSave'),
        backgroundColor: AppTheme.primaryOrange,
        foregroundColor: Colors.white,
        elevation: 2,
        actions: [
          Consumer<PremiumProvider>(
            builder: (context, premiumProvider, child) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: premiumProvider.isPremium ? Colors.green : Colors.grey,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  premiumProvider.premiumStatusText,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              Provider.of<StatusProvider>(context, listen: false).refreshStatuses();
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Images'),
            Tab(text: 'Videos'),
            Tab(text: 'Saved'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Premium status bar
          Consumer<PremiumProvider>(
            builder: (context, premiumProvider, child) {
              if (!premiumProvider.isPremium) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  color: AppTheme.lightOrange.withOpacity(0.2),
                  child: Row(
                    children: [
                      const Icon(Icons.lock, color: AppTheme.deepPurple, size: 20),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Watch ads to unlock HD saves for 3 hours',
                          style: TextStyle(
                            color: AppTheme.deepPurple,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _showRewardedAd,
                        style: TextButton.styleFrom(
                          backgroundColor: AppTheme.deepPurple,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: const Text('Watch Ad'),
                      ),
                    ],
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
          
          // Tab content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildStatusGrid('image'),
                _buildStatusGrid('video'),
                _buildSavedGrid(),
              ],
            ),
          ),
          
          // Banner ad
          const BannerAdWidget(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _shareOyaSaveApp,
        backgroundColor: AppTheme.primaryOrange,
        icon: const Icon(Icons.share, size: 20),
        label: const Text(
          'Share App',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        tooltip: 'Share OyaSave with friends',
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  void _shareOyaSaveApp() async {
    final shareMessage = '''
🚀 Found this amazing WhatsApp status saver app! OyaSave lets you save all your favorite statuses perfectly. 📱✨

✅ Free forever
✅ HD quality saves  
✅ Works with all WhatsApp versions
✅ No ads interrupting your experience

Download now: https://oyasave-website.netlify.app

#WhatsApp #StatusSaver #Kenya #FreeApp #OyaSave
''';
    
    await Share.share(
      shareMessage,
      subject: 'OyaSave - WhatsApp Status Saver',
    );
  }

  Widget _buildStatusGrid(String type) {
    return Consumer<StatusProvider>(
      builder: (context, statusProvider, child) {
        final statuses = type == 'image' 
          ? statusProvider.imageStatuses 
          : statusProvider.videoStatuses;

        if (statusProvider.isLoading) {
          return const Center(
            child: CircularProgressIndicator(color: AppTheme.primaryOrange),
          );
        }

        if (statusProvider.errorMessage != null) {
          return _buildErrorWidget(statusProvider.errorMessage!, statusProvider);
        }

        if (statuses.isEmpty) {
          return _buildEmptyWidget(type);
        }

        return StatusGrid(
          statuses: statuses,
          onStatusTap: (status) => _navigateToPreview(status),
          adProvider: Provider.of<AdProvider>(context, listen: false),
        );
      },
    );
  }

  Widget _buildSavedGrid() {
    return Consumer<StatusProvider>(
      builder: (context, statusProvider, child) {
        if (statusProvider.isLoading) {
          return const Center(
            child: CircularProgressIndicator(color: AppTheme.primaryOrange),
          );
        }

        if (statusProvider.savedStatuses.isEmpty) {
          return _buildEmptySavedWidget();
        }

        return StatusGrid(
          statuses: statusProvider.savedStatuses,
          onStatusTap: (status) => _navigateToPreview(status, isSavedItem: true),
          adProvider: Provider.of<AdProvider>(context, listen: false),
          showSavedOptions: true,
        );
      },
    );
  }

  Widget _buildErrorWidget(String error, StatusProvider statusProvider) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.red,
            ),
            const SizedBox(height: 16),
            Text(
              'Something went wrong',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              style: const TextStyle(fontSize: 16, color: Colors.black54),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                statusProvider.clearError();
                statusProvider.refreshStatuses();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryOrange,
                foregroundColor: Colors.white,
              ),
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyWidget(String type) {
    final isImage = type == 'image';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isImage ? Icons.image_not_supported : Icons.videocam_off,
              size: 80,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'No ${isImage ? 'images' : 'videos'} found',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black54,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Make sure WhatsApp has statuses and try refreshing',
              style: TextStyle(fontSize: 16, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                Provider.of<StatusProvider>(context, listen: false).refreshStatuses();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryOrange,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptySavedWidget() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.bookmark_border,
              size: 80,
              color: Colors.grey,
            ),
            const SizedBox(height: 16),
            const Text(
              'No saved statuses yet',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black54,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Save your first WhatsApp status to see it here',
              style: TextStyle(fontSize: 16, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                _tabController.animateTo(0); // Switch to Images tab
              },
              icon: const Icon(Icons.photo_library),
              label: const Text('Browse Statuses'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryOrange,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _navigateToPreview(dynamic status, {bool isSavedItem = false}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => PreviewScreen(status: status, isSavedItem: isSavedItem),
      ),
    );
  }

  void _showRewardedAd() {
    final adProvider = Provider.of<AdProvider>(context, listen: false);
    final premiumProvider = Provider.of<PremiumProvider>(context, listen: false);
    
    adProvider.showRewardedAd(() {
      premiumProvider.activatePremium(hours: 3);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Premium activated for 3 hours!'),
          backgroundColor: Colors.green,
        ),
      );
    });
  }
}
