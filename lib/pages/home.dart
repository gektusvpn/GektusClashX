import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/common/motion.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/notify/views.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/views/dashboard/widgets/hero_connect.dart';
import 'package:gektusclashx/views/profiles/profile_switcher.dart';
import 'package:gektusclashx/widgets/widgets.dart';
import 'package:intl/intl.dart' show Intl;

typedef OnSelected = void Function(int index);

String _navigationLabel(
  PageLabel label,
  AppLocalizations localizations,
) =>
    switch (label) {
      PageLabel.proxies => localizations.locations,
      PageLabel.tools => localizations.settings,
      _ => Intl.message(label.name),
    };

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return HomeBackScope(
      child: Consumer(
        builder: (_, ref, child) {
          final isAndroidTV =
              ref.watch(isAndroidTVProvider).valueOrNull ?? false;
          // Use the viewport for layout in the frame that receives the resize.
          final viewMode = isAndroidTV
              ? ViewMode.mobile
              : utils.getViewMode(MediaQuery.sizeOf(context).width);
          final isCompact = viewMode == ViewMode.mobile;
          final hasProfile = ref.watch(
            startButtonSelectorStateProvider.select(
              (state) => state.hasProfile,
            ),
          );
          if (!hasProfile) {
            return CommonScaffold(
              key: globalState.homeScaffoldKey,
              showAppBar: false,
              appBarStateId: PageLabel.dashboard,
              body: HeroConnect(viewMode: viewMode),
              bottomNavigationBar: (isCompact || isAndroidTV) &&
                      globalState.isAppControllerReady
                  ? ValueListenableBuilder<AppUpdateState?>(
                      valueListenable: globalState.appController.appUpdateState,
                      builder: (_, update, __) => update == null
                          ? const SizedBox.shrink()
                          : const HomeActionArea(),
                    )
                  : null,
            );
          }

          final state = ref.watch(homeStateProvider);
          final navigationItems = state.navigationItems;
          final pageLabel = state.pageLabel;
          final index = navigationItems.lastIndexWhere(
            (element) => element.label == pageLabel,
          );
          final currentIndex = index == -1 ? 0 : index;
          final navigationBar = CommonNavigationBar(
            viewMode: viewMode,
            navigationItems: navigationItems,
            currentIndex: currentIndex,
          );
          final showHomeActionArea = !isAndroidTV &&
              isCompact &&
              const {
                PageLabel.dashboard,
                PageLabel.proxies,
              }.contains(pageLabel);
          final bottomNavigationBar = !isAndroidTV && isCompact
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (showHomeActionArea) const HomeActionArea(),
                    navigationBar,
                  ],
                )
              : null;
          final sideNavigationBar =
              isAndroidTV || !isCompact ? navigationBar : null;
          final showProfileSwitcher =
              !isAndroidTV && pageLabel == PageLabel.dashboard;
          return CommonScaffold(
            key: globalState.homeScaffoldKey,
            title: _navigationLabel(pageLabel, localizations),
            titleContent: showProfileSwitcher
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 4,
                    children: [
                      ProfileSwitcherButton(isMobile: isCompact),
                      const NotificationBell(),
                    ],
                  )
                : null,
            titleSpacing: showProfileSwitcher ? (isCompact ? 16 : 24) : null,
            actionsPadding: showProfileSwitcher && !isCompact
                ? const EdgeInsetsDirectional.only(end: 12)
                : null,
            appBarStateId: pageLabel,
            disableBackground: pageLabel == PageLabel.tools,
            sideNavigationBar: sideNavigationBar,
            body: child!,
            bottomNavigationBar: bottomNavigationBar,
            extendBody: showHomeActionArea,
            showAppBar: !isAndroidTV,
            enableAppBarScrolledUnderEffect: !isAndroidTV,
          );
        },
        child: const _HomePageView(),
      ),
    );
  }
}

class _HomePageView extends ConsumerStatefulWidget {
  const _HomePageView();

  @override
  ConsumerState createState() => _HomePageViewState();
}

class _HomePageViewState extends ConsumerState<_HomePageView>
    with SingleTickerProviderStateMixin {
  late final PageController _pageController;
  late final AnimationController _pageFade;
  late int _visiblePage;
  final _visitedTVPages = <PageLabel>{};

  @override
  void initState() {
    super.initState();
    _visiblePage = _pageIndex;
    _pageController = PageController(initialPage: _visiblePage);
    _pageFade = AnimationController(
      vsync: this,
      value: 1,
      animationBehavior: AnimationBehavior.preserve,
    );
    ref
      ..listenManual(currentPageLabelProvider, (prev, next) {
        if (prev != next) unawaited(_toPage(next));
      })
      ..listenManual(currentNavigationsStateProvider, (prev, next) {
        if (prev?.value.length != next.value.length) {
          unawaited(
              _toPage(ref.read(currentPageLabelProvider), animate: false));
        }
      })
      ..listenManual(
          appSettingProvider
              .select((value) => value.motionMode != AppMotionMode.reduced),
          (_, animate) {
        if (!animate && _pageFade.isAnimating) _finishTransitionAfterLayout();
      });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) && _pageFade.isAnimating) {
      _finishTransitionAfterLayout();
    }
  }

  void _finishTransitionAfterLayout() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_toPage(ref.read(currentPageLabelProvider), animate: false));
    });
  }

  int get _pageIndex {
    final navigationItems = ref.read(currentNavigationsStateProvider).value;
    final index = navigationItems.indexWhere(
      (item) => item.label == globalState.appState.pageLabel,
    );
    return index < 0 ? 0 : index;
  }

  Future<void> _toPage(PageLabel pageLabel, {bool animate = true}) async {
    if (!mounted ||
        !_pageController.hasClients ||
        (ref.read(isAndroidTVProvider).valueOrNull ?? false)) {
      return;
    }
    final navigationItems = ref.read(currentNavigationsStateProvider).value;
    if (navigationItems.isEmpty) {
      _pageFade.value = 1;
      return;
    }
    final index = navigationItems.indexWhere((item) => item.label == pageLabel);
    final target = index < 0 ? 0 : index;
    final motionEnabled = animate &&
        index >= 0 &&
        !MediaQuery.disableAnimationsOf(context) &&
        ref.read(appSettingProvider).motionMode != AppMotionMode.reduced;
    try {
      if (motionEnabled && target != _visiblePage && _pageFade.value > 0) {
        await _pageFade
            .animateTo(0,
                duration: const Duration(milliseconds: 90),
                curve: Curves.easeInCubic)
            .orCancel;
      }
      if (!mounted || !_pageController.hasClients) return;
      if (target != _visiblePage || !animate) {
        _pageController.jumpToPage(target);
        _visiblePage = target;
      }
      if (motionEnabled && _pageFade.value < 1) {
        await _pageFade
            .animateTo(1,
                duration: const Duration(milliseconds: 210),
                curve: Curves.easeOutCubic)
            .orCancel;
      } else {
        _pageFade.value = 1;
      }
    } on TickerCanceled {
      // A newer destination or an accessibility change took over the fade.
      return;
    }
    if (!mounted ||
        utils.getViewMode(MediaQuery.sizeOf(context).width) !=
            ViewMode.mobile) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      unawaited(
        system.isAndroidTV.then((isAndroidTV) {
          if (!isAndroidTV && mounted) {
            FocusManager.instance.primaryFocus?.unfocus();
          }
        }),
      );
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _pageFade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final navigationItems = ref.watch(currentNavigationsStateProvider).value;
    final currentLabel = ref.watch(currentPageLabelProvider);
    if (ref.watch(isAndroidTVProvider).valueOrNull ?? false) {
      if (navigationItems.isEmpty) return const SizedBox.shrink();
      final index =
          navigationItems.indexWhere((item) => item.label == currentLabel);
      final activeLabel = navigationItems[index < 0 ? 0 : index].label;
      _visitedTVPages.add(activeLabel);
      if (activeLabel != currentLabel) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || ref.read(currentPageLabelProvider) != currentLabel) {
            return;
          }
          ref.read(currentPageLabelProvider.notifier).value = activeLabel;
        });
      }
      return IndexedStack(
        index: index < 0 ? 0 : index,
        children: [
          for (final item in navigationItems)
            TVPageFocus(
              key: ValueKey(item.label),
              active: item.label == activeLabel,
              child: TickerMode(
                enabled: item.label == activeLabel,
                child: _visitedTVPages.contains(item.label)
                    ? item.view
                    : const SizedBox.shrink(),
              ),
            ),
        ],
      );
    }
    return FadeTransition(
      opacity: _pageFade,
      child: PageView.builder(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: navigationItems.length,
        itemBuilder: (_, index) {
          final navigationItem = navigationItems[index];
          final isActive = navigationItem.label == currentLabel;
          return ExcludeFocus(
            excluding: !isActive,
            child: IgnorePointer(
              ignoring: !isActive,
              child: KeepScope(
                keep: navigationItem.keep,
                key: Key(navigationItem.label.name),
                child:
                    TickerMode(enabled: isActive, child: navigationItem.view),
              ),
            ),
          );
        },
      ),
    );
  }
}

class CommonNavigationBar extends ConsumerWidget {
  final ViewMode viewMode;
  final List<NavigationItem> navigationItems;
  final int currentIndex;

  const CommonNavigationBar({
    super.key,
    required this.viewMode,
    required this.navigationItems,
    required this.currentIndex,
  });

  @override
  Widget build(BuildContext context, ref) {
    final localizations = AppLocalizations.of(context);
    if (ref.watch(isAndroidTVProvider).valueOrNull ?? false) {
      return TVNavigationDrawer(
        onSelected: (label) => globalState.appController.toPage(label),
        connection: const RailConnectionAction(
            railExpandProgress: 1, railLabelProgress: 1),
        navigationItems: navigationItems,
        currentIndex: currentIndex,
        labelBuilder: (label) => _navigationLabel(label, localizations),
      );
    }
    if (viewMode == ViewMode.mobile) {
      return NavigationBarTheme(
        data: _NavigationBarDefaultsM3(context),
        child: TooltipVisibility(
          visible: false,
          child: NavigationBar(
            destinations: [
              for (final (index, item) in navigationItems.indexed)
                Stack(
                  key: ObjectKey(item.label),
                  children: [
                    NavigationDestination(
                      icon: _AnimatedNavIcon(
                        key: ValueKey(item.label),
                        label: item.label,
                        fallbackIcon: item.icon,
                        selected: index == currentIndex,
                      ),
                      label: _navigationLabel(item.label, localizations),
                    ),
                    // NavigationDestination doesn't expose its InkResponse's
                    // cursor. Let taps and hover still reach the destination.
                    if (system.isDesktop)
                      const Positioned.fill(
                        child: MouseRegion(
                          cursor: SystemMouseCursors.click,
                          opaque: false,
                          hitTestBehavior: HitTestBehavior.translucent,
                        ),
                      ),
                  ],
                ),
            ],
            onDestinationSelected: (index) {
              globalState.appController.toPage(navigationItems[index].label);
            },
            selectedIndex: currentIndex,
          ),
        ),
      );
    }
    return _DesktopNavigationRail(
      viewMode: viewMode,
      destinations: navigationItems,
      selectedIndex: currentIndex,
      onDestinationSelected: (index) {
        globalState.appController.toPage(navigationItems[index].label);
      },
    );
  }
}

class _AnimatedNavIcon extends StatefulWidget {
  const _AnimatedNavIcon({
    super.key,
    required this.label,
    required this.fallbackIcon,
    required this.selected,
  });

  final PageLabel label;
  final Widget fallbackIcon;
  final bool selected;

  @override
  State<_AnimatedNavIcon> createState() => _AnimatedNavIconState();
}

class _AnimatedNavIconState extends State<_AnimatedNavIcon>
    with SingleTickerProviderStateMixin {
  static final _homeScale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(begin: 1.0, end: 1.16)
          .chain(CurveTween(curve: Curves.easeOutBack)),
      weight: 40,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 1.16, end: 1.0)
          .chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 60,
    ),
  ]);
  static final _compassAngle = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(begin: 0.0, end: -0.22)
          .chain(CurveTween(curve: Curves.easeInOutCubicEmphasized)),
      weight: 25,
    ),
    TweenSequenceItem(
      tween: Tween(begin: -0.22, end: 0.30)
          .chain(CurveTween(curve: Curves.easeInOutCubicEmphasized)),
      weight: 40,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 0.30, end: 0.0)
          .chain(CurveTween(curve: Curves.easeInOutCubicEmphasized)),
      weight: 35,
    ),
  ]);
  static final _fallbackScale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(begin: 1.0, end: 1.10)
          .chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 40,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 1.10, end: 1.0)
          .chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 60,
    ),
  ]);

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) _controller.stop();
  }

  @override
  void didUpdateWidget(covariant _AnimatedNavIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.selected || MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!oldWidget.selected) {
      _controller.duration = Duration(
          milliseconds: switch (widget.label) {
        PageLabel.dashboard => 320,
        PageLabel.proxies => 420,
        PageLabel.tools => 360,
        _ => 260,
      });
      unawaited(_controller.forward(from: 0));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.label;
    final (outlined, filled) = switch (label) {
      PageLabel.dashboard => (Icons.home_outlined, Icons.home_rounded),
      PageLabel.proxies => (Icons.explore_outlined, Icons.explore_rounded),
      PageLabel.tools => (Icons.settings_outlined, Icons.settings_rounded),
      _ => (null, null),
    };
    final color = IconTheme.of(context).color;
    final icon = widget.selected ? filled : outlined;
    final restingIcon = icon == null
        ? IconTheme.merge(
            data: IconThemeData(size: 24, color: color),
            child: widget.fallbackIcon,
          )
        : Icon(icon, size: 24, color: color);
    if (!widget.selected || MediaQuery.disableAnimationsOf(context)) {
      return restingIcon;
    }

    return AnimatedBuilder(
      animation: _controller,
      child: restingIcon,
      builder: (context, child) {
        if (!_controller.isAnimating) return child!;
        final progress = _controller.value;
        if (outlined == null) {
          return Transform.scale(
            scale: _fallbackScale.transform(progress),
            child: child,
          );
        }

        final fade = Interval(0, 150 / _controller.duration!.inMilliseconds)
            .transform(progress);
        final activeIcon = label == PageLabel.tools
            ? Transform.rotate(
                // Start offset so the gear lands in its unrotated position.
                angle: (Curves.easeOutBack.transform(progress) - 1) *
                    (math.pi / 3),
                child: child,
              )
            : child!;
        final transition = fade == 1
            ? activeIcon
            : Stack(
                alignment: Alignment.center,
                children: [
                  Opacity(
                    opacity: 1 - fade,
                    child: Icon(outlined, size: 24, color: color),
                  ),
                  Opacity(opacity: fade, child: activeIcon),
                ],
              );
        return switch (label) {
          PageLabel.dashboard => Transform.scale(
              scale: _homeScale.transform(progress),
              child: transition,
            ),
          PageLabel.proxies => Transform.rotate(
              angle: _compassAngle.transform(progress),
              child: transition,
            ),
          _ => transition,
        };
      },
    );
  }
}

const _desktopRailItemInset = 16.0;

class _DesktopNavigationRail extends StatefulWidget {
  const _DesktopNavigationRail({
    required this.viewMode,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final ViewMode viewMode;
  final List<NavigationItem> destinations;
  final int selectedIndex;
  final OnSelected onDestinationSelected;

  @override
  State<_DesktopNavigationRail> createState() => _DesktopNavigationRailState();
}

class _DesktopNavigationRailState extends State<_DesktopNavigationRail>
    with TickerProviderStateMixin {
  static const _collapsedWidth = 88.0;
  static const _extendedWidth = 216.0;
  static const _actionPadding =
      EdgeInsets.fromLTRB(_desktopRailItemInset, 8, _desktopRailItemInset, 16);
  static final _effectsSpring =
      SpringDescription.withDampingRatio(mass: 1, stiffness: 1600, ratio: 1);

  final _connectionKey = GlobalKey();
  late final AnimationController _width;
  late final AnimationController _labels;
  late final Listenable _expansion;
  bool? _extendedOverride;

  bool get _extended =>
      _extendedOverride ?? (widget.viewMode == ViewMode.desktop);

  @override
  void initState() {
    super.initState();
    final initial = _extended ? 1.0 : 0.0;
    _width = AnimationController.unbounded(vsync: this, value: initial);
    _labels = AnimationController.unbounded(vsync: this, value: initial);
    _expansion = Listenable.merge([_width, _labels]);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) _updateExpansion();
  }

  @override
  void didUpdateWidget(covariant _DesktopNavigationRail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.viewMode != oldWidget.viewMode) {
      _extendedOverride = null;
      _updateExpansion();
    }
  }

  void _updateExpansion() {
    final target = _extended ? 1.0 : 0.0;
    if (MediaQuery.disableAnimationsOf(context)) {
      _width.value = target;
      _labels.value = target;
      return;
    }
    unawaited(_width.animateWith(SpringSimulation(
        defaultSpatialSpring, _width.value, target, _width.velocity,
        snapToEnd: true)));
    unawaited(_labels.animateWith(SpringSimulation(
        _effectsSpring, _labels.value, target, 0,
        snapToEnd: true)));
  }

  @override
  void dispose() {
    _width.dispose();
    _labels.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final extended = _extended;
    // Beyond 130% the 116 dp label slot is tight. Grow it with the text
    // while keeping at least 300 dp available for the page.
    final textGrowth =
        math.max(0.0, MediaQuery.textScalerOf(context).scale(16) - 16 * 1.3);
    final extendedWidth = math.min(
      _extendedWidth + textGrowth * 7,
      math.min(340.0, MediaQuery.sizeOf(context).width - 300),
    );
    final colors = context.colorScheme;
    final localizations = AppLocalizations.of(context);

    return AnimatedBuilder(
      animation: _expansion,
      builder: (context, _) {
        final progress = _width.value.clamp(0.0, 1.0);
        final labelProgress = _labels.value.clamp(0.0, 1.0);
        final isRtl = Directionality.of(context) == TextDirection.rtl;
        final menu = Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 0, 0),
          child: Align(
            alignment: AlignmentDirectional.topStart,
            child: SizedBox.square(
              dimension: 48,
              child: IconButton(
                onPressed: () {
                  setState(() => _extendedOverride = !extended);
                  _updateExpansion();
                },
                tooltip: extended
                    ? localizations.collapseNavigationRail
                    : localizations.expandNavigationRail,
                style: IconButton.styleFrom(
                  enabledMouseCursor: SystemMouseCursors.click,
                ),
                icon: Icon(
                    extended ? Icons.menu_open_rounded : Icons.menu_rounded),
              ),
            ),
          ),
        );
        final destinations = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, item) in widget.destinations.indexed) ...[
              if (index > 0) const SizedBox(height: 8),
              _DesktopRailDestination(
                key: ObjectKey(item.label),
                label: _navigationLabel(item.label, localizations),
                icon: _AnimatedNavIcon(
                  key: ValueKey(item.label),
                  label: item.label,
                  fallbackIcon: item.icon,
                  selected: index == widget.selectedIndex,
                ),
                isSelected: index == widget.selectedIndex,
                progress: progress,
                labelProgress: labelProgress,
                onPressed: () => widget.onDestinationSelected(index),
              ),
            ],
          ],
        );
        return Material(
          color: colors.surfaceContainer,
          child: SafeArea(
            bottom: false,
            left: !isRtl,
            right: isRtl,
            child: SizedBox(
              width: _collapsedWidth +
                  (extendedWidth - _collapsedWidth) * progress,
              child: ValueListenableBuilder<AppUpdateState?>(
                valueListenable: globalState.isAppControllerReady
                    ? globalState.appController.appUpdateState
                    : const AlwaysStoppedAnimation<AppUpdateState?>(null),
                builder: (context, update, _) {
                  final connection = RailConnectionAction(
                    key: _connectionKey,
                    railExpandProgress: progress,
                    railLabelProgress: labelProgress,
                    timerBelow: update != null,
                  );
                  final leading = update == null
                      ? SizedBox(
                          height: RailConnectionAction.height +
                              _actionPadding.vertical,
                          child: Align(
                            alignment: AlignmentDirectional.topStart,
                            child: menu,
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            menu,
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                              child: connection,
                            ),
                          ],
                        );
                  final trailing = SafeArea(
                    top: false,
                    left: false,
                    right: false,
                    child: Padding(
                      padding: _actionPadding,
                      child: update == null
                          ? connection
                          : RailUpdateAction(
                              state: update,
                              expandProgress: progress,
                              labelProgress: labelProgress),
                    ),
                  );
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final canPinControls = constraints.maxHeight -
                              MediaQuery.paddingOf(context).bottom >=
                          (update == null ? 360 : 440);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (canPinControls) leading,
                          Expanded(
                            child: Center(
                              child: SingleChildScrollView(
                                primary: false,
                                child: canPinControls
                                    ? destinations
                                    : Column(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          leading,
                                          destinations,
                                          trailing,
                                        ],
                                      ),
                              ),
                            ),
                          ),
                          if (canPinControls) trailing,
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DesktopRailDestination extends StatelessWidget {
  const _DesktopRailDestination({
    super.key,
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.progress,
    required this.labelProgress,
    required this.onPressed,
  });

  final String label;
  final Widget icon;
  final bool isSelected;
  final double progress;
  final double labelProgress;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final textTheme = context.textTheme;
    final compactLabelStyle = textTheme.labelMedium!;
    final compactLabelHeight = math.max(
      20.0,
      MediaQuery.textScalerOf(context).scale(compactLabelStyle.fontSize!) *
          (compactLabelStyle.height ?? 1.4),
    );
    final indicatorProgress = const Interval(0.35, 1).transform(progress);
    final indicatorHeight = 32 + 24 * indicatorProgress;
    final itemHeight = 56 + (compactLabelHeight - 20) * (1 - indicatorProgress);
    final compactOpacity = 1 - const Interval(0, 0.35).transform(labelProgress);
    final foreground =
        isSelected ? colors.onSecondaryContainer : colors.onSurfaceVariant;
    return Semantics(
      label: label,
      button: true,
      selected: isSelected,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onPressed,
          mouseCursor: SystemMouseCursors.click,
          customBorder: _RailDestinationInkBorder(indicatorHeight),
          focusColor: foreground.withValues(alpha: 0.10),
          hoverColor: foreground.withValues(alpha: 0.08),
          highlightColor: Colors.transparent,
          splashColor: foreground.withValues(alpha: 0.10),
          child: ExcludeSemantics(
            child: SizedBox(
              height: itemHeight,
              child: Stack(
                children: [
                  PositionedDirectional(
                    start: _desktopRailItemInset,
                    end: _desktopRailItemInset,
                    top: 0,
                    height: indicatorHeight,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: isSelected ? 1.0 : 0.0),
                      duration:
                          isSelected && !MediaQuery.disableAnimationsOf(context)
                              ? const Duration(milliseconds: 180)
                              : Duration.zero,
                      curve: Curves.easeOutCubic,
                      builder: (context, selection, content) => Ink(
                        decoration: ShapeDecoration(
                          color: isSelected
                              ? colors.secondaryContainer
                              : Colors.transparent,
                          shape: _RailIndicatorShape(selection),
                        ),
                        child: content,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            IconTheme.merge(
                              data: IconThemeData(size: 24, color: foreground),
                              child: icon,
                            ),
                            if (progress > 0)
                              Expanded(
                                child: Opacity(
                                  opacity: const Interval(0.3, 0.85)
                                      .transform(labelProgress),
                                  child: Padding(
                                    padding: const EdgeInsetsDirectional.only(
                                        start: 12),
                                    child: Text(
                                      label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.labelLarge?.copyWith(
                                        color: isSelected
                                            ? foreground
                                            : colors.onSurface,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (compactOpacity > 0)
                    PositionedDirectional(
                      start: 4,
                      width: 80,
                      top: indicatorHeight + 4,
                      child: Opacity(
                        opacity: compactOpacity,
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: compactLabelStyle.copyWith(
                            color: isSelected
                                ? colors.onSurface
                                : colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RailIndicatorShape extends StadiumBorder {
  const _RailIndicatorShape(this.progress);

  final double progress;

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    const iconCenterInset = 28.0;
    final center = textDirection == TextDirection.rtl
        ? rect.right - iconCenterInset
        : rect.left + iconCenterInset;
    return super.getOuterPath(
      Rect.fromLTRB(
        center + (rect.left - center) * progress,
        rect.top,
        center + (rect.right - center) * progress,
        rect.bottom,
      ),
      textDirection: textDirection,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is _RailIndicatorShape && other.progress == progress;

  @override
  int get hashCode => Object.hash(runtimeType, progress);
}

/// Clips the ink effects to the indicator while the whole destination accepts input.
class _RailDestinationInkBorder extends StadiumBorder {
  const _RailDestinationInkBorder(this.indicatorHeight);

  final double indicatorHeight;

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      super.getOuterPath(
        Rect.fromLTRB(
          rect.left + _desktopRailItemInset,
          rect.top,
          rect.right - _desktopRailItemInset,
          rect.top + indicatorHeight,
        ),
        textDirection: textDirection,
      );

  @override
  bool operator ==(Object other) =>
      other is _RailDestinationInkBorder &&
      other.indicatorHeight == indicatorHeight;

  @override
  int get hashCode => Object.hash(runtimeType, indicatorHeight);
}

class _NavigationBarDefaultsM3 extends NavigationBarThemeData {
  _NavigationBarDefaultsM3(this.context)
      : super(
          height: 80.0,
          elevation: 3.0,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        );

  final BuildContext context;
  late final ColorScheme _colors = Theme.of(context).colorScheme;
  late final TextTheme _textTheme = Theme.of(context).textTheme;

  @override
  Color? get backgroundColor => _colors.surfaceContainer;

  @override
  Color? get shadowColor => Colors.transparent;

  @override
  Color? get surfaceTintColor => Colors.transparent;

  @override
  WidgetStateProperty<IconThemeData?>? get iconTheme =>
      WidgetStateProperty.resolveWith(
          (Set<WidgetState> states) => IconThemeData(
                size: 24.0,
                color: states.contains(WidgetState.disabled)
                    ? _colors.onSurfaceVariant.opacity38
                    : states.contains(WidgetState.selected)
                        ? _colors.onSecondaryContainer
                        : _colors.onSurfaceVariant,
              ));

  @override
  Color? get indicatorColor => _colors.secondaryContainer;

  @override
  ShapeBorder? get indicatorShape => const StadiumBorder();

  @override
  WidgetStateProperty<TextStyle?>? get labelTextStyle =>
      WidgetStateProperty.resolveWith((states) {
        final disabled = states.contains(WidgetState.disabled);
        final selected = states.contains(WidgetState.selected) && !disabled;
        return _textTheme.labelMedium?.copyWith(
          overflow: TextOverflow.ellipsis,
          color: disabled
              ? _colors.onSurfaceVariant.opacity38
              : selected
                  ? _colors.secondary
                  : _colors.onSurfaceVariant,
        );
      });
}

class HomeBackScope extends ConsumerWidget {
  const HomeBackScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (defaultTargetPlatform == TargetPlatform.android) {
      final tv = ref.watch(isAndroidTVProvider).valueOrNull;
      final isAndroidTV = tv ?? false;
      // Allow Android's back-to-home preview when Back should just background
      // the activity. TV, local actions and an explicit exit still need Flutter.
      final systemBack = tv == false &&
          ref.watch(versionProvider) >= 33 &&
          !ref.watch(backBlockProvider) &&
          (ref.watch(runTimeProvider.select((time) => time != null)) ||
              ref.watch(
                  effectiveAppSettingProvider.select((s) => s.minimizeOnExit)));
      return CommonPopScope(
        canPop: systemBack,
        onPop: () async {
          if (isAndroidTV && focusTVNavigationDrawer()) {
            return false;
          }
          if (isAndroidTV &&
              globalState.appState.pageLabel != PageLabel.dashboard) {
            globalState.appController.toPage(PageLabel.dashboard);
            return false;
          }
          if (isAndroidTV) {
            await system.back();
            return false;
          }
          await globalState.appController.handleBackOrExit();
          return false;
        },
        child: child,
      );
    }
    return child;
  }
}
