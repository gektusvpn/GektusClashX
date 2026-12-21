import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/models/profile.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/widgets/widgets.dart';

class ServiceInfoWidget extends ConsumerWidget {
  const ServiceInfoWidget({super.key});

  Widget _buildLogo(BuildContext context, String? logoUrl) {
    const logoSize = 44.0;
    const borderRadius = 8.0;

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox.square(
        dimension: logoSize,
        child: ServiceLogoImage(
          url: logoUrl,
          fallback: Icon(
            Icons.contact_mail,
            size: logoSize,
            color: context.colorScheme.primary,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider);

    if (profile == null) {
      return const SizedBox.shrink();
    }

    final headers = profile.providerHeaders;
    final serviceName = profile.serviceName;
    final supportUrl = headers['support-url'];
    final logoUrl = profile.subscriptionHeaders.serviceLogoUrl;

    if (serviceName == null || serviceName.isEmpty) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: getWidgetHeight(1),
      child: CommonCard(
        onPressed: (supportUrl != null && supportUrl.isNotEmpty)
            ? () {
                globalState.openUrl(supportUrl);
              }
            : null,
        child: Container(
          padding: baseInfoEdgeInsets.copyWith(
            top: 8,
            bottom: 8,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.max,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildLogo(context, logoUrl),
                    const SizedBox(width: 10),
                    Flexible(
                      child: EmojiText(
                        serviceName,
                        style: context.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w400,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              if (supportUrl != null && supportUrl.isNotEmpty) ...[
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: context.colorScheme.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.contact_support,
                    size: 28,
                    color: context.colorScheme.onPrimary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
