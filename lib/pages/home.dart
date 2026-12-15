import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/l10n/l10n.dart';
import 'package:gektusclashx/models/models.dart';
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
                ? ProfileSwitcherButton(isMobile: isCompact)
                : null,
            titleSpacing: showProfileSwitcher ? (isCompact ? 16 : 24) : null,
            actionsPadding: showProfileSwitcher && !isCompact
                ? const EdgeInsetsDirectional.only(end: 12)
                : null,
            appBarStateId: pageLabel,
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

class _HomePageViewState extends ConsumerState<_HomePageView> {
  late PageController _pageController;
  final _visitedTVPages = <PageLabel>{};

  @override
  void initState() {
    super.initState();
    _pageController = PageController(
      initialPage: _pageIndex,
      keepPage: true,
    );
    ref.listenManual(currentPageLabelProvider, (prev, next) {
      if (prev != next) {
        _toPage(next);
      }
    });
    ref.listenManual(currentNavigationsStateProvider, (prev, next) {
      if (prev?.value.length != next.value.length) {
        _updatePageController();
      }
    });
  }

  int get _pageIndex {
    final navigationItems = ref.read(currentNavigationsStateProvider).value;
    final index = navigationItems.indexWhere(
      (item) => item.label == globalState.appState.pageLabel,
    );
    return index < 0 ? 0 : index;
  }

  _toPage(PageLabel pageLabel, [bool ignoreAnimateTo = false]) async {
    if (!mounted || (ref.read(isAndroidTVProvider).valueOrNull ?? false)) {
      return;
    }
    final navigationItems = ref.read(currentNavigationsStateProvider).value;
    final index = navigationItems.indexWhere((item) => item.label == pageLabel);
    if (index == -1) {
      return;
    }
    final isAnimateToPage = ref.read(appSettingProvider).isAnimateToPage;
    final isMobile = ref.read(isMobileViewProvider);
    if (isAnimateToPage && isMobile && !ignoreAnimateTo) {
      await _pageController.animateToPage(
        index,
        duration: kTabScrollDuration,
        curve: Curves.easeOut,
      );
    } else {
      _pageController.jumpToPage(index);
    }
    if (!mounted) {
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

  _updatePageController() {
    final pageLabel = globalState.appState.pageLabel;
    _toPage(pageLabel, true);
  }

  @override
  void dispose() {
    _pageController.dispose();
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
    return PageView.builder(
      controller: _pageController,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: navigationItems.length,
      itemBuilder: (_, index) {
        final navigationItem = navigationItems[index];
        final isActive = navigationItem.label == currentLabel;
        return ExcludeFocus(
          excluding: !isActive,
          child: KeepScope(
            keep: navigationItem.keep,
            key: Key(navigationItem.label.name),
            child: navigationItem.view,
          ),
        );
      },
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
                NavigationDestination(
                  key: ObjectKey(item.label),
                  icon: _AnimatedNavIcon(
                    key: ValueKey(item.label),
                    label: item.label,
                    fallbackIcon: item.icon,
                    selected: index == currentIndex,
                  ),
                  label: _navigationLabel(item.label, localizations),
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
    final showLabel = ref.watch(appSettingProvider).showLabel;
    return Material(
      color: context.colorScheme.surfaceContainer,
      // SafeArea: the app draws edge-to-edge, so on tablets/foldables (which
      // also get the desktop-style side rail) the status bar overlapped the
      // logo. Shifts the whole logo+rail block below the system inset; no-op
      // on desktop OSes.
      child: SafeArea(
        bottom: false,
        right: false,
        child: Column(
          children: [
            // App logo at the top of sidebar
            if (!Platform.isMacOS) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  children: [
                    const SizedBox(
                      width: 36,
                      height: 36,
                      child: CircleAvatar(
                        foregroundImage: AssetImage("assets/images/icon.png"),
                        backgroundColor: Colors.transparent,
                      ),
                    ),
                    if (showLabel) ...[
                      const SizedBox(height: 4),
                      Text(
                        appName,
                        style: context.textTheme.labelSmall?.copyWith(
                          color: context.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Divider(
                height: 1,
                indent: 12,
                endIndent: 12,
                color:
                    context.colorScheme.outlineVariant.withValues(alpha: 0.5),
              ),
            ],
            Expanded(
              child: ScrollConfiguration(
                behavior: HiddenBarScrollBehavior(),
                child: SingleChildScrollView(
                  child: IntrinsicHeight(
                    child: TooltipVisibility(
                      visible: false,
                      child: NavigationRail(
                        backgroundColor: context.colorScheme.surfaceContainer,
                        selectedIconTheme: IconThemeData(
                          color: context.colorScheme.onSurfaceVariant,
                        ),
                        unselectedIconTheme: IconThemeData(
                          color: context.colorScheme.onSurfaceVariant,
                        ),
                        selectedLabelTextStyle:
                            context.textTheme.labelLarge!.copyWith(
                          color: context.colorScheme.onSurface,
                        ),
                        unselectedLabelTextStyle:
                            context.textTheme.labelLarge!.copyWith(
                          color: context.colorScheme.onSurface,
                        ),
                        destinations: navigationItems
                            .map(
                              (e) => NavigationRailDestination(
                                icon: e.icon,
                                label: Text(
                                  _navigationLabel(e.label, localizations),
                                ),
                              ),
                            )
                            .toList(),
                        onDestinationSelected: (index) {
                          globalState.appController
                              .toPage(navigationItems[index].label);
                        },
                        extended: false,
                        selectedIndex: currentIndex,
                        labelType: showLabel
                            ? NavigationRailLabelType.all
                            : NavigationRailLabelType.none,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(
              height: 16,
            ),
            IconButton(
              onPressed: () {
                ref.read(appSettingProvider.notifier).updateState(
                      (state) => state.copyWith(
                        showLabel: !state.showLabel,
                      ),
                    );
              },
              icon: const Icon(Icons.menu),
            ),
            const SizedBox(
              height: 16,
            ),
          ],
        ),
      ),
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
    if (Platform.isAndroid) {
      final isAndroidTV = ref.watch(isAndroidTVProvider).valueOrNull ?? false;
      return CommonPopScope(
        onPop: () async {
          final canPop = Navigator.canPop(context);
          if (canPop) {
            Navigator.pop(context);
            return false;
          }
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
