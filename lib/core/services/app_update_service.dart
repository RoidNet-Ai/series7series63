import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';
import '../l10n/strings.dart';
import 'firebase_boot.dart';

/// Remote update control. Reads Firestore `config/app_control`
/// (fields: latest_version, min_version, force_update, store_url_android,
/// store_url_ios, update_title_en/ar, update_msg_en/ar), optionally keyed by
/// package name with underscores. Based on the RoidNet template. Does nothing
/// when Firebase is not configured or the document does not exist.
class AppUpdateService {
  AppUpdateService._();
  static final AppUpdateService instance = AppUpdateService._();

  Future<void> checkForUpdates(
    BuildContext context, {
    bool isManualCheck = false,
  }) async {
    if (!FirebaseBoot.ready) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('config')
          .doc('app_control')
          .get();
      final data = doc.data();
      if (!doc.exists || data == null) return;

      final info = await PackageInfo.fromPlatform();
      final key = info.packageName.replaceAll('.', '_');
      Map<String, dynamic> config = data;
      for (final k in [key, info.packageName, AppConfig.packageSuffix]) {
        if (data[k] is Map) {
          config = Map<String, dynamic>.from(data[k] as Map);
          break;
        }
      }
      final platformKey = Platform.isIOS ? 'ios' : 'android';
      Map<String, dynamic> pc = config;
      if (config[platformKey] is Map) {
        pc = Map<String, dynamic>.from(config[platformKey] as Map);
      }
      dynamic field(String k) => pc[k] ?? config[k] ?? data[k];

      final latest = (field('latest_version') ?? '').toString().trim();
      final minV = (field('min_version') ?? '').toString().trim();
      if (latest.isEmpty) return;
      final rawForce = field('force_update');
      final forceFalse = rawForce.toString().toLowerCase() == 'false';
      final forceTrue = rawForce.toString().toLowerCase() == 'true';
      final needs = _lower(info.version, latest);
      final mandatory =
          !forceFalse &&
          (forceTrue || (minV.isNotEmpty && _lower(info.version, minV)));
      if (!needs || !context.mounted) return;

      final ar = Localizations.localeOf(context).languageCode == 'ar';
      final title =
          (field(ar ? 'update_title_ar' : 'update_title_en') ??
                  context.tr('updateTitle'))
              .toString();
      final msg =
          (field(ar ? 'update_msg_ar' : 'update_msg_en') ??
                  context.tr('updateMsg', {'v': latest}))
              .toString();
      final storeUrl =
          (Platform.isIOS
                  ? (field('store_url_ios') ?? field('store_url'))
                  : (field('store_url_android') ?? field('store_url')) ??
                        AppConfig.playStoreUrl)
              .toString();

      if (Platform.isAndroid && mandatory) {
        try {
          final u = await InAppUpdate.checkForUpdate();
          if (u.updateAvailability == UpdateAvailability.updateAvailable) {
            await InAppUpdate.performImmediateUpdate();
            return;
          }
        } catch (e) {
          debugPrint('In-app update unavailable: $e');
        }
      }
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: !mandatory,
        builder: (ctx) => PopScope(
          canPop: !mandatory,
          child: AlertDialog(
            title: Text(title),
            content: Text(msg),
            actions: [
              if (!mandatory)
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(ctx.tr('updateLater')),
                ),
              FilledButton(
                onPressed: () async {
                  final uri = Uri.parse(storeUrl);
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                },
                child: Text(ctx.tr('updateNow')),
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      debugPrint('AppUpdateService: $e');
    }
  }

  bool _lower(String current, String target) {
    List<int> p(String s) =>
        s.split('+').first.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final c = p(current), t = p(target);
    for (var i = 0; i < (c.length > t.length ? c.length : t.length); i++) {
      final a = i < c.length ? c[i] : 0, b = i < t.length ? t[i] : 0;
      if (a != b) return a < b;
    }
    return false;
  }
}
