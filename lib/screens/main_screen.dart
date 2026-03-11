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

        // Debug panel - REMOVED for clean production
        if (statusProvider.errorMessage != null && !statusProvider.isLoading) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _buildErrorWidget(statusProvider.errorMessage!, statusProvider),
            ),
          );
        }

        if (statusProvider.isLoading) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(
                  valueColor: const Color(0xFF6B35),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Loading WhatsApp statuses...',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          );
        }

        if (statuses.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.photo_library_outlined,
                  color: Colors.white54,
                  size: 64,
                ),
                const SizedBox(height: 16),
                const Text(
                  'No WhatsApp statuses found',
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Make sure WhatsApp has active statuses',
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    statusProvider.refreshStatuses();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6B35),
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Refresh'),
                ),
              ],
            ),
          );
        }

        return Column(
          children: [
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
            '🌍 OYASAVE - WhatsApp Status Saver',
            style: TextStyle(
              color: Colors.green,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '🔐 Permission: ${statusProvider.hasPermission ? "✅ Granted" : "❌ Denied"}',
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
          ),
        }

        return RefreshIndicator(
          onRefresh: () async {
            await statusProvider.refreshStatuses();
          },
          child: GridView.builder(
            padding: const EdgeInsets.all(8),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 0.8,
            ),
            itemCount: statuses.length,
            itemBuilder: (context, index) {
              final status = statuses[index];
              return GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => PreviewScreen(status: status),
                    ),
                  );
                },
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(
                      children: [
                        if (status.isVideo)
                          Container(
                            width: double.infinity,
                            height: double.infinity,
                            color: Colors.black.withOpacity(0.3),
                            child: const Center(
                              child: Icon(
                                Icons.play_circle_outline,
                                color: Colors.white,
                                size: 32,
                              ),
                            ),
                          ),
                        Image.file(
                          File(status.filePath),
                          width: double.infinity,
                          height: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              color: Colors.grey[300],
                              child: const Center(
                                child: Icon(
                                  Icons.broken_image,
                                  color: Colors.grey[600],
                                  size: 32,
                                ),
                              ),
                            );
                          },
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: GestureDetector(
                            onTap: () async {
                              await _showActionDialog(context, status);
                            },
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.6),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.more_vert,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildSavedGrid() {
    return Consumer<StatusProvider>(
      builder: (context, statusProvider, child) {
        if (statusProvider.isLoading) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(
                  valueColor: const Color(0xFF6B35),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Loading saved statuses...',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          );
        }

        if (statusProvider.savedStatuses.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.save_outlined,
                  color: Colors.white54,
                  size: 64,
                ),
                const SizedBox(height: 16),
                const Text(
                  'No saved statuses yet',
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Save WhatsApp statuses to see them here',
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            await statusProvider.refreshStatuses();
          },
          child: GridView.builder(
            padding: const EdgeInsets.all(8),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 0.8,
            ),
            itemCount: statusProvider.savedStatuses.length,
            itemBuilder: (context, index) {
              final status = statusProvider.savedStatuses[index];
              return GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => PreviewScreen(status: status),
                    ),
                  );
                },
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(
                      children: [
                        if (status.isVideo)
                          Container(
                            width: double.infinity,
                            height: double.infinity,
                            color: Colors.black.withOpacity(0.3),
                            child: const Center(
                              child: Icon(
                                Icons.play_circle_outline,
                                color: Colors.white,
                                size: 32,
                              ),
                            ),
                          ),
                        Image.file(
                          File(status.filePath),
                          width: double.infinity,
                          height: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              color: Colors.grey[300],
                              child: const Center(
                                child: Icon(
                                  Icons.broken_image,
                                  color: Colors.grey[600],
                                  size: 32,
                                ),
                              ),
                            );
                          },
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: GestureDetector(
                            onTap: () async {
                              await _showSavedActionDialog(context, status);
                            },
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.6),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.more_vert,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
