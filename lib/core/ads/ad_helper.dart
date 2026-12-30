import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AdHelper {
  // Uses Google's official test ad unit IDs in Debug Mode automatically (flutter run).
  // Automatically switches to Real AdMob IDs in Release Mode (flutter build apk / appbundle).
  static bool get isTestMode => kDebugMode;

  // ==================== REAL ADMOB PRODUCTION UNIT IDS ====================
  static const String _realBannerAndroid = 'ca-app-pub-7517890910821454/4341139953';
  static const String _realInterstitialAndroid = 'ca-app-pub-7517890910821454/9050541150';
  static const String _realAppOpenAndroid = 'ca-app-pub-7517890910821454/1714976611';

  // ==================== OFFICIAL GOOGLE TEST UNIT IDS ====================
  // Google strictly mandates these sample IDs during debug development
  static const String _testBannerAndroid = 'ca-app-pub-3940256099942544/6300978111';
  static const String _testInterstitialAndroid = 'ca-app-pub-3940256099942544/1033173712';
  static const String _testAppOpenAndroid = 'ca-app-pub-3940256099942544/9257390508';

  // 1. BANNER AD UNIT ID
  static String get bannerAdUnitId {
    if (kIsWeb) return '';
    if (Platform.isAndroid) {
      return isTestMode ? _testBannerAndroid : _realBannerAndroid;
    }
    return '';
  }

  // 2. INTERSTITIAL AD UNIT ID
  static String get interstitialAdUnitId {
    if (kIsWeb) return '';
    if (Platform.isAndroid) {
      return isTestMode ? _testInterstitialAndroid : _realInterstitialAndroid;
    }
    return '';
  }

  // 3. APP OPEN AD UNIT ID
  static String get appOpenAdUnitId {
    if (kIsWeb) return '';
    if (Platform.isAndroid) {
      return isTestMode ? _testAppOpenAndroid : _realAppOpenAndroid;
    }
    return '';
  }

  // ==================== POLICY-SAFE AD MANAGERS & CAPS ====================
  static const String _firstLaunchPrefKey = 'admob_has_launched_before';

  static final DateTime _sessionStartTime = DateTime.now();
  static bool _isReturningUser = false;

  static InterstitialAd? _interstitialAd;
  static bool _isInterstitialLoading = false;
  static bool _isShowingInterstitial = false;
  static DateTime? _lastInterstitialShownTime;
  static int _interstitialShownInSession = 0;
  static VoidCallback? _pendingInterstitialCallback;

  // Strict AdMob-safe limits to prevent "More ads than content" violations
  static const Duration _interstitialStartupGrace = Duration(seconds: 90);
  static const Duration _interstitialCooldown = Duration(minutes: 3);
  static const int _maxInterstitialsPerSession = 2;

  static AppOpenAd? _appOpenAd;
  static bool _isAppOpenLoading = false;
  static bool _isShowingAppOpen = false;
  static DateTime? _lastAppOpenShownTime;
  static const Duration _appOpenCooldown = Duration(minutes: 30);

  static bool get _isAnyFullScreenAdShowing => _isShowingInterstitial || _isShowingAppOpen;

  static Future<void> initialize() async {
    if (kIsWeb) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      _isReturningUser = prefs.getBool(_firstLaunchPrefKey) ?? false;
      if (!_isReturningUser) {
        await prefs.setBool(_firstLaunchPrefKey, true);
      }

      await MobileAds.instance.initialize();

      // Only preload App Open Ad for returning users (never interrupt first launch)
      if (_isReturningUser) {
        loadAppOpenAd();
      }
      loadInterstitialAd();
    } catch (e) {
      debugPrint('AdMob initialization error: $e');
    }
  }

  // ---------- INTERSTITIAL ADS ----------
  static void loadInterstitialAd() {
    if (kIsWeb || _isInterstitialLoading || _interstitialAd != null) return;
    if (_interstitialShownInSession >= _maxInterstitialsPerSession) return;

    final adUnitId = interstitialAdUnitId;
    if (adUnitId.isEmpty) return;

    _isInterstitialLoading = true;
    InterstitialAd.load(
      adUnitId: adUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isInterstitialLoading = false;
          _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
            onAdShowedFullScreenContent: (ad) {
              _isShowingInterstitial = true;
            },
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
              _interstitialAd = null;
              _isShowingInterstitial = false;
              _runPendingInterstitialCallback();
              loadInterstitialAd();
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              ad.dispose();
              _interstitialAd = null;
              _isShowingInterstitial = false;
              _runPendingInterstitialCallback();
              loadInterstitialAd();
            },
          );
        },
        onAdFailedToLoad: (error) {
          debugPrint('InterstitialAd failed to load: $error');
          _interstitialAd = null;
          _isInterstitialLoading = false;
        },
      ),
    );
  }

  static void _runPendingInterstitialCallback() {
    final cb = _pendingInterstitialCallback;
    _pendingInterstitialCallback = null;
    cb?.call();
  }

  static void showInterstitialAd({VoidCallback? onComplete}) {
    if (kIsWeb || _isAnyFullScreenAdShowing) {
      onComplete?.call();
      return;
    }

    // Never show interstitials during initial session grace period or beyond session cap
    final now = DateTime.now();
    if (now.difference(_sessionStartTime) < _interstitialStartupGrace) {
      onComplete?.call();
      return;
    }
    if (_interstitialShownInSession >= _maxInterstitialsPerSession) {
      onComplete?.call();
      return;
    }
    if (_lastInterstitialShownTime != null &&
        now.difference(_lastInterstitialShownTime!) < _interstitialCooldown) {
      onComplete?.call();
      return;
    }

    if (_interstitialAd != null) {
      _lastInterstitialShownTime = now;
      _interstitialShownInSession++;
      _pendingInterstitialCallback = onComplete;
      _isShowingInterstitial = true;
      _interstitialAd!.show();
    } else {
      loadInterstitialAd();
      onComplete?.call();
    }
  }

  // ---------- APP OPEN ADS (RETURNING USERS ONLY) ----------
  static void loadAppOpenAd() {
    if (kIsWeb || !_isReturningUser || _isAppOpenLoading || _appOpenAd != null) return;
    final adUnitId = appOpenAdUnitId;
    if (adUnitId.isEmpty) return;

    _isAppOpenLoading = true;
    AppOpenAd.load(
      adUnitId: adUnitId,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _appOpenAd = ad;
          _isAppOpenLoading = false;
          _appOpenAd!.fullScreenContentCallback = FullScreenContentCallback(
            onAdShowedFullScreenContent: (ad) {
              _isShowingAppOpen = true;
            },
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
              _appOpenAd = null;
              _isShowingAppOpen = false;
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              ad.dispose();
              _appOpenAd = null;
              _isShowingAppOpen = false;
            },
          );
        },
        onAdFailedToLoad: (error) {
          debugPrint('AppOpenAd failed to load: $error');
          _appOpenAd = null;
          _isAppOpenLoading = false;
        },
      ),
    );
  }

  static void showAppOpenAdIfAvailable() {
    if (kIsWeb || !_isReturningUser || _isAnyFullScreenAdShowing || _appOpenAd == null) {
      return;
    }

    final now = DateTime.now();
    if (_lastAppOpenShownTime != null &&
        now.difference(_lastAppOpenShownTime!) < _appOpenCooldown) {
      return;
    }
    if (_lastInterstitialShownTime != null &&
        now.difference(_lastInterstitialShownTime!) < const Duration(seconds: 60)) {
      return;
    }

    _lastAppOpenShownTime = now;
    _isShowingAppOpen = true;
    _appOpenAd!.show();
  }
}
