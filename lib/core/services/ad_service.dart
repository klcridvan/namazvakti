import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// AdMob wrapper – Singleton.
/// Initialize once at app start via [AdService().initialize()].
///
/// Ad Unit IDs (Production):
///  App ID:        ca-app-pub-3943016559892415~6502034636
///  Banner:        ca-app-pub-3943016559892415/6985859176
///  Interstitial:  ca-app-pub-3943016559892415/2011079104
///  Rewarded:      ca-app-pub-3943016559892415/9208089022
class AdService {
  static final AdService _instance = AdService._internal();
  factory AdService() => _instance;
  AdService._internal();

  // ─── Ad Unit IDs ───────────────────────────────────────────────────────────
  static const String bannerAdUnitId       = 'ca-app-pub-3943016559892415/6985859176';
  static const String interstitialAdUnitId = 'ca-app-pub-3943016559892415/2011079104';
  static const String rewardedAdUnitId     = 'ca-app-pub-3943016559892415/9208089022';

  // ─── State ─────────────────────────────────────────────────────────────────
  bool _initialized         = false;
  InterstitialAd? _interstitialAd;
  RewardedAd?     _rewardedAd;

  bool get isInitialized      => _initialized;

  // ─── Initialization ────────────────────────────────────────────────────────
  Future<void> initialize() async {
    if (_initialized) return;
    await MobileAds.instance.initialize();
    _initialized = true;
    // Pre-load both ad formats
    loadInterstitialAd();
    loadRewardedAd();
  }

  // ─── Banner Ad ─────────────────────────────────────────────────────────────
  /// Creates and loads a banner ad. Dispose it when the widget is disposed.
  BannerAd createBannerAd({VoidCallback? onLoaded}) {
    final ad = BannerAd(
      adUnitId: bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (onLoaded != null) onLoaded();
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('[AdService] Banner failed: $error');
          ad.dispose();
        },
      ),
    );
    ad.load();
    return ad;
  }

  // ─── Interstitial Ad ───────────────────────────────────────────────────────
  void loadInterstitialAd() {
    InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded:       (ad) => _interstitialAd = ad,
        onAdFailedToLoad: (err) {
          debugPrint('[AdService] Interstitial load failed: $err');
          _interstitialAd = null;
        },
      ),
    );
  }

  /// Shows interstitial ad if ready. Calls [onClosed] when dismissed or on failure.
  void showInterstitialAd({VoidCallback? onClosed}) {
    if (_interstitialAd == null) {
      onClosed?.call();
      return;
    }
    _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _interstitialAd = null;
        loadInterstitialAd();   // Pre-load next
        onClosed?.call();
      },
      onAdFailedToShowFullScreenContent: (ad, err) {
        ad.dispose();
        _interstitialAd = null;
        loadInterstitialAd();
        onClosed?.call();
      },
    );
    _interstitialAd!.show();
    _interstitialAd = null;
  }

  bool get isInterstitialReady => _interstitialAd != null;

  // ─── Rewarded Ad ───────────────────────────────────────────────────────────
  void loadRewardedAd() {
    RewardedAd.load(
      adUnitId: rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded:       (ad) => _rewardedAd = ad,
        onAdFailedToLoad: (err) {
          debugPrint('[AdService] Rewarded load failed: $err');
          _rewardedAd = null;
        },
      ),
    );
  }

  /// Shows rewarded ad. Calls [onRewardEarned] with the reward amount if the
  /// user completes the ad. Calls [onClosed] when dismissed for any reason.
  void showRewardedAd({
    required void Function(AdWithoutView ad, RewardItem reward) onRewardEarned,
    VoidCallback? onClosed,
  }) {
    if (_rewardedAd == null) {
      onClosed?.call();
      return;
    }
    _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _rewardedAd = null;
        loadRewardedAd();    // Pre-load next
        onClosed?.call();
      },
      onAdFailedToShowFullScreenContent: (ad, err) {
        ad.dispose();
        _rewardedAd = null;
        loadRewardedAd();
        onClosed?.call();
      },
    );
    _rewardedAd!.show(onUserEarnedReward: onRewardEarned);
    _rewardedAd = null;
  }

  bool get isRewardedReady => _rewardedAd != null;

  // ─── Cleanup ───────────────────────────────────────────────────────────────
  void dispose() {
    _interstitialAd?.dispose();
    _rewardedAd?.dispose();
  }
}

// ─── Banner Ad Widget ────────────────────────────────────────────────────────
/// Drop-in banner widget. Automatically hidden for premium users.
/// Pass [isPremium] = true to completely skip ad loading.
class AdBannerWidget extends StatefulWidget {
  final bool isPremium;
  const AdBannerWidget({super.key, required this.isPremium});

  @override
  State<AdBannerWidget> createState() => _AdBannerWidgetState();
}

class _AdBannerWidgetState extends State<AdBannerWidget> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    if (!widget.isPremium && AdService().isInitialized) {
      _bannerAd = AdService().createBannerAd(onLoaded: () {
        if (mounted) setState(() => _isLoaded = true);
      });
    }
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isPremium || !_isLoaded || _bannerAd == null) {
      return const SizedBox.shrink();
    }
    return Container(
      alignment: Alignment.center,
      width:  _bannerAd!.size.width.toDouble(),
      height: _bannerAd!.size.height.toDouble(),
      child: AdWidget(ad: _bannerAd!),
    );
  }
}
