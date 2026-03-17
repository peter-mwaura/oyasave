import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdProvider with ChangeNotifier {
  BannerAd? _bannerAd;
  InterstitialAd? _interstitialAd;
  RewardedAd? _rewardedAd;
  bool _isAdLoaded = false;
  int _saveCount = 0;
  
  // Session management variables
  int _sessionSaves = 0;
  int _sessionInterstitials = 0;
  static const int _maxInterstitialsPerSession = 3;
  static const int _interstitialInterval = 5;

  BannerAd? get bannerAd => _bannerAd;
  InterstitialAd? get interstitialAd => _interstitialAd;
  RewardedAd? get rewardedAd => _rewardedAd;
  bool get isAdLoaded => _isAdLoaded;

  // Production AdMob IDs
  static const String _bannerAdUnitId = 'ca-app-pub-4397358170151033/1259532037';
  static const String _interstitialAdUnitId = 'ca-app-pub-4397358170151033/1721878107';
  static const String _rewardedAdUnitId = 'ca-app-pub-4397358170151033/3997851370';
  static const String _nativeAdUnitId = 'ca-app-pub-4397358170151033/8147685658';

  void initializeAds() {
    _createBannerAd();
    _createInterstitialAd();
    _createRewardedAd();
  }

  void _createBannerAd() {
    _bannerAd = BannerAd(
      adUnitId: _bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          _isAdLoaded = true;
          notifyListeners();
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          print('Banner ad failed to load: $error');
        },
      ),
    );
    _bannerAd?.load();
  }

  void _createInterstitialAd() {
    InterstitialAd.load(
      adUnitId: _interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
        },
        onAdFailedToLoad: (error) {
          print('Interstitial ad failed to load: $error');
        },
      ),
    );
  }

  void _createRewardedAd() {
    RewardedAd.load(
      adUnitId: _rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
        },
        onAdFailedToLoad: (error) {
          print('Rewarded ad failed to load: $error');
        },
      ),
    );
  }

  void incrementSaveCount() {
    onSaveAction(); // Use new session management
  }

  Future<void> _showInterstitialAd() async {
    if (_interstitialAd != null) {
      _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          _createInterstitialAd();
        },
        onAdFailedToShowFullScreenContent: (ad, error) {
          ad.dispose();
          _createInterstitialAd();
        },
      );
      await _interstitialAd!.show();
    }
  }

  Future<bool> showRewardedAd(VoidCallback onReward) async {
    if (_rewardedAd == null) {
      _createRewardedAd();
      return false;
    }

    bool adCompleted = false;
    
    _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _createRewardedAd();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _createRewardedAd();
      },
    );

    await _rewardedAd!.show(
      onUserEarnedReward: (ad, reward) {
        onReward();
        adCompleted = true;
      },
    );

    return adCompleted;
  }

  // Session management methods
  void onSaveAction() {
    _sessionSaves++;
    _saveCount++;
    
    // Show interstitial every 5 saves, max 3 per session
    if (_sessionSaves % _interstitialInterval == 0 && 
        _sessionInterstitials < _maxInterstitialsPerSession) {
      _showInterstitialAd();
      _sessionInterstitials++;
    }
  }
  
  void resetSession() {
    _sessionSaves = 0;
    _sessionInterstitials = 0;
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    _interstitialAd?.dispose();
    _rewardedAd?.dispose();
    super.dispose();
  }
}
