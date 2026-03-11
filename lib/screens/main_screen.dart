import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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
    
    // First, request permission
    await statusProvider.requestPermission();
    
    // If permission granted, load statuses
    if (statusProvider.hasPermission) {
      statusProvider.loadStatuses();
    }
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
                          'Watch ads to unlock HD saves for 12 hours',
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
    );
  }

  Widget _buildStatusGrid(String type) {
    return Consumer<StatusProvider>(
      builder: (context, statusProvider, child) {
        final statuses = type == 'image' 
          ? statusProvider.imageStatuses 
          : statusProvider.videoStatuses;

        // Debug panel
        if (statusProvider.errorMessage != null) {
          return Column(
            children: [
              _buildDebugPanel(statusProvider),
              _buildErrorWidget(statusProvider.errorMessage!, statusProvider),
            ],
          );
        }

        if (statusProvider.isLoading) {
          return Column(
            children: [
              _buildDebugPanel(statusProvider),
              const Center(
                child: CircularProgressIndicator(color: AppTheme.primaryOrange),
              ),
            ],
          );
        }

        if (statuses.isEmpty) {
          return Column(
            children: [
              _buildDebugPanel(statusProvider),
              _buildEmptyWidget(type),
            ],
          );
        }

        return Column(
          children: [
            _buildDebugPanel(statusProvider),
            Expanded(
              child: StatusGrid(
                statuses: statuses,
                onStatusTap: (status) => _navigateToPreview(status),
                adProvider: Provider.of<AdProvider>(context, listen: false),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDebugPanel(StatusProvider statusProvider) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 8),
      color: Colors.black87,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '🌍 OYASAVE - UNIVERSAL WHATSAPP DETECTION',
            style: TextStyle(
              color: Colors.green,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '🔐 Permission: ${statusProvider.hasPermission ? "✅ GRANTED (Persistent)" : "❌ DENIED"}',
            style: const TextStyle(color: Colors.white, fontSize: 12),
          ),
          Text(
            '🔄 Loading: ${statusProvider.isLoading ? "⏳ YES" : "✅ NO"}',
            style: const TextStyle(color: Colors.white, fontSize: 12),
          ),
          Text(
            '📸 Image Statuses: ${statusProvider.imageStatuses.length}',
            style: const TextStyle(color: Colors.white, fontSize: 12),
          ),
          Text(
            '🎥 Video Statuses: ${statusProvider.videoStatuses.length}',
            style: const TextStyle(color: Colors.white, fontSize: 12),
          ),
          if (statusProvider.errorMessage != null)
            Text(
              '❌ Error: ${statusProvider.errorMessage}',
              style: const TextStyle(color: Colors.red, fontSize: 11),
            ),
          const SizedBox(height: 8),
          const Text(
            '🔍 AUTO-DETECTING: WhatsApp + WhatsApp Business',
            style: TextStyle(color: Colors.cyan, fontSize: 10),
          ),
          const Text(
            '📱 SCANNING: 40+ universal paths for all devices',
            style: TextStyle(color: Colors.yellow, fontSize: 10),
          ),
          const SizedBox(height: 8),
          const Text(
            '💡 PERMISSION PERSISTENCE: Granted permissions remembered',
            style: TextStyle(color: Colors.green, fontSize: 10),
          ),
          const Text(
            '📱 No re-prompting after first grant',
            style: TextStyle(color: Colors.white, fontSize: 9),
          ),
          const SizedBox(height: 8),
          const Text(
            '🔧 MANUAL OVERRIDE (if auto-detect fails):',
            style: TextStyle(color: Colors.orange, fontSize: 10),
          ),
          const Text(
            'Copy this path and set in app settings:',
            style: TextStyle(color: Colors.white, fontSize: 9),
          ),
          const Text(
            '/storage/emulated-0/WhatsApp Business/Media/.Statuses',
            style: TextStyle(
              color: Colors.green, 
              fontSize: 9,
              fontFamily: 'monospace',
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            '📋 LOGS: Use adb logcat | grep "�\|✅\|❌" for details',
            style: TextStyle(color: Colors.orange, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _buildSavedGrid() {
    return Consumer<StatusProvider>(
      builder: (context, statusProvider, child) {
        if (statusProvider.isLoading) {
          return Column(
            children: [
              _buildDebugPanel(statusProvider),
              const Center(
                child: CircularProgressIndicator(color: AppTheme.primaryOrange),
              ),
            ],
          );
        }

        if (statusProvider.savedStatuses.isEmpty) {
          return Column(
            children: [
              _buildDebugPanel(statusProvider),
              _buildEmptySavedWidget(),
            ],
          );
        }

        return Column(
          children: [
            _buildDebugPanel(statusProvider),
            Expanded(
              child: StatusGrid(
                statuses: statusProvider.savedStatuses,
                onStatusTap: (status) => _navigateToPreview(status),
                adProvider: Provider.of<AdProvider>(context, listen: false),
                showSavedOptions: true,
              ),
            ),
          ],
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

  void _navigateToPreview(dynamic status) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => PreviewScreen(status: status),
      ),
    );
  }

  void _showRewardedAd() {
    final adProvider = Provider.of<AdProvider>(context, listen: false);
    final premiumProvider = Provider.of<PremiumProvider>(context, listen: false);
    
    adProvider.showRewardedAd(() {
      premiumProvider.activatePremium(hours: 12);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Premium activated for 12 hours!'),
          backgroundColor: Colors.green,
        ),
      );
    });
  }
}
