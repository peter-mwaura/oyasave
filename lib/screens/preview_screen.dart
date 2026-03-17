import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import 'package:share_plus/share_plus.dart';
import '../models/status_model.dart';
import '../providers/status_provider.dart';
import '../providers/ad_provider.dart';
import '../providers/premium_provider.dart';
import '../utils/theme.dart';

class PreviewScreen extends StatefulWidget {
  final StatusModel status;
  final bool isSavedItem;

  const PreviewScreen({
    super.key,
    required this.status,
    this.isSavedItem = false,
  });

  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  VideoPlayerController? _videoController;
  bool _isPlaying = false;
  bool _isSaving = false;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    if (widget.status.isVideo) {
      _initializeVideoPlayer();
    }
  }

  void _initializeVideoPlayer() {
    _videoController = VideoPlayerController.file(File(widget.status.path))
      ..initialize().then((_) {
        setState(() {});
        _videoController!.play();
        _isPlaying = true;
      });

    _videoController!.addListener(() {
      if (_videoController!.value.isPlaying != _isPlaying) {
        setState(() {
          _isPlaying = _videoController!.value.isPlaying;
        });
      }
    });
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Media content
          Positioned.fill(
            child: _buildMediaContent(),
          ),
          
          // Top bar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _buildTopBar(),
          ),
          
          // Bottom controls
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _buildBottomControls(),
          ),
        ],
      ),
    );
  }

  Widget _buildMediaContent() {
    if (widget.status.isVideo && _videoController != null) {
      if (_videoController!.value.isInitialized) {
        return Center(
          child: AspectRatio(
            aspectRatio: _videoController!.value.aspectRatio,
            child: VideoPlayer(_videoController!),
          ),
        );
      } else {
        return const Center(
          child: CircularProgressIndicator(color: AppTheme.primaryOrange),
        );
      }
    } else {
      return Image.file(
        File(widget.status.path),
        fit: BoxFit.contain,
      );
    }
  }

  Widget _buildTopBar() {
    return SafeArea(
      child: Container(
        height: 60,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back, color: Colors.white, size: 28),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.5),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                widget.status.fileSize,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomControls() {
    return Container(
      height: 120,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            Colors.black.withOpacity(0.8),
            Colors.transparent,
          ],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Play/Pause button for videos
              if (widget.status.isVideo)
                _buildControlButton(
                  icon: _isPlaying ? Icons.pause : Icons.play_arrow,
                  label: _isPlaying ? 'Pause' : 'Play',
                  onPressed: _togglePlayPause,
                ),
              
              // Save/Delete button
              _buildControlButton(
                icon: widget.isSavedItem ? Icons.delete : Icons.download,
                label: widget.isSavedItem ? 'Delete' : 'Save',
                onPressed: widget.isSavedItem ? _deleteStatus : _saveStatus,
                isLoading: widget.isSavedItem ? _isDeleting : _isSaving,
              ),
              
              // Share button
              _buildControlButton(
                icon: Icons.share,
                label: 'Share',
                onPressed: _shareStatus,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    bool isLoading = false,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: isLoading ? Colors.grey : AppTheme.primaryOrange,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: IconButton(
            onPressed: isLoading ? null : onPressed,
            icon: isLoading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Icon(icon, color: Colors.white, size: 28),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  void _togglePlayPause() {
    if (_videoController != null) {
      setState(() {
        if (_isPlaying) {
          _videoController!.pause();
        } else {
          _videoController!.play();
        }
      });
    }
  }

  Future<void> _saveStatus() async {
    final premiumProvider = Provider.of<PremiumProvider>(context, listen: false);
    
    // Check if user can save HD (premium feature)
    if (!premiumProvider.canSaveHD()) {
      _showPremiumDialog();
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final statusProvider = Provider.of<StatusProvider>(context, listen: false);
      final success = await statusProvider.saveStatus(widget.status);
      
      if (success) {
        // Increment save count for interstitial ad
        Provider.of<AdProvider>(context, listen: false).incrementSaveCount();
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Status saved successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to save status'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }

  Future<void> _shareStatus() async {
    final premiumProvider = Provider.of<PremiumProvider>(context, listen: false);
    
    // Check if user can share HD (premium feature)
    if (!premiumProvider.canSaveHD()) {
      _showPremiumDialog();
      return;
    }

    try {
      await Share.shareXFiles(
        [XFile(widget.status.path)],
        text: 'Shared from OyaSave',
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to share: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _deleteStatus() async {
    final premiumProvider = Provider.of<PremiumProvider>(context, listen: false);
    
    // Check if user can delete HD (premium feature)
    if (!premiumProvider.canSaveHD()) {
      _showPremiumDialog();
      return;
    }

    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Status'),
        content: const Text('Are you sure you want to delete this saved status? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() {
      _isDeleting = true;
    });

    try {
      final statusProvider = Provider.of<StatusProvider>(context, listen: false);
      final success = await statusProvider.deleteSavedStatus(widget.status);
      
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Status deleted successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        // Go back to saved screen
        Navigator.of(context).pop();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to delete status'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isDeleting = false;
      });
    }
  }

  void _showPremiumDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Unlock Premium Features'),
        content: Text(
          widget.isSavedItem 
            ? 'Watch a short ad to unlock HD quality deletes and shares for 3 hours. This helps us keep the app free!'
            : 'Watch a short ad to unlock HD quality saves and shares for 3 hours. This helps us keep the app free!',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _showRewardedAd();
            },
            child: const Text('Watch Ad'),
          ),
        ],
      ),
    );
  }

  void _showRewardedAd() {
    final adProvider = Provider.of<AdProvider>(context, listen: false);
    final premiumProvider = Provider.of<PremiumProvider>(context, listen: false);
    
    // Check cooldown before showing ad
    if (!premiumProvider.canWatchRewardedAd()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please wait 5 minutes before watching another ad for premium.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    
    adProvider.showRewardedAd(() {
      premiumProvider.activatePremium(hours: 3);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Premium activated for 3 hours! You can now save in HD quality.'),
          backgroundColor: Colors.green,
        ),
      );
      // Retry saving after premium activation
      _saveStatus();
    });
  }
}
