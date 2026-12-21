import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:animations/animations.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/common/constant.dart';
import 'package:gektusclashx/common/navigator.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:gektusclashx/providers/app.dart';
import 'package:gektusclashx/services/news/feed.dart';
import 'package:gektusclashx/services/news/repository.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/widgets/effect.dart';
import 'package:gektusclashx/widgets/icon.dart';
import 'package:gektusclashx/widgets/progress_theme.dart';
import 'package:gektusclashx/widgets/scaffold.dart';
import 'package:gektusclashx/widgets/text.dart';
import 'package:gektusclashx/widgets/tv_navigation_drawer.dart';

import 'article.dart';
import 'common.dart';

export 'article.dart';

const _newsCardRadius = BorderRadius.all(Radius.circular(20));

/// A tappable preview of the latest post, with a separate link to the feed.
class NewsCard extends ConsumerWidget {
  const NewsCard({
    super.key,
    required this.url,
    this.tag,
    this.drawerAtLeft = false,
    this.isWide = false,
  });
  final String url;
  final String? tag;
  final bool drawerAtLeft;
  final bool isWide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final feed = ref.watch(newsFeedProvider(url));
    final tv = ref.watch(isAndroidTVProvider).valueOrNull ?? false;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final inset = tv ? 20.0 : 16.0;
    final colors = theme.colorScheme;
    final panelColor =
        tv ? colors.surfaceContainerHigh : colors.surfaceContainer;
    Widget drawerEdge(Widget child) =>
        tv && drawerAtLeft ? TVDrawerEdge(child: child) : child;
    Widget panel(Widget child) => Card.filled(
          margin: EdgeInsets.zero,
          color: panelColor,
          shape: const RoundedRectangleBorder(borderRadius: _newsCardRadius),
          clipBehavior: Clip.antiAlias,
          semanticContainer: false,
          child: child,
        );
    final content = feed.when(
      skipLoadingOnReload: true,
      data: (result) {
        final articles = result.feed.forTag(tag).articles;
        if (articles.isEmpty) {
          return panel(Padding(
              padding: EdgeInsets.all(inset), child: Text(strings.newsEmpty)));
        }
        final article = articles.first;
        final image = article.image;
        final preview = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (image != null)
              AspectRatio(
                aspectRatio: 2,
                child: NewsCover(
                  url: image,
                  fit: BoxFit.contain,
                  borderRadius: BorderRadius.zero,
                ),
              ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: inset, vertical: 12),
              child: _ArticlePreview(article: article, compact: true),
            ),
            if (result.isStale)
              Padding(
                padding: EdgeInsets.fromLTRB(inset, 0, inset, 12),
                child:
                    Text(strings.newsCached, style: theme.textTheme.bodySmall),
              ),
          ],
        );
        Widget previewCard(VoidCallback openArticle) => panel(Semantics(
              button: true,
              child: isWide
                  ? Stack(
                      children: [
                        preview,
                        Positioned.fill(
                          child: Material(
                            type: MaterialType.transparency,
                            child: InkWell(
                              mouseCursor: SystemMouseCursors.click,
                              hoverColor: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.12),
                              onTap: openArticle,
                            ),
                          ),
                        ),
                      ],
                    )
                  : InkWell(
                      mouseCursor: SystemMouseCursors.click,
                      onTap: openArticle,
                      child: preview),
            ));
        final card = _ArticleLauncher(
          article: article,
          wide: isWide && !tv,
          color: panelColor,
          builder: previewCard,
        );
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            drawerEdge(TVFocusEffect(
              enabled: tv,
              borderRadius: _newsCardRadius,
              scrollAlignment: 0.5,
              child: card,
            )),
            const SizedBox(height: 6),
            Center(
              child: drawerEdge(TVFocusEffect(
                enabled: tv,
                borderRadius: _newsCardRadius,
                scrollAlignment: 0.5,
                child: FilledButton.tonal(
                  style: FilledButton.styleFrom(
                    enabledMouseCursor: SystemMouseCursors.click,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  onPressed: () =>
                      unawaited(showNewsFeed(context, url, tag: tag)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.newspaper_rounded, size: 18),
                      const SizedBox(width: 8),
                      Flexible(child: Text(strings.allNews)),
                      const SizedBox(width: 12),
                      Badge(
                        backgroundColor: theme.colorScheme.secondary,
                        textColor: theme.colorScheme.onSecondary,
                        label: Text(MaterialLocalizations.of(context)
                            .formatDecimal(articles.length)),
                      ),
                    ],
                  ),
                ),
              )),
            ),
          ],
        );
      },
      loading: () => panel(NewsCardSkeleton(inset: inset)),
      error: (_, __) => panel(Padding(
          padding: EdgeInsets.all(inset),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(strings.news, style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            Text(strings.newsLoadFailed, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 12),
            OutlinedButton.icon(
                style: isWide
                    ? OutlinedButton.styleFrom(
                        enabledMouseCursor: SystemMouseCursors.click,
                      )
                    : null,
                onPressed: () => refreshNews(ref, url),
                icon: const Icon(Icons.refresh_rounded),
                label: Text(strings.retry)),
          ]))),
    );
    if (reduceMotion) return content;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 150),
      reverseDuration: Duration.zero,
      switchInCurve: const Cubic(.31, .94, .34, 1),
      layoutBuilder: (current, _) => current ?? const SizedBox.shrink(),
      child: KeyedSubtree(
        key: ValueKey(feed.isLoading && !feed.hasValue && !feed.hasError),
        child: content,
      ),
    );
  }
}

/// A quiet placeholder only for an empty cache. Existing posts stay visible
/// while their feed refreshes; no looping animation is needed for reduced motion.
class NewsCardSkeleton extends StatelessWidget {
  const NewsCardSkeleton({super.key, this.inset = 16});
  final double inset;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    Widget bar(double width, double height) => FractionallySizedBox(
        alignment: AlignmentDirectional.centerStart,
        widthFactor: width,
        child: Container(
            height: height,
            decoration: BoxDecoration(
                color: colors.onSurface.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16))));
    final text = Padding(
        padding: EdgeInsets.symmetric(horizontal: inset, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            bar(0.72, 20),
            const SizedBox(height: 4),
            bar(0.85, 16),
          ],
        ));
    return Semantics(
        label: AppLocalizations.of(context).newsLoading,
        child: ExcludeSemantics(
            child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
                aspectRatio: 2,
                child: ColoredBox(
                    color: colors.onSurface.withValues(alpha: 0.06))),
            text,
          ],
        )));
  }
}

/// Wide windows use the same reading page from the feed and the dashboard.
/// Reducing motion changes the transition, never the destination.
class _ArticleLauncher extends StatelessWidget {
  const _ArticleLauncher(
      {required this.article,
      required this.wide,
      required this.color,
      required this.builder});
  final NewsArticle article;
  final bool wide;
  final Color color;
  final Widget Function(VoidCallback open) builder;

  @override
  Widget build(BuildContext context) {
    if (!wide) {
      return builder(() => unawaited(showNewsArticle(context, article)));
    }
    final reader = Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: NewsArticleView(article: article),
          ),
        ),
      ),
    );
    if (Theme.of(context).platform == TargetPlatform.android) {
      return builder(
          () => unawaited(BaseNavigator.push<void>(context, reader)));
    }
    return OpenContainer<void>(
      tappable: false,
      transitionDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 300),
      closedColor: color,
      closedElevation: 0,
      closedShape: const RoundedRectangleBorder(borderRadius: _newsCardRadius),
      openColor: Theme.of(context).colorScheme.surface,
      openElevation: 0,
      closedBuilder: (_, openArticle) => builder(openArticle),
      openBuilder: (_, __) => reader,
    );
  }
}

class _FeedCard extends StatelessWidget {
  const _FeedCard(
      {super.key, required this.article, required this.tv, required this.wide});
  final NewsArticle article;
  final bool tv;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final strings = AppLocalizations.of(context);
    final image = article.image;
    final inset = tv ? 20.0 : 16.0;
    return TVFocusEffect(
      enabled: tv,
      borderRadius: _newsCardRadius,
      child: _ArticleLauncher(
        article: article,
        wide: wide,
        color: colors.surfaceContainerHigh,
        builder: (open) => Card.filled(
          margin: EdgeInsets.zero,
          color: colors.surfaceContainerHigh,
          clipBehavior: Clip.antiAlias,
          shape: const RoundedRectangleBorder(borderRadius: _newsCardRadius),
          child: InkWell(
            canRequestFocus: !tv,
            mouseCursor: SystemMouseCursors.click,
            onTap: open,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (image != null)
                      AspectRatio(
                        aspectRatio: 2,
                        child: NewsCover(
                            url: image,
                            fit: BoxFit.contain,
                            borderRadius: BorderRadius.zero),
                      ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(inset, inset, inset, 12),
                      child: _ArticlePreview(article: article, compact: true),
                    ),
                  ],
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(inset, 0, inset, inset),
                  child: Row(children: [
                    Expanded(
                        child: Text(newsDate(context, article.publishedAt),
                            style: theme.textTheme.bodySmall
                                ?.copyWith(color: colors.onSurfaceVariant))),
                    const SizedBox(width: 8),
                    if (wide)
                      Flexible(
                        child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Flexible(
                                  child: Text(strings.readNews,
                                      style: theme.textTheme.labelLarge
                                          ?.copyWith(color: colors.primary))),
                              const SizedBox(width: 4),
                              Icon(Icons.arrow_forward_rounded,
                                  color: colors.primary, size: 18),
                            ]),
                      )
                    else
                      FilledButton.tonal(
                          onPressed: open,
                          style: FilledButton.styleFrom(
                              enabledMouseCursor: SystemMouseCursors.click),
                          child: Text(strings.readNews)),
                  ]),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

double _stackedCoverHeight(double width) =>
    (width * 9 / 16).clamp(120.0, 320.0);

/// A bounded cover for post previews.
class NewsCover extends StatelessWidget {
  const NewsCover(
      {super.key,
      required this.url,
      this.fit = BoxFit.cover,
      this.borderRadius = _newsCardRadius});
  final Uri url;
  final BoxFit fit;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return LayoutBuilder(builder: (context, constraints) {
      final height = _stackedCoverHeight(constraints.maxWidth);
      final cacheWidth =
          (constraints.maxWidth * MediaQuery.devicePixelRatioOf(context))
              .ceil();
      return ClipRRect(
          borderRadius: borderRadius,
          child: SizedBox(
              height: height,
              width: double.infinity,
              child: ColoredBox(
                  color: colors.surfaceContainerLowest,
                  child: CachedNetworkImage(
                    fadeInDuration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 150),
                    fadeOutDuration: Duration.zero,
                    imageUrl: url.toString(),
                    fit: fit,
                    memCacheWidth: cacheWidth,
                    imageBuilder: fit == BoxFit.contain
                        ? (context, provider) {
                            // Both layers share the decoded image used by the cache.
                            final image = ResizeImage.resizeIfNeeded(
                                cacheWidth, null, provider);
                            return Stack(
                              fit: StackFit.expand,
                              children: [
                                ImageFiltered(
                                  imageFilter: ImageFilter.blur(
                                      sigmaX: 18,
                                      sigmaY: 18,
                                      tileMode: TileMode.clamp),
                                  child: Image(
                                      image: image,
                                      fit: BoxFit.fill,
                                      excludeFromSemantics: true),
                                ),
                                Image(
                                    image: image,
                                    fit: BoxFit.contain,
                                    excludeFromSemantics: true),
                              ],
                            );
                          }
                        : null,
                    placeholder: (_, __) => const SizedBox.expand(),
                    errorWidget: (_, __, ___) => Center(
                        child: Icon(Icons.image_not_supported_outlined,
                            color: colors.onSurfaceVariant, size: 32)),
                  ))));
    });
  }
}

class _ArticlePreview extends StatelessWidget {
  const _ArticlePreview({required this.article, this.compact = false});
  final NewsArticle article;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Semantics(
          header: true,
          child: EmojiText(newsTitle(context, article),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: newsHeadingStyle(context))),
      if (article.excerpt.isNotEmpty) ...[
        SizedBox(height: compact ? 4 : 16),
        EmojiText(article.excerpt,
            maxLines: compact ? 2 : 3,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      ],
    ]);
  }
}

Future<void> showNewsFeed(BuildContext context, String url,
    {String? tag}) async {
  await BaseNavigator.push<void>(context, NewsPage(url: url, tag: tag));
}

class NewsPage extends ConsumerWidget {
  const NewsPage({super.key, required this.url, this.tag});
  final String url;
  final String? tag;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final result = ref.watch(newsFeedProvider(url));
    final tv = ref.watch(isAndroidTVProvider).valueOrNull ?? false;
    final width = MediaQuery.sizeOf(context).width;
    final wide = !tv && width >= maxMobileWidth;
    final twoColumns = !tv &&
        width >= maxLaptopWidth &&
        width / (MediaQuery.textScalerOf(context).scale(16) / 16) >=
            maxLaptopWidth;
    final columns = twoColumns ? 2 : 1;
    return CommonScaffold(
      title: strings.news,
      enableAppBarScrolledUnderEffect: true,
      actions: [
        CommonHeaderIconButton(
            tooltip: strings.update,
            onPressed:
                result.isLoading || (result.valueOrNull?.isRefreshing ?? false)
                    ? null
                    : () => refreshNews(ref, url),
            icon: const Icon(Icons.refresh_rounded))
      ],
      body: SafeArea(
          top: false,
          child: Center(
              child: ConstrainedBox(
                  constraints:
                      BoxConstraints(maxWidth: twoColumns || tv ? 1120 : 668),
                  child: RefreshProgressOverlay(
                    active: result.isLoading ||
                        (result.valueOrNull?.isRefreshing ?? false),
                    semanticsLabel: strings.newsLoading,
                    child: result.when(
                      skipLoadingOnReload: true,
                      loading: () => const SizedBox.shrink(),
                      error: (_, __) => Center(
                          child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(strings.newsLoadFailed),
                                    const SizedBox(height: 16),
                                    OutlinedButton(
                                        onPressed: () => refreshNews(ref, url),
                                        child: Text(strings.retry)),
                                  ]))),
                      data: (data) {
                        final articles = data.feed.forTag(tag).articles;
                        final sourceVisible = data.feed.title.isNotEmpty ||
                            data.feed.link != null;
                        final prefixCount =
                            (sourceVisible ? 1 : 0) + (data.isStale ? 1 : 0);
                        return ListView.separated(
                            padding: EdgeInsets.fromLTRB(
                                wide ? 24 : 16, 12, wide ? 24 : 16, 24),
                            itemCount: prefixCount +
                                (articles.isEmpty
                                    ? 1
                                    : (articles.length / columns).ceil()),
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 16),
                            itemBuilder: (context, index) {
                              if (sourceVisible && index == 0) {
                                return _FeedSource(
                                    feed: data.feed, isAndroidTV: tv);
                              }
                              if (data.isStale &&
                                  index == (sourceVisible ? 1 : 0)) {
                                return Text(strings.newsCached);
                              }
                              if (articles.isEmpty) {
                                return Text(strings.newsEmpty);
                              }
                              final start = (index - prefixCount) * columns;
                              Widget card(int i) => _FeedCard(
                                  key: ValueKey(articles[i].id),
                                  article: articles[i],
                                  tv: tv,
                                  wide: wide);
                              if (!twoColumns) return card(start);
                              final hasNext = start + 1 < articles.length;
                              // Align footers within a pair, without leaving a
                              // banner-sized hole in a text-only card.
                              final align = hasNext &&
                                  (articles[start].image == null) ==
                                      (articles[start + 1].image == null);
                              final row = Row(
                                crossAxisAlignment: align
                                    ? CrossAxisAlignment.stretch
                                    : CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: card(start)),
                                  const SizedBox(width: 16),
                                  Expanded(
                                      child: hasNext
                                          ? card(start + 1)
                                          : const SizedBox.shrink()),
                                ],
                              );
                              return align ? IntrinsicHeight(child: row) : row;
                            });
                      },
                    ),
                  )))),
    );
  }
}

class _FeedSource extends StatelessWidget {
  const _FeedSource({required this.feed, required this.isAndroidTV});
  final NewsFeed feed;
  final bool isAndroidTV;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppLocalizations.of(context);
    final link = feed.link;
    final username = feed.telegramUsername;
    final telegram = link != null &&
        const {'t.me', 'telegram.me', 'www.t.me', 'www.telegram.me'}
            .contains(link.host.toLowerCase());
    final target = username == null ? link : link!.replace(path: '/$username');
    final identity = Row(children: [
      ClipOval(
          child: SizedBox.square(
              dimension: 48,
              child: feed.icon == null
                  ? ColoredBox(
                      color: theme.colorScheme.secondaryContainer,
                      child: const Icon(Icons.rss_feed_rounded))
                  : CachedNetworkImage(
                      imageUrl: feed.icon.toString(),
                      fit: BoxFit.cover,
                      memCacheWidth:
                          (48 * MediaQuery.devicePixelRatioOf(context)).ceil(),
                      errorWidget: (_, __, ___) => ColoredBox(
                          color: theme.colorScheme.secondaryContainer,
                          child: const Icon(Icons.rss_feed_rounded))))),
      const SizedBox(width: 16),
      Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        EmojiText(feed.title.isNotEmpty ? feed.title : link!.host,
            style: theme.textTheme.titleMedium),
        if (username != null) ...[
          const SizedBox(height: 4),
          Text('@$username',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ],
      ])),
    ]);
    final action = target == null
        ? null
        : TVFocusEffect(
            enabled: isAndroidTV,
            borderRadius: BorderRadius.circular(isAndroidTV ? 24 : 20),
            scrollAlignment: 0.55,
            child: SizedBox(
              height: isAndroidTV ? 48 : null,
              child: FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                      enabledMouseCursor: SystemMouseCursors.click),
                  onPressed: () =>
                      unawaited(globalState.openUrl(target.toString())),
                  icon: telegram
                      ? const TelegramIcon(size: 20)
                      : const Icon(Icons.open_in_new_rounded, size: 20),
                  label: Text(
                      telegram ? strings.newsSubscribe : strings.newsOpenFeed)),
            ),
          );
    return Card.filled(
      margin: EdgeInsets.zero,
      color: theme.colorScheme.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(borderRadius: _newsCardRadius),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(builder: (context, constraints) {
          if (constraints.maxWidth /
                  (MediaQuery.textScalerOf(context).scale(16) / 16) <
              420) {
            return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  identity,
                  if (action != null) ...[
                    const SizedBox(height: 12),
                    action,
                  ],
                ]);
          }
          return Row(children: [
            Expanded(child: identity),
            if (action != null) ...[const SizedBox(width: 16), action]
          ]);
        }),
      ),
    );
  }
}
