import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui show FontFeature;

import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/common/traffic_format.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/notify/controller.dart';
import 'package:gektusclashx/notify/views.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/views/news/news.dart';
import 'package:gektusclashx/views/profiles/add_profile.dart';
import 'package:gektusclashx/views/profiles/receive_profile_dialog.dart';
import 'package:gektusclashx/widgets/connected_button.dart';
import 'package:gektusclashx/widgets/download_progress.dart';
import 'package:gektusclashx/widgets/expressive_loading_indicator.dart';
import 'package:gektusclashx/widgets/widgets.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import 'package:share_plus/share_plus.dart';

import 'announce_widget.dart';
import 'support.dart';
import 'tv_dashboard.dart';

const _smallButtonHeight = 40.0;
const _smallButtonIconSize = 18.0;
const _slantedSkew = 0.1;
const _normalizedSlantedSkew = _slantedSkew / (1 + _slantedSkew);

bool _isTrafficLow(int used, int total) =>
    total > 0 && total - used < total * 0.1;

final _subscriptionLimitsProvider = Provider.autoDispose((ref) {
  final sub = ref.watch(
    currentProfileProvider.select((profile) => profile?.subscriptionInfo),
  );
  if (sub == null) return (expired: false, exhausted: false);

  final remaining = sub.expire > 0
      ? DateTime.fromMillisecondsSinceEpoch(sub.expire * 1000)
          .difference(DateTime.now())
      : null;
  if (remaining != null && remaining > Duration.zero) {
    final timer = Timer(remaining, ref.invalidateSelf);
    ref.onDispose(timer.cancel);
  }
  return (
    expired: remaining != null && remaining <= Duration.zero,
    exhausted: sub.total > 0 && sub.upload + sub.download >= sub.total,
  );
});

final _showConnectButtonProvider = Provider.autoDispose((ref) {
  final running = ref.watch(runTimeProvider.select((value) => value != null));
  final limits = ref.watch(_subscriptionLimitsProvider);
  return running || (!limits.expired && !limits.exhausted);
});

class HeroConnect extends ConsumerWidget {
  const HeroConnect({super.key, this.viewMode = ViewMode.mobile});

  final ViewMode viewMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localizations = AppLocalizations.of(context);
    final state = ref.watch(startButtonSelectorStateProvider);
    final isAndroidTV = ref.watch(isAndroidTVProvider).valueOrNull ?? false;
    final isWide = !isAndroidTV && viewMode != ViewMode.mobile;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    if (!state.hasProfile) {
      final bottomPadding = bottomInset + 16;
      return LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          key: const PageStorageKey('dashboard-empty-scroll'),
          padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPadding),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: math.max(
                0,
                constraints.maxHeight - 16 - bottomPadding,
              ),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: isAndroidTV ? 680 : 440),
                child: isAndroidTV
                    ? Container(
                        decoration: ShapeDecoration(
                          color: context.colorScheme.surfaceContainerHigh
                              .withValues(alpha: 0.9),
                          shape: const RoundedSuperellipseBorder(
                            borderRadius: BorderRadius.all(Radius.circular(32)),
                          ),
                        ),
                        child: ReceiveProfileView(
                          onOtherMethods: () => unawaited(
                            showAddProfileSheet(context, includePhone: false),
                          ),
                        ),
                      )
                    : isWide
                        ? const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [_WideUpdateBanner(), _EmptyHero()],
                          )
                        : const _EmptyHero(),
              ),
            ),
          ),
        ),
      );
    }

    final profile = ref.watch(currentProfileProvider);
    if (profile == null) {
      return const SizedBox.expand();
    }

    final headers = profile.providerHeaders;
    final serviceName = profile.serviceName ?? appName;
    final metadata = profile.subscriptionHeaders;
    final logoUrl = metadata.serviceLogoUrl;
    final branding = metadata.branding;
    final logoShape = switch (branding.shape) {
      'circle' => _ServiceLogoShape.circle,
      'rounded' => _ServiceLogoShape.rounded,
      'slanted' => _ServiceLogoShape.slanted,
      _ => _ServiceLogoShape.squircle,
    };
    final logoInRow = branding.row;
    final slantedName = branding.slantedName;
    final announce = ref.watch(announcementProvider);
    final (banner, showCenter, unread) = ref.watch(notifyProvider.select(
      (m) => (m.banner, isAndroidTV && m.enabled, isAndroidTV ? m.unread : 0),
    ));
    final announcement = banner != null
        ? NoticeBanner(banner)
        : announce == null
            ? null
            : AnnouncementCard(data: announce);
    final sub = profile.subscriptionInfo;
    final hasSub = sub != null && (sub.total > 0 || sub.expire > 0);
    final buyPlanUrl = metadata.buyPlanUrl;
    final buyTrafficUrl = metadata.buyTrafficUrl;
    final newsUrl = headers['gektusclashx-news-url']?.trim();
    final hasNews = newsUrl != null && newsUrl.isNotEmpty;
    final newsTag = headers['gektusclashx-news-tag'];
    final supportUrl = headers['support-url']?.trim() ?? '';
    final supportEmail = headers['support-email']?.trim() ?? '';
    final channelUrl = headers['gektusclashx-channel-url']?.trim();
    final channel = channelUrl == null || channelUrl.isEmpty
        ? null
        : _ServiceLink(
            label: localizations.serviceChannel,
            icon: Icons.campaign_rounded,
            url: channelUrl,
          );
    final serviceLinks = <_ServiceLink>[
      if (showCenter)
        _ServiceLink(
          label: unread == 0
              ? localizations.notifyCenter
              : '${localizations.notifyCenter} (${unread > 99 ? "99+" : unread})',
          icon: Icons.notifications_none_rounded,
          open: showNotifications,
        ),
      if (isAndroidTV && (supportUrl.isNotEmpty || supportEmail.isNotEmpty))
        _ServiceLink(
          label: localizations.support,
          icon: Icons.support_agent_rounded,
          open: (context) =>
              openDashboardSupport(context, supportUrl, supportEmail),
        ),
      if (!isAndroidTV && channel != null) channel,
      if (headers['gektusclashx-status-url']?.trim().isNotEmpty ?? false)
        _ServiceLink(
          label: localizations.serverStatus,
          icon: Icons.dns_rounded,
          url: headers['gektusclashx-status-url']!.trim(),
        ),
      if (isAndroidTV && channel != null) channel,
      if (headers['gektusclashx-terms-url']?.trim().isNotEmpty ?? false)
        _ServiceLink(
          label: localizations.termsOfService,
          icon: Icons.description_rounded,
          url: headers['gektusclashx-terms-url']!.trim(),
        ),
      if (headers['gektusclashx-privacy-url']?.trim().isNotEmpty ?? false)
        _ServiceLink(
          label: localizations.privacyPolicy,
          icon: Icons.privacy_tip_rounded,
          url: headers['gektusclashx-privacy-url']!.trim(),
        ),
    ];

    if (isAndroidTV) {
      return TVDashboard(
        identity: _ServiceIdentity(
          name: serviceName,
          logoUrl: logoUrl,
          logoShape: logoShape,
          inRow: logoInRow,
          slantedName: slantedName,
          isAndroidTV: true,
        ),
        subscription: hasSub
            ? _SubscriptionCard(
                sub: sub,
                resetDate: profile.trafficRefillDate,
                isAndroidTV: true,
                isUpdating: profile.isUpdating,
                onUpdate: () =>
                    globalState.appController.refreshProfile(profile),
                buyPlanUrl: buyPlanUrl,
                buyTrafficUrl: buyTrafficUrl,
                shareUrl: profile.url,
              )
            : null,
        newsBuilder: hasNews
            ? ({required drawerAtLeft}) => NewsCard(
                  url: newsUrl,
                  tag: newsTag,
                  drawerAtLeft: drawerAtLeft,
                )
            : null,
        links: serviceLinks.isEmpty
            ? null
            : _ServiceLinksCard(
                links: serviceLinks,
                isAndroidTV: true,
              ),
        announcement: announcement,
        update: ValueListenableBuilder<AppUpdateState?>(
          valueListenable: globalState.appController.appUpdateState,
          builder: (context, updateState, _) => updateState == null
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: _AppUpdateBanner(
                    state: updateState,
                    isAndroidTV: true,
                  ),
                ),
        ),
      );
    }

    final expanded = viewMode == ViewMode.desktop;
    final identity = _ServiceIdentity(
      name: serviceName,
      logoUrl: logoUrl,
      logoShape: logoShape,
      inRow: logoInRow,
      slantedName: slantedName,
      isAndroidTV: false,
      isWide: isWide,
      isExpanded: expanded,
    );
    final subscription = hasSub
        ? _SubscriptionCard(
            sub: sub,
            resetDate: profile.trafficRefillDate,
            isAndroidTV: false,
            isWide: isWide,
            isUpdating: profile.isUpdating,
            onUpdate: () => globalState.appController.refreshProfile(profile),
            buyPlanUrl: buyPlanUrl,
            buyTrafficUrl: buyTrafficUrl,
            shareUrl: profile.url,
          )
        : null;
    final news =
        hasNews ? NewsCard(url: newsUrl, tag: newsTag, isWide: isWide) : null;
    final links = serviceLinks.isEmpty
        ? null
        : _ServiceLinksCard(
            links: serviceLinks,
            isAndroidTV: false,
            isWide: isWide,
            bottomPadding: isWide ? null : bottomInset + 16,
          );

    final primaryContent = [
      if (!isWide) identity,
      if (announcement != null) ...[
        if (!isWide) const SizedBox(height: 16),
        announcement,
      ],
      if (subscription != null) ...[
        if (!isWide || announcement != null) const SizedBox(height: 18),
        subscription,
      ],
    ];

    if (isWide) {
      return LayoutBuilder(builder: (context, constraints) {
        // The rail already consumed part of the window. Allow extra room for
        // longer labels before splitting the remaining space into two columns.
        final twoColumns = expanded &&
            news != null &&
            primaryContent.isNotEmpty &&
            constraints.maxWidth >=
                72 + 34 * MediaQuery.textScalerOf(context).scale(16);
        return SingleChildScrollView(
          key: const PageStorageKey('wide-dashboard-scroll'),
          padding: EdgeInsets.fromLTRB(24, 16, 24, 24 + bottomInset),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: twoColumns ? 1160 : 620),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  identity,
                  SizedBox(height: expanded ? 24 : 16),
                  if (twoColumns) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 11,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ...primaryContent,
                              if (links != null) ...[
                                if (primaryContent.isNotEmpty)
                                  const SizedBox(height: 18),
                                links,
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          flex: 10,
                          child: news,
                        ),
                      ],
                    ),
                  ] else ...[
                    ...primaryContent,
                    if (news != null) ...[
                      const SizedBox(height: 24),
                      news,
                    ],
                    if (links != null) ...[
                      const SizedBox(height: 24),
                      links,
                    ],
                  ],
                ],
              ),
            ),
          ),
        );
      });
    }

    return CustomScrollView(
      key: const PageStorageKey('dashboard-scroll'),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            links == null ? bottomInset + 12 : 20,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              children: [
                ...primaryContent,
                if (news != null) ...[
                  const SizedBox(height: 12),
                  news,
                ],
              ],
            ),
          ),
        ),
        if (links != null)
          SliverFillRemaining(
            hasScrollBody: false,
            child: links,
          ),
      ],
    );
  }
}

class _WideUpdateBanner extends StatelessWidget {
  const _WideUpdateBanner();

  @override
  Widget build(BuildContext context) {
    if (!globalState.isAppControllerReady) return const SizedBox.shrink();
    return ValueListenableBuilder<AppUpdateState?>(
      valueListenable: globalState.appController.appUpdateState,
      builder: (context, update, _) => update == null
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _AppUpdateBanner(state: update),
            ),
    );
  }
}

class HomeActionArea extends ConsumerWidget {
  const HomeActionArea({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(startButtonSelectorStateProvider);
    final isAndroidTV = ref.watch(isAndroidTVProvider).valueOrNull ?? false;
    final showConnect =
        state.hasProfile && ref.watch(_showConnectButtonProvider);
    return ValueListenableBuilder<AppUpdateState?>(
      valueListenable: globalState.appController.appUpdateState,
      builder: (context, updateState, _) {
        if (!showConnect && updateState == null) {
          return const SizedBox.shrink();
        }
        final size = MediaQuery.sizeOf(context);
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final compactUpdate = updateState != null &&
            !isAndroidTV &&
            (size.height - MediaQuery.viewPaddingOf(context).vertical <
                    560 * scale ||
                size.width < 300 * scale);
        final opaqueBackgroundTop = showConnect ? 28.0 : 36.0;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              top: -48,
              left: 0,
              right: 0,
              height: opaqueBackgroundTop + 48,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        context.colorScheme.surfaceContainer
                            .withValues(alpha: 0),
                        context.colorScheme.surfaceContainer,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: opaqueBackgroundTop,
              left: 0,
              right: 0,
              bottom: 0,
              child: IgnorePointer(
                child: ColoredBox(
                  color: context.colorScheme.surfaceContainer,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                0,
                isAndroidTV ? 48 : 16,
                isAndroidTV ? 24 : 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showConnect || compactUpdate)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (showConnect)
                          Expanded(
                              child: _ConnectButton(isReady: state.isInit)),
                        if (compactUpdate) ...[
                          if (showConnect) const SizedBox(width: 8),
                          RailUpdateAction(
                              state: updateState, openDetails: true),
                        ],
                      ],
                    ),
                  if (updateState != null && !compactUpdate) ...[
                    if (showConnect) const SizedBox(height: 12),
                    _AppUpdateBanner(
                        state: updateState, isAndroidTV: isAndroidTV),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

enum _ServiceLogoShape { squircle, circle, rounded, slanted }

class _ServiceIdentity extends StatelessWidget {
  const _ServiceIdentity({
    required this.name,
    required this.logoUrl,
    required this.logoShape,
    required this.inRow,
    required this.slantedName,
    required this.isAndroidTV,
    this.isWide = false,
    this.isExpanded = false,
  });

  final String name;
  final String? logoUrl;
  final _ServiceLogoShape logoShape;
  final bool inRow;
  final bool slantedName;
  final bool isAndroidTV;
  final bool isWide;
  final bool isExpanded;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final maxWidth = isExpanded
              ? 460.0
              : isAndroidTV || isWide
                  ? 360.0
                  : constraints.maxWidth;
          final row = inRow && constraints.maxWidth >= 240;
          final logoSize = row
              ? isExpanded
                  ? 112.0
                  : isAndroidTV || isWide
                      ? 88.0
                      : (constraints.maxWidth * 0.34).clamp(112.0, 136.0)
              : 88.0;
          final logo = SizedBox.square(
            dimension: math.min(logoSize, constraints.maxWidth),
            child: _ExpressiveLogo(logoUrl: logoUrl, shape: logoShape),
          );
          final readableName = Text(
            name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: row ? TextAlign.start : TextAlign.center,
            style: context.textTheme.headlineSmall?.copyWith(
              color: context.colorScheme.primary,
              fontWeight: FontWeight.w700,
              fontStyle: slantedName ? FontStyle.italic : FontStyle.normal,
            ),
          );
          return Align(
            alignment: isAndroidTV || isWide || !row
                ? Alignment.center
                : AlignmentDirectional.centerStart,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: row
                  ? Row(
                      children: [
                        logo,
                        const SizedBox(width: 8),
                        Expanded(
                          child: slantedName
                              ? SizedBox(
                                  height: logoSize,
                                  child: _ExpressiveServiceName(
                                      name: name, fallback: readableName),
                                )
                              : readableName,
                        ),
                      ],
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [logo, const SizedBox(height: 8), readableName],
                    ),
            ),
          );
        },
      );
}

class _ExpressiveLogo extends StatelessWidget {
  const _ExpressiveLogo({required this.logoUrl, required this.shape});

  final String? logoUrl;
  final _ServiceLogoShape shape;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: ClipPath(
          clipper: switch (shape) {
            _ServiceLogoShape.squircle => const ShapeBorderClipper(
                shape: RoundedSuperellipseBorder(
                  borderRadius: BorderRadius.all(Radius.circular(28)),
                ),
              ),
            _ServiceLogoShape.circle =>
              const ShapeBorderClipper(shape: CircleBorder()),
            _ServiceLogoShape.rounded => const ShapeBorderClipper(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(20)),
                ),
              ),
            _ServiceLogoShape.slanted => const _SlantedClipper(),
          },
          clipBehavior: Clip.antiAlias,
          child: ColoredBox(
            color: context.colorScheme.primaryContainer,
            child: ServiceLogoImage(url: logoUrl),
          ),
        ),
      );
}

class _SlantedClipper extends CustomClipper<Path> {
  const _SlantedClipper();

  @override
  Path getClip(Size size) {
    final rect = Offset.zero & size;
    final base = ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(size.shortestSide * 0.3),
    ).getOuterPath(rect);
    const horizontalScale = 1 / (1 + _slantedSkew);
    const horizontalSkew = -_slantedSkew * horizontalScale;
    final translation = rect.center.dx -
        horizontalScale * rect.center.dx -
        horizontalSkew * rect.center.dy;
    return base.transform(
      Float64List.fromList([
        horizontalScale,
        0,
        0,
        0,
        horizontalSkew,
        1,
        0,
        0,
        0,
        0,
        1,
        0,
        translation,
        0,
        0,
        1,
      ]),
    );
  }

  @override
  bool shouldReclip(_SlantedClipper oldClipper) => false;
}

class _ExpressiveServiceName extends StatelessWidget {
  const _ExpressiveServiceName({required this.name, required this.fallback});

  static const _fontSize = 100.0;
  static const _minWidth = 25.0;
  static const _maxWidth = 151.0;
  static const _minimumHorizontalScale = 0.42;

  final String name;
  final Widget fallback;

  TextStyle _style(BuildContext context, double width) => TextStyle(
        color: context.colorScheme.primary,
        fontFamily: 'GoogleSansFlex',
        fontSize: _fontSize,
        fontWeight: FontWeight.w600,
        height: 0.78,
        letterSpacing: -1.5,
        fontVariations: [
          const FontVariation('wght', 600),
          FontVariation('wdth', width),
          const FontVariation('opsz', 100),
          const FontVariation('GRAD', 0),
          const FontVariation('ROND', 0),
          const FontVariation('slnt', 0),
        ],
      );

  double _textAspectRatio(
    BuildContext context,
    TextDirection textDirection,
    double width,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: name, style: _style(context, width)),
      maxLines: 1,
      textDirection: textDirection,
      textScaler: TextScaler.noScaling,
    )..layout();
    final ratio = painter.width / painter.height;
    painter.dispose();
    return ratio;
  }

  double _bestWidth(
    BuildContext context,
    TextDirection textDirection,
    double targetAspectRatio,
  ) {
    var lower = _minWidth;
    var upper = _maxWidth;
    for (var i = 0; i < 10; i++) {
      final midpoint = (lower + upper) / 2;
      if (_textAspectRatio(context, textDirection, midpoint) <
          targetAspectRatio) {
        lower = midpoint;
      } else {
        upper = midpoint;
      }
    }
    return (lower + upper) / 2;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final textDirection = Directionality.of(context);
          final slantInset = constraints.maxHeight * _normalizedSlantedSkew / 2;
          final targetAspectRatio =
              (constraints.maxWidth - slantInset * 2) / constraints.maxHeight;
          final narrowestRatio =
              _textAspectRatio(context, textDirection, _minWidth);
          // The slanted wordmark fills the logo's height. Fall back to readable
          // typography when the available width would crush its letterforms.
          if (targetAspectRatio < narrowestRatio * _minimumHorizontalScale) {
            return Align(
                alignment: AlignmentDirectional.centerStart, child: fallback);
          }
          final width = _bestWidth(
            context,
            textDirection,
            targetAspectRatio,
          );
          return ClipRect(
            child: Transform.translate(
              offset: const Offset(0, 2.5),
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.skewX(-math.atan(_normalizedSlantedSkew)),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: slantInset),
                  child: FittedBox(
                    fit: BoxFit.fill,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      name,
                      maxLines: 1,
                      softWrap: false,
                      textScaler: TextScaler.noScaling,
                      style: _style(context, width),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
}

class _SubscriptionCard extends ConsumerWidget {
  const _SubscriptionCard({
    required this.sub,
    required this.resetDate,
    required this.isAndroidTV,
    required this.isUpdating,
    required this.onUpdate,
    required this.buyPlanUrl,
    required this.buyTrafficUrl,
    required this.shareUrl,
    this.isWide = false,
  });

  final SubscriptionInfo sub;
  final DateTime? resetDate;
  final bool isAndroidTV;
  final bool isUpdating;
  final VoidCallback? onUpdate;
  final String? buyPlanUrl;
  final String? buyTrafficUrl;
  final String? shareUrl;
  final bool isWide;

  Future<void> _share(BuildContext context) async {
    final url = shareUrl?.trim();
    if (url == null || url.isEmpty) return;
    if (system.isDesktop) {
      await Clipboard.setData(ClipboardData(text: url));
      if (context.mounted) {
        context
            .showSnackBar(AppLocalizations.of(context).subscriptionLinkCopied);
      }
      return;
    }
    final box = context.findRenderObject() as RenderBox?;
    await SharePlus.instance.share(
      ShareParams(
        text: url,
        sharePositionOrigin:
            box == null ? null : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;
    final strings = AppLocalizations.of(context);
    final used = (sub.upload + sub.download).toInt();
    final total = sub.total;
    final expiration = sub.expire > 0
        ? DateTime.fromMillisecondsSinceEpoch(sub.expire * 1000)
        : null;
    final isLifetime = expiration == null;
    final trafficProgress = total > 0 ? (used / total).clamp(0.0, 1.0) : null;
    final locale = Localizations.localeOf(context).toString();
    final usage = formatTrafficBytes(used, locale, strings);
    final limit = formatTrafficBytes(total, locale, strings);
    final limitText = total > 0
        ? appLocalizations
            .subscriptionTrafficLimit('${limit.amount} ${limit.unit}')
        : appLocalizations.trafficUnlimited;
    final now = DateTime.now();
    final remaining = expiration?.difference(now);
    final (expired: isExpired, exhausted: isTrafficExhausted) =
        ref.watch(_subscriptionLimitsProvider);
    final reset = resetDate;
    final today = DateUtils.dateOnly(now);
    final showRefill = total > 0 &&
        !isExpired &&
        reset != null &&
        !reset.isBefore(today) &&
        (expiration == null || reset.isBefore(expiration));
    final refillText = !showRefill
        ? null
        : DateUtils.isSameDay(reset, today)
            ? strings.subscriptionRefillToday
            : DateUtils.isSameDay(reset, DateUtils.addDaysToDate(today, 1))
                ? strings.subscriptionRefillTomorrow
                : strings.subscriptionRefillOn(
                    DateFormat.MMMMd(locale).format(reset));
    final isEndingSoon = remaining != null &&
        remaining > Duration.zero &&
        remaining <= const Duration(days: 3);
    late final warningColor = ColorScheme.fromSeed(
      seedColor: const Color(0xffedaa43).harmonizeWith(colorScheme.primary),
      brightness: colorScheme.brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    ).primary;
    final statusColor = isExpired
        ? colorScheme.error
        : isEndingSoon
            ? warningColor
            : colorScheme.primary;
    final progressColor = switch ((isExpired, isTrafficExhausted)) {
      (true, _) => colorScheme.outline,
      (_, true) => colorScheme.error,
      _ => _isTrafficLow(used, total) ? warningColor : colorScheme.primary,
    };
    final usageColor = switch ((isExpired, isTrafficExhausted)) {
      (true, _) => colorScheme.onSurfaceVariant,
      (_, true) => colorScheme.error,
      _ => colorScheme.onSurface,
    };
    final expirationText = isLifetime
        ? appLocalizations.subscriptionLifetime
        : isExpired
            ? appLocalizations.subscriptionExpiredStatus
            : isEndingSoon
                ? (DateUtils.isSameDay(now, expiration)
                    ? appLocalizations.subscriptionEndsToday
                    : appLocalizations.subscriptionDaysLeft(
                        NumberFormat.decimalPattern(locale)
                            .format(math.max(1, remaining.inDays))))
                : appLocalizations.subscriptionUntil(
                    DateFormat('dd.MM.yyyy').format(expiration));
    final trafficUrl = buyTrafficUrl?.trim();
    final canBuyTraffic = !isExpired &&
        (trafficUrl?.isNotEmpty ?? false) &&
        _isTrafficLow(used, total);
    final emphasizeAction = isExpired || (isTrafficExhausted && canBuyTraffic);
    final actionUrl = canBuyTraffic ? trafficUrl : buyPlanUrl?.trim();
    final hasAction = actionUrl != null && actionUrl.isNotEmpty;
    final actionLabel = canBuyTraffic
        ? appLocalizations.traffic
        : isLifetime
            ? appLocalizations.plans
            : appLocalizations.renew;
    final actionIcon = Icon(
      canBuyTraffic ? Icons.add_rounded : Icons.credit_card_rounded,
      size: _smallButtonIconSize,
    );
    final updateLabel = appLocalizations.update;
    final amountStyle =
        (isAndroidTV ? textTheme.displaySmall : textTheme.displayMedium)!
            .copyWith(
      color: usageColor,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.5,
      fontFeatures: const [ui.FontFeature.tabularFigures()],
    );
    final unitStyle = textTheme.titleLarge!.copyWith(
      color: usageColor,
      fontWeight: FontWeight.w600,
    );
    final limitStyle =
        textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant);

    // Count the padded tap target towards the space around the visible row.
    final tapInset =
        isAndroidTV ? 0.0 : (kMinInteractiveDimension - _smallButtonHeight) / 2;
    return Container(
      width: double.infinity,
      padding: isAndroidTV
          ? const EdgeInsets.all(16)
          : EdgeInsets.fromLTRB(16, 16, 16, 16 - tapInset),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: colorScheme.surfaceContainerHigh,
      ),
      child: Column(
        children: [
          LayoutBuilder(builder: (context, constraints) {
            // Keep the trailing labels at their natural widths while leaving
            // room for the title and amount at large text scales.
            final trailingWidth =
                constraints.maxWidth - math.min(88.0, constraints.maxWidth / 3);
            final textDirection = Directionality.of(context);
            final textScaler = MediaQuery.textScalerOf(context);
            final textLocale = Localizations.localeOf(context);
            double measureWidth(String text, TextStyle? style,
                {double maxWidth = double.infinity}) {
              final painter = TextPainter(
                text: TextSpan(text: text, style: style),
                textDirection: textDirection,
                textScaler: textScaler,
                locale: textLocale,
              );
              try {
                painter.layout(maxWidth: maxWidth);
                return painter.width;
              } finally {
                painter.dispose();
              }
            }

            const usageGap = 5.0;
            final limitWidth =
                measureWidth(limitText, limitStyle, maxWidth: trailingWidth);
            final usageMaxWidth =
                math.max(0.0, constraints.maxWidth - 8 - limitWidth);
            final naturalWidth = measureWidth(usage.amount, amountStyle) +
                usageGap +
                measureWidth(usage.unit, amountStyle.merge(unitStyle));
            final scale = (usageMaxWidth / naturalWidth).clamp(0.0, 1.0);
            return Column(
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(
                      minHeight: 26, minWidth: double.infinity),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        appLocalizations.subscription,
                        style: context.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      Container(
                        padding: isExpired || isEndingSoon
                            ? const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 3)
                            : null,
                        decoration: isExpired || isEndingSoon
                            ? ShapeDecoration(
                                shape: const StadiumBorder(),
                                color: Color.alphaBlend(
                                  statusColor.withValues(alpha: 0.08),
                                  colorScheme.surfaceContainerHigh,
                                ),
                              )
                            : null,
                        child: Text(
                          expirationText,
                          textAlign: TextAlign.end,
                          style: textTheme.labelLarge?.copyWith(
                            color: statusColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: isAndroidTV ? 6 : 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          text: usage.amount,
                          children: [
                            WidgetSpan(
                              alignment: PlaceholderAlignment.baseline,
                              baseline: TextBaseline.alphabetic,
                              child: SizedBox(width: usageGap * scale),
                            ),
                            TextSpan(
                              text: usage.unit,
                              style: unitStyle.copyWith(
                                fontSize: unitStyle.fontSize! * scale,
                              ),
                            ),
                          ],
                        ),
                        semanticsLabel: '${usage.amount} ${usage.unit}',
                        maxLines: 1,
                        softWrap: false,
                        style: amountStyle.copyWith(
                          fontSize: amountStyle.fontSize! * scale,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: trailingWidth),
                      child: Text(
                        limitText,
                        textAlign: TextAlign.end,
                        style: limitStyle,
                      ),
                    ),
                  ],
                ),
              ],
            );
          }),
          if (trafficProgress != null) ...[
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: trafficProgress,
              semanticsLabel: appLocalizations.traffic,
              minHeight: 6,
              color: progressColor,
              stopIndicatorColor: progressColor,
              backgroundColor: colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(3),
            ),
            if (isTrafficExhausted) ...[
              const SizedBox(height: 8),
              Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(appLocalizations.trafficExhausted,
                      style: textTheme.labelLarge
                          ?.copyWith(color: colorScheme.error))),
            ],
            if (refillText != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  refillText,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ],
          SizedBox(
              height: (isAndroidTV ? 16 : (refillText == null ? 20 : 16)) -
                  tapInset),
          LayoutBuilder(
            builder: (context, constraints) {
              final scaler = MediaQuery.textScalerOf(context);
              final labelStyle =
                  textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600);

              double actionWidth(String label, double iconSize) {
                final painter = TextPainter(
                  text: TextSpan(text: label, style: labelStyle),
                  textDirection: Directionality.of(context),
                  textScaler: scaler,
                  maxLines: 1,
                )..layout();
                // Horizontal button padding and the gap between icon and label.
                final width = painter.width + iconSize + 24;
                painter.dispose();
                return width;
              }

              final gap = isAndroidTV ? 8.0 : 4.0;
              final available = constraints.maxWidth -
                  (isAndroidTV ? 0 : kMinInteractiveDimension + gap);
              final buttonWidth = hasAction ? (available - gap) / 2 : available;
              final stacked =
                  actionWidth(updateLabel, ExpressiveLoadingIndicator.size) >
                          buttonWidth ||
                      (hasAction &&
                          actionWidth(actionLabel, _smallButtonIconSize) >
                              buttonWidth);

              final textStyle = labelStyle!;
              final lineHeight =
                  scaler.scale(textStyle.fontSize!) * (textStyle.height ?? 1.4);
              final minHeight = isAndroidTV
                  ? kMinInteractiveDimension
                  : math.max(_smallButtonHeight, lineHeight + 8);
              final direction = Directionality.of(context);
              final reduceMotion = MediaQuery.disableAnimationsOf(context);
              BorderRadius radius(ConnectedButtonPosition position,
                      {bool pressed = false}) =>
                  position.radius(direction,
                      outer: minHeight / 2,
                      inner: pressed && !reduceMotion
                          ? ConnectedButtonPosition.pressedRadius
                          : ConnectedButtonPosition.restRadius);
              ButtonStyle actionStyle(ConnectedButtonPosition position,
                      {bool primary = false}) =>
                  FilledButton.styleFrom(
                    foregroundColor:
                        primary ? null : colorScheme.onSurfaceVariant,
                    backgroundColor:
                        primary ? null : colorScheme.surfaceContainerHighest,
                    enabledMouseCursor:
                        isWide ? SystemMouseCursors.click : null,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size(0, minHeight),
                    tapTargetSize: MaterialTapTargetSize.padded,
                    visualDensity: VisualDensity.standard,
                    textStyle: labelStyle,
                  ).copyWith(
                      shape: WidgetStateProperty.resolveWith((states) =>
                          RoundedRectangleBorder(
                              borderRadius: radius(position,
                                  pressed:
                                      states.contains(WidgetState.pressed)))));

              final shareLabel = system.isDesktop
                  ? appLocalizations.copyLink
                  : appLocalizations.share;
              Widget shareButton() => Builder(
                    builder: (buttonContext) => Tooltip(
                      message: shareLabel,
                      excludeFromSemantics: true,
                      child: SizedBox(
                        width: kMinInteractiveDimension,
                        child: FilledButton(
                          style: actionStyle(ConnectedButtonPosition.leading)
                              .copyWith(
                            padding:
                                const WidgetStatePropertyAll(EdgeInsets.zero),
                          ),
                          onPressed: (shareUrl?.trim().isNotEmpty ?? false)
                              ? () => unawaited(_share(buttonContext))
                              : null,
                          child: Icon(Icons.share_rounded,
                              semanticLabel: shareLabel,
                              size: _smallButtonIconSize),
                        ),
                      ),
                    ),
                  );

              final updatePosition = isAndroidTV
                  ? ConnectedButtonPosition.single
                  : hasAction && !stacked
                      ? ConnectedButtonPosition.middle
                      : ConnectedButtonPosition.trailing;
              final loadingForeground = colorScheme.onSurface;
              const refreshIcon =
                  Icon(Icons.refresh_rounded, size: _smallButtonIconSize);
              final update = TVFocusEffect(
                enabled: isAndroidTV,
                borderRadius: radius(updatePosition),
                scrollAlignment: 0.5,
                child: FilledButton.icon(
                  style: actionStyle(updatePosition).copyWith(
                    backgroundColor: isUpdating
                        ? WidgetStatePropertyAll(
                            colorScheme.surfaceContainerHighest)
                        : null,
                    foregroundColor: isUpdating
                        ? WidgetStatePropertyAll(loadingForeground)
                        : null,
                  ),
                  onPressed: isUpdating ? null : onUpdate,
                  icon: isUpdating
                      ? ExpressiveLoadingIndicator(
                          color: loadingForeground,
                          semanticsLabel: strings.updatingSubscription,
                          placeholder: refreshIcon,
                        )
                      : const SizedBox.square(
                          dimension: ExpressiveLoadingIndicator.size,
                          child: Center(child: refreshIcon),
                        ),
                  label: Text(
                    updateLabel,
                    maxLines: stacked ? null : 1,
                    overflow: stacked ? null : TextOverflow.ellipsis,
                  ),
                ),
              );

              Widget renewalButton() {
                final position = isAndroidTV || stacked
                    ? ConnectedButtonPosition.single
                    : ConnectedButtonPosition.trailing;
                final style = actionStyle(position, primary: true);
                void open() => unawaited(globalState.openUrl(actionUrl!));
                final label = Text(
                  actionLabel,
                  semanticsLabel:
                      canBuyTraffic ? appLocalizations.buyMoreTraffic : null,
                  maxLines: stacked ? null : 1,
                  overflow: stacked ? null : TextOverflow.ellipsis,
                );
                return TVFocusEffect(
                  enabled: isAndroidTV,
                  borderRadius: radius(position),
                  scrollAlignment: 0.5,
                  child: emphasizeAction
                      ? FilledButton.icon(
                          style: style,
                          onPressed: open,
                          icon: actionIcon,
                          label: label)
                      : FilledButton.tonalIcon(
                          style: style,
                          onPressed: open,
                          icon: actionIcon,
                          label: label),
                );
              }

              final row = Row(
                children: [
                  if (!isAndroidTV) ...[shareButton(), SizedBox(width: gap)],
                  Expanded(
                      child: isAndroidTV
                          ? TVPageEntry(
                              active: true, child: TVDrawerEdge(child: update))
                          : update),
                  if (!stacked && hasAction) ...[
                    SizedBox(width: gap),
                    Expanded(child: renewalButton()),
                  ],
                ],
              );
              return stacked
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        row,
                        if (hasAction) ...[
                          SizedBox(height: gap),
                          renewalButton()
                        ],
                      ],
                    )
                  : row;
            },
          ),
        ],
      ),
    );
  }
}

class RailConnectionAction extends ConsumerWidget {
  const RailConnectionAction({
    super.key,
    required this.railExpandProgress,
    required this.railLabelProgress,
    this.timerBelow = false,
  });

  // Reserve both lines so crossing midnight never moves the controls.
  static const _timerHeight = 32.0;
  static const _buttonHeight = 56.0;
  static const height = _timerHeight + _buttonHeight;

  final double railExpandProgress;
  final double railLabelProgress;
  final bool timerBelow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showButton = ref.watch(_showConnectButtonProvider);
    final timer = SizedBox(
      key: const ValueKey('rail-connection-timer'),
      height: _timerHeight,
      child: _ConnectionTime(compact: railExpandProgress < 0.4),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!timerBelow) timer,
        SizedBox(
          key: const ValueKey('rail-connection-button'),
          height: _buttonHeight,
          child: showButton
              ? _ConnectButton(
                  isReady: ref.watch(startButtonSelectorStateProvider
                      .select((state) => state.isInit)),
                  railExpandProgress: railExpandProgress,
                  railLabelProgress: railLabelProgress,
                )
              : null,
        ),
        if (timerBelow) timer,
      ],
    );
  }
}

class _ConnectionTime extends ConsumerWidget {
  const _ConnectionTime({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final runTime = ref.watch(runTimeProvider);
    if (runTime == null) return const SizedBox.shrink();
    final strings = AppLocalizations.of(context);
    final time = utils.getTimeText(runTime, strings);
    // The localized day prefix and clock cannot fit side by side in 56 dp.
    final separator = compact ? time.lastIndexOf(' ') : -1;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          separator < 0
              ? time
              : time.replaceRange(separator, separator + 1, '\n'),
          textAlign: TextAlign.center,
          semanticsLabel: '${strings.time} $time',
          textDirection: TextDirection.ltr,
          style: context.textTheme.labelSmall?.copyWith(
            height: 1.2,
            color: context.colorScheme.onSurfaceVariant,
            fontFamily: FontFamily.jetBrainsMono.value,
            fontFeatures: const [ui.FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

class _ConnectButton extends ConsumerStatefulWidget {
  const _ConnectButton({
    required this.isReady,
    this.railExpandProgress,
    this.railLabelProgress,
  });

  final bool isReady;
  final double? railExpandProgress;
  final double? railLabelProgress;

  @override
  ConsumerState<_ConnectButton> createState() => _ConnectButtonState();
}

class _ConnectButtonState extends ConsumerState<_ConnectButton> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'VPN connection action');
  bool _isChanging = false;
  bool _hasRequestedTVFocus = false;

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_isChanging) return;
    final isStart = ref.read(runTimeProvider) != null;
    if (!isStart && !ref.read(_showConnectButtonProvider)) return;
    setState(() => _isChanging = true);
    try {
      if (Platform.isAndroid) {
        await HapticFeedback.mediumImpact();
      }
      if (!isStart && (!mounted || !ref.read(_showConnectButtonProvider))) {
        return;
      }
      await globalState.appController.updateStatus(!isStart);
    } catch (error) {
      commonPrint.log('VPN status change failed: $error');
    } finally {
      if (mounted) {
        setState(() => _isChanging = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final strings = AppLocalizations.of(context);
    final progress = widget.railExpandProgress;
    final runTime = progress == null ? ref.watch(runTimeProvider) : null;
    final isAndroidTV = ref.watch(isAndroidTVProvider).valueOrNull ?? false;
    final isStart = progress == null
        ? runTime != null
        : ref.watch(runTimeProvider.select((value) => value != null));

    if (isAndroidTV && widget.isReady && !_hasRequestedTVFocus) {
      _hasRequestedTVFocus = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            !isTVNavigationDrawerFocused &&
            _focusNode.canRequestFocus) {
          _focusNode.requestFocus();
        }
      });
    }

    final Color bg;
    final Color fg;
    if (!widget.isReady || _isChanging) {
      bg = colorScheme.surfaceContainerHighest;
      fg = colorScheme.onSurface.withValues(alpha: 0.38);
    } else if (isStart) {
      bg = colorScheme.primaryContainer;
      fg = colorScheme.onPrimaryContainer;
    } else {
      bg = colorScheme.primary;
      fg = colorScheme.onPrimary;
    }

    final onPressed =
        widget.isReady && !_isChanging ? () => unawaited(_toggle()) : null;
    final labelStyle = context.textTheme.titleMedium?.copyWith(
      color: fg,
      fontWeight: FontWeight.w600,
    );
    final label = isStart ? strings.disableVpn : strings.enableVpn;
    final actionLabel = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text(label, style: labelStyle, maxLines: 1),
    );
    if (isAndroidTV && progress != null) {
      return TVFocusEffect(
        enabled: true,
        borderRadius: BorderRadius.circular(28),
        child: FilledButton(
          focusNode: _focusNode,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            backgroundColor: bg,
            foregroundColor: fg,
            shape: const StadiumBorder(),
          ),
          // Keep D-pad focus while the request runs. _toggle ignores repeats.
          onPressed: widget.isReady ? () => unawaited(_toggle()) : null,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(isStart ? Icons.pause_rounded : Icons.play_arrow_rounded,
                size: 24),
            const SizedBox(width: 8),
            Flexible(child: actionLabel),
          ]),
        ),
      );
    }
    if (progress != null) {
      return FloatingActionButton(
        heroTag: null,
        tooltip: progress == 0 ? label : null,
        focusNode: _focusNode,
        onPressed: onPressed,
        mouseCursor: onPressed == null
            ? SystemMouseCursors.basic
            : SystemMouseCursors.click,
        backgroundColor: bg,
        foregroundColor: fg,
        hoverColor: fg.withValues(alpha: 0.08),
        elevation: 0,
        hoverElevation: 0,
        focusElevation: 0,
        highlightElevation: 0,
        disabledElevation: 0,
        shape: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Icon(
                isStart ? Icons.pause_rounded : Icons.play_arrow_rounded,
                semanticLabel: progress > 0 ? label : null,
                size: 24,
              ),
              if (progress > 0)
                Expanded(
                  child: Opacity(
                    opacity: const Interval(0.3, 0.85)
                        .transform(widget.railLabelProgress ?? progress),
                    child: ExcludeSemantics(
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(start: 12),
                        child: actionLabel,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    final time = runTime == null ? null : utils.getTimeText(runTime, strings);
    final timerStyle = context.textTheme.titleSmall?.copyWith(
      color: fg,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.5,
      fontFamily: FontFamily.jetBrainsMono.value,
    );
    return LayoutBuilder(builder: (context, constraints) {
      double width(String text, TextStyle? style) => TextPainter.computeWidth(
            text: TextSpan(text: text, style: style),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
            locale: Localizations.localeOf(context),
            maxLines: 1,
          );
      // Two insets, the icon, and one gap on either side of the label.
      const chromeWidth = 2 * 16 + 24 + 2 * 8;
      final separate = time != null &&
          !isAndroidTV &&
          width(label, labelStyle) + width(time, timerStyle) + chromeWidth >
              constraints.maxWidth;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (separate) const SizedBox(height: 28, child: _ConnectionTime()),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: TVFocusEffect(
              enabled: isAndroidTV,
              borderRadius: BorderRadius.circular(28),
              scrollAlignment: 0,
              child: FilledButton(
                focusNode: _focusNode,
                autofocus: !isAndroidTV,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  backgroundColor: bg,
                  foregroundColor: fg,
                  disabledBackgroundColor: bg,
                  disabledForegroundColor: fg,
                  shape: const StadiumBorder(),
                ),
                onPressed: onPressed,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                        isStart
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        size: 24),
                    const SizedBox(width: 8),
                    if (time == null || separate)
                      Flexible(child: actionLabel)
                    else
                      actionLabel,
                    if (time != null && !separate) ...[
                      const SizedBox(width: 8),
                      Expanded(
                          child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerEnd,
                        child: Text(time,
                            textDirection: TextDirection.ltr,
                            style: timerStyle),
                      )),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    });
  }
}

class RailUpdateAction extends StatelessWidget {
  const RailUpdateAction(
      {super.key,
      required this.state,
      this.openDetails = false,
      this.expandProgress = 0,
      this.labelProgress = 0});

  final double expandProgress;
  final double labelProgress;

  final bool openDetails;

  final AppUpdateState state;

  Future<void> _showDetails(BuildContext context) {
    final updates = globalState.appController.appUpdateState;
    return showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        constraints: const BoxConstraints(maxWidth: 480),
        insetPadding: const EdgeInsets.all(16),
        clipBehavior: Clip.antiAlias,
        child: ValueListenableBuilder<AppUpdateState?>(
          valueListenable: updates,
          builder: (context, update, _) => SingleChildScrollView(
              child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (update != null) _AppUpdateBanner(state: update),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(end: 12),
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                        MaterialLocalizations.of(context).closeButtonLabel),
                  ),
                ),
              ),
            ],
          )),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = context.colorScheme;
    final downloading = state.phase == AppUpdatePhase.downloading;
    final percent = downloading && state.progress != null
        ? NumberFormat.percentPattern(
                Localizations.localeOf(context).toString())
            .format(state.progress)
        : null;
    final errorLabel = state.apk == null
        ? strings.appUpdateDownloadError
        : strings.appUpdateInstallError;
    final tooltip = switch (state.phase) {
      AppUpdatePhase.available =>
        '${strings.appUpdateNewVersion} ${state.version}',
      AppUpdatePhase.downloading => strings.downloadingAppUpdate,
      AppUpdatePhase.readyToInstall ||
      AppUpdatePhase.installing =>
        strings.install,
      AppUpdatePhase.failed => strings.appUpdateErrorDetails(errorLabel),
    };
    final onPressed = switch (state.phase) {
      AppUpdatePhase.available ||
      AppUpdatePhase.readyToInstall ||
      AppUpdatePhase.installing =>
        _AppUpdateBanner.actionFor(state),
      AppUpdatePhase.downloading || AppUpdatePhase.failed => () =>
          unawaited(_showDetails(context)),
    };
    final icon = switch (state.phase) {
      AppUpdatePhase.readyToInstall ||
      AppUpdatePhase.installing =>
        Icons.system_update_rounded,
      AppUpdatePhase.failed => Icons.info_outline_rounded,
      _ => Icons.download_rounded,
    };
    final expanded = expandProgress > 0;
    final label = switch (state.phase) {
      AppUpdatePhase.available => strings.appUpdateNewVersion,
      AppUpdatePhase.failed => errorLabel,
      _ => tooltip,
    };
    final style = context.textTheme.labelLarge
        ?.copyWith(color: colors.onTertiaryContainer);
    final Widget content;
    if (downloading && expandProgress < 0.6) {
      content = SizedBox.square(
        dimension: 44,
        child: Stack(alignment: Alignment.center, children: [
          if (percent != null || !MediaQuery.disableAnimationsOf(context))
            Positioned.fill(
              child: CircularProgressIndicator(
                value: state.progress,
                strokeWidth: 3,
                color: colors.onTertiaryContainer,
                backgroundColor: Colors.transparent,
              ),
            ),
          if (percent == null)
            const Icon(Icons.download_rounded, size: 20)
          else
            Padding(
              padding: const EdgeInsets.all(6),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  percent,
                  maxLines: 1,
                  style: context.textTheme.labelMedium?.copyWith(
                    color: colors.onTertiaryContainer,
                    fontFeatures: const [ui.FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
        ]),
      );
    } else if (downloading &&
        percent == null &&
        MediaQuery.disableAnimationsOf(context)) {
      content = Text(tooltip,
          maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
    } else if (downloading) {
      content = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(children: [
          Expanded(
              child: DownloadProgress(value: state.progress, label: tooltip)),
          if (percent != null) ...[
            const SizedBox(width: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 76),
              child: FittedBox(
                  fit: BoxFit.scaleDown, child: Text(percent, style: style)),
            ),
          ],
        ]),
      );
    } else {
      content = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(children: [
          Icon(icon, size: 24),
          if (expanded)
            Expanded(
              child: Opacity(
                opacity: const Interval(0.3, 0.85).transform(labelProgress),
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 12),
                  child: Text(label,
                      maxLines: state.phase == AppUpdatePhase.failed ? 2 : 1,
                      overflow: TextOverflow.ellipsis,
                      style: style),
                ),
              ),
            ),
        ]),
      );
    }
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: SizedBox(
        width: expanded ? double.infinity : 56,
        height: 56,
        child: Semantics(
          value: percent,
          child: IconButton.filledTonal(
            onPressed: openDetails
                ? () => unawaited(_showDetails(context))
                : onPressed,
            tooltip: tooltip,
            style: IconButton.styleFrom(
              backgroundColor: colors.tertiaryContainer,
              foregroundColor: colors.onTertiaryContainer,
              enabledMouseCursor: SystemMouseCursors.click,
              padding: const EdgeInsets.all(6),
              shape: const RoundedSuperellipseBorder(
                borderRadius: BorderRadius.all(Radius.circular(16)),
              ),
            ),
            icon: ExcludeSemantics(child: content),
          ),
        ),
      ),
    );
  }
}

class _AppUpdateBanner extends StatelessWidget {
  const _AppUpdateBanner({required this.state, this.isAndroidTV = false});

  final AppUpdateState state;
  final bool isAndroidTV;

  String _message() => switch (state.phase) {
        AppUpdatePhase.available => appLocalizations.appUpdateAvailable,
        AppUpdatePhase.downloading => appLocalizations.downloadingAppUpdate,
        AppUpdatePhase.readyToInstall ||
        AppUpdatePhase.installing =>
          appLocalizations.appUpdateReady,
        AppUpdatePhase.failed => switch (state.failure) {
            AppUpdateFailure.assetNotFound =>
              appLocalizations.appUpdateAssetNotFound,
            AppUpdateFailure.verificationFailed =>
              appLocalizations.appUpdateVerificationFailed,
            AppUpdateFailure.downloadFailed =>
              appLocalizations.appUpdateDownloadFailed,
            AppUpdateFailure.invalidPackage =>
              appLocalizations.appUpdateInvalidPackage,
            AppUpdateFailure.permissionDenied =>
              appLocalizations.appUpdateInstallPermissionDenied,
            AppUpdateFailure.installerUnavailable ||
            null =>
              appLocalizations.appUpdateInstallFailed,
          },
      };

  String _actionLabel() => switch (state.phase) {
        AppUpdatePhase.available => appLocalizations.downloadUpdate,
        AppUpdatePhase.downloading => appLocalizations.cancel,
        AppUpdatePhase.readyToInstall ||
        AppUpdatePhase.installing =>
          appLocalizations.install,
        AppUpdatePhase.failed =>
          state.apk == null ? appLocalizations.retry : appLocalizations.install,
      };

  static VoidCallback? actionFor(AppUpdateState state) => switch (state.phase) {
        AppUpdatePhase.available => Platform.isAndroid
            ? () => unawaited(
                  globalState.appController.downloadAndroidAppUpdate(),
                )
            : () => unawaited(
                  globalState.appController.openAppUpdateDownload(),
                ),
        AppUpdatePhase.downloading =>
          globalState.appController.cancelAndroidAppUpdateDownload,
        AppUpdatePhase.readyToInstall => () => unawaited(
              globalState.appController.installAndroidAppUpdate(),
            ),
        AppUpdatePhase.installing => null,
        AppUpdatePhase.failed => state.apk == null
            ? () => unawaited(
                  globalState.appController.downloadAndroidAppUpdate(),
                )
            : () => unawaited(
                  globalState.appController.installAndroidAppUpdate(),
                ),
      };

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final isAvailable = state.phase == AppUpdatePhase.available;
    final isDownloading = state.phase == AppUpdatePhase.downloading;
    final isInstalling = state.phase == AppUpdatePhase.installing;
    final action = OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: colorScheme.onTertiaryContainer,
        minimumSize: Size(0, isAndroidTV ? 48 : 40),
        padding: EdgeInsets.symmetric(horizontal: isAndroidTV ? 20 : 14),
        side: BorderSide(
          color: colorScheme.onTertiaryContainer.withValues(alpha: 0.48),
        ),
        shape: const StadiumBorder(),
        textStyle: context.textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      onPressed: actionFor(state),
      child: isInstalling
          ? ExpressiveLoadingIndicator(
              color: colorScheme.onTertiaryContainer,
              semanticsLabel: appLocalizations.install,
              placeholder: const Icon(Icons.system_update_rounded),
            )
          : Text(_actionLabel()),
    );
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 72),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: colorScheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(24),
      ),
      child: LayoutBuilder(builder: (context, constraints) {
        final message = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isAvailable) ...[
              Text(
                _message(),
                style: (isAndroidTV
                        ? context.textTheme.bodyMedium
                        : context.textTheme.bodySmall)
                    ?.copyWith(
                  color: colorScheme.onTertiaryContainer,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                state.version,
                style: context.textTheme.titleMedium?.copyWith(
                  color: colorScheme.onTertiaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ] else
              Text(
                _message(),
                style: context.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onTertiaryContainer,
                  fontWeight: FontWeight.w500,
                  height: 1.3,
                ),
              ),
            if (isDownloading) ...[
              const SizedBox(height: 8),
              DownloadProgress(
                value: state.progress,
                label: appLocalizations.downloadingAppUpdate,
              ),
            ],
          ],
        );
        final button = isAndroidTV
            ? TVDrawerEdge(
                child: TVFocusEffect(
                  enabled: true,
                  borderRadius: BorderRadius.circular(24),
                  child: action,
                ),
              )
            : action;
        if (constraints.maxWidth <
            16 * MediaQuery.textScalerOf(context).scale(14)) {
          return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [message, const SizedBox(height: 12), button]);
        }
        return Row(children: [
          Expanded(child: message),
          const SizedBox(width: 8),
          button
        ]);
      }),
    );
  }
}

class _EmptyHero extends StatelessWidget {
  const _EmptyHero();

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: ShapeDecoration(
        color: colorScheme.surfaceContainerHigh.withValues(alpha: 0.9),
        shape: const RoundedSuperellipseBorder(
          borderRadius: BorderRadius.all(Radius.circular(32)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox.square(
            dimension: 96,
            child: _OnboardingLogo(),
          ),
          const SizedBox(height: 24),
          Text(
            appLocalizations.profileOnboardingTitle,
            textAlign: TextAlign.center,
            style: context.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            appLocalizations.profileOnboardingMessage,
            textAlign: TextAlign.center,
            style: context.textTheme.bodyLarge?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: FilledButton.icon(
              autofocus: true,
              onPressed: () => unawaited(showAddProfileSheet(context)),
              icon: const Icon(Icons.add_rounded),
              label: Text(appLocalizations.addProfile),
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingLogo extends StatelessWidget {
  const _OnboardingLogo();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SvgPicture.asset(
          'assets/images/icon_tile.svg',
          fit: BoxFit.contain,
          colorFilter: ColorFilter.mode(
            context.colorScheme.primary,
            BlendMode.srcIn,
          ),
        ),
      );
}

class _ServiceLink {
  const _ServiceLink({
    required this.label,
    required this.icon,
    this.url,
    this.open,
  }) : assert((url == null) != (open == null), 'Provide a URL or an action');

  final String label;
  final IconData icon;
  final String? url;
  final Future<void> Function(BuildContext)? open;
}

class _ServiceLinksCard extends StatelessWidget {
  const _ServiceLinksCard({
    required this.links,
    required this.isAndroidTV,
    this.bottomPadding,
    this.isWide = false,
  });

  final List<_ServiceLink> links;
  final bool isAndroidTV;
  final double? bottomPadding;
  final bool isWide;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    if (isAndroidTV) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (index, link) in links.indexed) ...[
          if (index > 0) const SizedBox(height: 3),
          TVDrawerEdge(
              child: _ServiceLinkButton(
            link: link,
            isFirst: index == 0,
            isLast: index == links.length - 1,
            isAndroidTV: true,
          )),
        ],
      ]);
    }
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(16, 28, 16, bottomPadding ?? 16),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: isWide
            ? BorderRadius.circular(28)
            : const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            appLocalizations.serviceLinks,
            style: context.textTheme.titleLarge?.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 20),
          for (var index = 0; index < links.length; index++) ...[
            _ServiceLinkButton(
              link: links[index],
              isFirst: index == 0,
              isLast: index == links.length - 1,
              isAndroidTV: false,
              isWide: isWide,
            ),
            if (index != links.length - 1) const SizedBox(height: 2),
          ],
        ],
      ),
    );
  }
}

class _ServiceLinkButton extends StatefulWidget {
  const _ServiceLinkButton({
    required this.link,
    required this.isFirst,
    required this.isLast,
    required this.isAndroidTV,
    this.isWide = false,
  });

  final _ServiceLink link;
  final bool isFirst;
  final bool isLast;
  final bool isAndroidTV;
  final bool isWide;

  @override
  State<_ServiceLinkButton> createState() => _ServiceLinkButtonState();
}

class _ServiceLinkButtonState extends State<_ServiceLinkButton> {
  var _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final outerRadius = Radius.circular(widget.isAndroidTV ? 16 : 20);
    const innerRadius = Radius.circular(4);
    final colorScheme = context.colorScheme;
    final background = widget.isAndroidTV
        ? colorScheme.surfaceContainerHigh
        : colorScheme.brightness == Brightness.dark
            ? colorScheme.surfaceContainerHigh
            : colorScheme.surfaceContainerLowest;
    final borderRadius = BorderRadius.only(
      topLeft: widget.isFirst ? outerRadius : innerRadius,
      topRight: widget.isFirst ? outerRadius : innerRadius,
      bottomLeft: widget.isLast ? outerRadius : innerRadius,
      bottomRight: widget.isLast ? outerRadius : innerRadius,
    );

    return TVFocusEffect(
      inset: true,
      enabled: widget.isAndroidTV,
      borderRadius: borderRadius,
      scrollAlignment: 0.55,
      child: AnimatedScale(
        scale:
            _isPressed && !MediaQuery.disableAnimationsOf(context) ? 0.985 : 1,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: Material(
          color: background,
          shape: RoundedRectangleBorder(borderRadius: borderRadius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            mouseCursor: widget.isWide ? SystemMouseCursors.click : null,
            focusColor: colorScheme.primary.withValues(alpha: 0.24),
            onTap: () => unawaited(widget.link.open?.call(context) ??
                globalState.openUrl(widget.link.url!)),
            onHighlightChanged: (value) {
              if (_isPressed != value) setState(() => _isPressed = value);
            },
            child: ConstrainedBox(
              constraints:
                  BoxConstraints(minHeight: widget.isAndroidTV ? 54 : 60),
              child: Padding(
                padding: widget.isAndroidTV
                    ? const EdgeInsets.symmetric(horizontal: 16, vertical: 8)
                    : const EdgeInsetsDirectional.fromSTEB(12, 10, 16, 10),
                child: Row(
                  children: [
                    Container(
                      width: widget.isAndroidTV ? 34 : 40,
                      height: widget.isAndroidTV ? 34 : 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: colorScheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        widget.link.icon,
                        size: 22,
                        color: colorScheme.onSecondaryContainer,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        widget.link.label,
                        style: context.textTheme.bodyLarge?.copyWith(
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Icon(
                      widget.isAndroidTV
                          ? Icons.chevron_right_rounded
                          : Icons.open_in_new_rounded,
                      size: 20,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
