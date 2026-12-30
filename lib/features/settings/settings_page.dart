import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
import '../../core/billing/billing.dart';
import '../../core/l10n/strings.dart';
import '../paywall/paywall_page.dart';
import '../../core/state/app_state.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      // No handler available; ignore.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    // Contact by market (2026-12-18): Arabic UI leads with WhatsApp,
    // English/US UI leads with support email. The phone number is
    // never shown as text.
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('settingsTitle'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.brightness_6_outlined),
                  title: Text(context.tr('settingsTheme')),
                  // Segmented control goes on its own line: as a trailing
                  // widget it squeezed the label to one letter per line.
                  subtitle: Row(
                    children: [
                      Expanded(
                        child: SegmentedButton<String>(
                          showSelectedIcon: false,
                          style: const ButtonStyle(
                            padding: WidgetStatePropertyAll(
                                EdgeInsets.symmetric(horizontal: 4)),
                            visualDensity: VisualDensity.compact,
                          ),
                          segments: [
                          ButtonSegment(
                              value: 'system',
                              label: Text(context.tr('themeSystem'))),
                          ButtonSegment(
                              value: 'light',
                              label: Text(context.tr('themeLight'))),
                          ButtonSegment(
                              value: 'dark',
                              label: Text(context.tr('themeDark'))),
                        ],
                          selected: {progress.themeCode},
                          onSelectionChanged: (s) => ref
                              .read(progressProvider.notifier)
                              .setTheme(s.first),
                        ),
                      ),
                    ],
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.language),
                  title: Text(context.tr('settingsLanguage')),
                  // Dropdown under the label: as a trailing widget it
                  // squeezed the label at small widths / large text scale.
                  subtitle: DropdownButton<String>(
                    value: progress.localeCode,
                    underline: const SizedBox.shrink(),
                    items: [
                      DropdownMenuItem(
                          value: 'system', child: Text(context.tr('langSystem'))),
                      const DropdownMenuItem(value: 'en', child: Text('English')),
                      const DropdownMenuItem(value: 'ar', child: Text('العربية')),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        ref.read(progressProvider.notifier).setLocale(v);
                      }
                    },
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.flag_outlined),
                  title: Text(context.tr('settingsDailyGoal')),
                  subtitle: Text(context.tr('settingsDailyGoalSub',
                      {'n': '${progress.dailyGoal}'})),
                  trailing: DropdownButton<int>(
                    value: progress.dailyGoal,
                    underline: const SizedBox.shrink(),
                    items: [
                      for (final n in AppConfig.dailyGoalOptions)
                        DropdownMenuItem(value: n, child: Text('$n')),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        ref
                            .read(progressProvider.notifier)
                            .setDailyGoal(v);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.share_outlined),
                  title: Text(context.tr('settingsShare')),
                  onTap: () {
                    // iPad needs an anchor rect for the share sheet.
                    final box = context.findRenderObject() as RenderBox?;
                    final origin = box == null
                        ? null
                        : box.localToGlobal(Offset.zero) & box.size;
                    SharePlus.instance.share(ShareParams(
                        text: AppConfig.playStoreUrl,
                        sharePositionOrigin: origin));
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.star_outline),
                  title: Text(context.tr('settingsRate')),
                  onTap: () async {
                    try {
                      final r = InAppReview.instance;
                      if (await r.isAvailable()) {
                        await r.requestReview();
                      } else {
                        await r.openStoreListing(
                            appStoreId: AppConfig.appStoreId,
                            microsoftStoreId: '');
                      }
                    } catch (_) {
                      // Store not available yet.
                    }
                  },
                ),
                if (ref.watch(billingProvider).configured) ...[
                  ListTile(
                    leading: const Icon(Icons.workspace_premium_outlined),
                    title: Text(ref.watch(billingProvider).pro
                        ? context.tr('proActive')
                        : context.tr('proUpgrade')),
                    onTap: ref.watch(billingProvider).pro
                        ? null
                        : () => context.push('/paywall',
                            extra: const PaywallArgs()),
                  ),
                  ListTile(
                    leading: const Icon(Icons.restore),
                    title: Text(context.tr('restorePurchases')),
                    onTap: () async {
                      final ok =
                          await ref.read(billingProvider.notifier).restore();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(context.tr(
                              ok ? 'restoreOk' : 'restoreNone'))));
                    },
                  ),
                ],
                ListTile(
                  leading: const Icon(Icons.verified_user_outlined),
                  title: Text(context.tr('settingsAbout')),
                  onTap: () => context.push('/disclaimer'),
                ),
                ListTile(
                  leading: const Icon(Icons.lock_outline),
                  title: Text(context.tr('settingsPrivacy')),
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text(ctx.tr('settingsPrivacy')),
                      content: Text(ctx.tr('settingsPrivacyBody')),
                      actions: [
                        TextButton(
                            onPressed: () =>
                                _openUrl(AppConfig.privacyPolicyUrl),
                            child: Text(ctx.tr('privacyPolicy'))),
                        TextButton(
                            onPressed: () =>
                                _openUrl(AppConfig.termsOfUseUrl),
                            child: Text(ctx.tr('termsOfUse'))),
                        TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: Text(ctx.tr('ok'))),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.code),
                  title: Text(context.tr('developedBy')),
                  subtitle: Text(context.tr('contactSubtitle')),
                ),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  children: [
                    if (!isArabic)
                      TextButton.icon(
                        icon: const Icon(Icons.mail_outline),
                        label: Text(context.tr('contactEmail')),
                        onPressed: () =>
                            _openUrl(AppConfig.getSupportEmailUrl()),
                      ),
                    TextButton.icon(
                      icon: const Icon(Icons.chat),
                      label: Text(context.tr('contactWhatsapp')),
                      onPressed: () => _openUrl(AppConfig.getWhatsappUrl(
                          isArabic ? 'ar' : 'en')),
                    ),
                    TextButton.icon(
                      icon: const Icon(Icons.language),
                      label: Text(context.tr('website')),
                      onPressed: () => _openUrl(AppConfig.website),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: Icon(Icons.delete_forever,
                  color: Theme.of(context).colorScheme.error),
              title: Text(context.tr('settingsReset')),
              onTap: () async {
                final sure = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(ctx.tr('settingsReset')),
                    content: Text(ctx.tr('settingsResetConfirm')),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: Text(ctx.tr('cancel'))),
                      FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: Text(ctx.tr('settingsResetYes'))),
                    ],
                  ),
                );
                if (sure == true) {
                  await ref.read(progressProvider.notifier).resetAll();
                }
              },
            ),
          ),
          const SizedBox(height: 16),
          FutureBuilder<PackageInfo>(
            future: PackageInfo.fromPlatform(),
            builder: (context, snap) => Center(
              child: Text(
                context.tr('version', {'v': snap.data?.version ?? ''}),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
