import 'dart:io';
import 'package:flutter/material.dart';
import '../models/status_model.dart';
import '../providers/ad_provider.dart';
import '../widgets/native_ad_widget.dart';

class StatusGrid extends StatelessWidget {
  final List<StatusModel> statuses;
  final Function(StatusModel) onStatusTap;
  final AdProvider adProvider;
  final bool showSavedOptions;

  const StatusGrid({
    super.key,
    required this.statuses,
    required this.onStatusTap,
    required this.adProvider,
    this.showSavedOptions = false,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 0.8,
      ),
      itemCount: _getItemCount(),
      itemBuilder: (context, index) {
        if (_isAdIndex(index)) {
          return const NativeAdWidget();
        }
        
        final statusIndex = _getStatusIndex(index);
        final status = statuses[statusIndex];
        
        return StatusCard(
          status: status,
          onTap: () => onStatusTap(status),
          showSavedOptions: showSavedOptions,
        );
      },
    );
  }

  int _getItemCount() {
    final adCount = (statuses.length / 9).floor();
    return statuses.length + adCount;
  }

  bool _isAdIndex(int index) {
    return index > 0 && index % 10 == 9; // Every 10th item (index 9, 19, 29...)
  }

  int _getStatusIndex(int gridIndex) {
    return gridIndex - (gridIndex / 10).floor();
  }
}

class StatusCard extends StatelessWidget {
  final StatusModel status;
  final VoidCallback onTap;
  final bool showSavedOptions;

  const StatusCard({
    super.key,
    required this.status,
    required this.onTap,
    this.showSavedOptions = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Image or video thumbnail
              _buildMediaContent(),
              
              // Video indicator
              if (status.isVideo)
                const Positioned(
                  top: 8,
                  right: 8,
                  child: Icon(
                    Icons.videocam,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              
              // Gradient overlay
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withOpacity(0.3),
                      ],
                    ),
                  ),
                ),
              ),
              
              // File info
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        status.fileName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        status.fileSize,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMediaContent() {
    if (status.isImage) {
      return Image.file(
        status.thumbnail != null ? File(status.thumbnail!) : File(status.path),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            color: Colors.grey[300],
            child: const Center(
              child: Icon(Icons.broken_image, color: Colors.grey, size: 40),
            ),
          );
        },
      );
    } else {
      // For videos, we'll show a placeholder or thumbnail
      return Container(
        color: Colors.grey[300],
        child: Stack(
          children: [
            if (status.thumbnail != null)
              Image.file(
                File(status.thumbnail!),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return _buildVideoPlaceholder();
                },
              )
            else
              _buildVideoPlaceholder(),
            
            // Play button overlay
            const Center(
              child: Icon(
                Icons.play_circle_filled,
                color: Colors.white,
                size: 50,
              ),
            ),
          ],
        ),
      );
    }
  }

  Widget _buildVideoPlaceholder() {
    return Container(
      color: Colors.grey[400],
      child: const Center(
        child: Icon(Icons.videocam, color: Colors.white, size: 40),
      ),
    );
  }
}
