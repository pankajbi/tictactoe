import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'interstitial_gate.dart';

abstract class AdsService {
  Future<void> initialize();

  /// Call once per completed game. May show an interstitial (every 3rd game).
  void onGameCompleted();

  /// Call on the rematch/home transition; shows the interstitial if the gate
  /// opened at the last completed game.
  void showPendingInterstitial();
}

/// Used in tests and anywhere ads must be inert.
class NoopAdsService implements AdsService {
  @override
  Future<void> initialize() async {}

  @override
  void onGameCompleted() {}

  @override
  void showPendingInterstitial() {}
}

class AdMobAdsService implements AdsService {
  /// Google's public TEST interstitial unit. Real ID is injected at build
  /// time: flutter build apk --dart-define=INTERSTITIAL_AD_UNIT_ID=ca-app-pub-...
  static const _interstitialUnitId = String.fromEnvironment(
    'INTERSTITIAL_AD_UNIT_ID',
    defaultValue: 'ca-app-pub-3940256099942544/1033173712',
  );

  final InterstitialGate _gate = InterstitialGate();
  InterstitialAd? _loadedAd;
  bool _isLoading = false;
  bool _showPending = false;

  @override
  Future<void> initialize() async {
    try {
      // UMP consent (required for EEA/UK). Failures are non-fatal:
      // the game stays playable, ads simply may not serve.
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () => ConsentForm.loadAndShowConsentFormIfRequired((_) {}),
        (_) {},
      );
      await MobileAds.instance.initialize();
      _load();
    } catch (_) {
      // Ads must never break gameplay.
    }
  }

  void _load() {
    if (_isLoading) return;
    _isLoading = true;
    try {
      InterstitialAd.load(
        adUnitId: _interstitialUnitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            _isLoading = false;
            _loadedAd = ad;
          },
          onAdFailedToLoad: (_) {
            _isLoading = false;
            _loadedAd = null;
          },
        ),
      );
    } catch (_) {
      _isLoading = false;
    }
  }

  @override
  void onGameCompleted() {
    try {
      _showPending = _gate.registerCompletedGame() || _showPending;
    } catch (_) {
      // Ads must never break gameplay.
    }
  }

  @override
  void showPendingInterstitial() {
    if (!_showPending) return;
    _showPending = false;
    try {
      final ad = _loadedAd;
      if (ad == null) {
        _load(); // nothing ready (e.g. offline) — skip silently, retry load
        return;
      }
      _loadedAd = null;
      ad.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          _load();
        },
        onAdFailedToShowFullScreenContent: (ad, _) {
          ad.dispose();
          _load();
        },
      );
      ad.show();
    } catch (_) {
      // Ads must never break gameplay.
    }
  }
}
