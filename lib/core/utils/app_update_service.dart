import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constants/app_colors.dart';
import 'app_review_service.dart';
import 'haptic_service.dart';

class AppUpdateService {
  static bool _isChecking = false;

  /// Checks Google Play Store for available updates.
  /// - When [manual] is false (startup), silently ignores unsupported/non-Play-Store errors.
  /// - When [manual] is true (user tapped "Check for Updates"), shows feedback.
  static Future<void> checkForUpdate(
    BuildContext context, {
    bool manual = false,
  }) async {
    if (kIsWeb || !Platform.isAndroid || _isChecking) return;
    _isChecking = true;

    try {
      final info = await InAppUpdate.checkForUpdate();

      // A previously downloaded flexible update is waiting to install
      if (info.installStatus == InstallStatus.downloaded) {
        if (context.mounted) {
          _showRestartSnackBar(context);
        }
        return;
      }

      if (info.updateAvailability == UpdateAvailability.updateAvailable) {
        // High-priority updates trigger immediate full-screen flow
        if (info.updatePriority >= 4 && info.immediateUpdateAllowed) {
          await InAppUpdate.performImmediateUpdate();
        } else if (info.flexibleUpdateAllowed) {
          final result = await InAppUpdate.startFlexibleUpdate();
          if (result == AppUpdateResult.success && context.mounted) {
            _showRestartSnackBar(context);
          }
        } else if (info.immediateUpdateAllowed) {
          await InAppUpdate.performImmediateUpdate();
        } else if (manual && context.mounted) {
          _showStoreFallbackSnackBar(
            context,
            'A new version is available on Google Play.',
          );
        }
      } else if (manual && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.darkCard,
            behavior: SnackBarBehavior.floating,
            content: const Text(
              "You're already on the latest version (v1.0.2).",
              style: TextStyle(color: Colors.white),
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('In-app update check skipped: $e');
      if (manual && context.mounted) {
        _showStoreFallbackSnackBar(
          context,
          'Could not check automatically. Open Google Play?',
        );
      }
    } finally {
      _isChecking = false;
    }
  }

  static void _showRestartSnackBar(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.darkCard,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 12),
        content: const Text(
          'Update downloaded! Restart to apply.',
          style: TextStyle(color: Colors.white),
        ),
        action: SnackBarAction(
          label: 'RESTART',
          textColor: AppColors.primaryLight,
          onPressed: () {
            HapticService.mediumClick();
            InAppUpdate.completeFlexibleUpdate().catchError((e) {
              debugPrint('completeFlexibleUpdate error: $e');
            });
          },
        ),
      ),
    );
  }

  static void _showStoreFallbackSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.darkCard,
        behavior: SnackBarBehavior.floating,
        content: Text(message, style: const TextStyle(color: Colors.white)),
        action: SnackBarAction(
          label: 'OPEN STORE',
          textColor: AppColors.primaryLight,
          onPressed: () async {
            final uri = Uri.parse(AppReviewService.playStoreUrl);
            if (await canLaunchUrl(uri)) {
              await launchUrl(uri, mode: LaunchMode.externalApplication);
            }
          },
        ),
      ),
    );
  }
}
