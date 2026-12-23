import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gektusclashx/common/common.dart';
import 'package:gektusclashx/enum/enum.dart';
import 'package:gektusclashx/models/models.dart';
import 'package:gektusclashx/providers/providers.dart';
import 'package:gektusclashx/state.dart';
import 'package:gektusclashx/widgets/expressive_loading_indicator.dart';
import 'package:gektusclashx/widgets/fade_box.dart';
import 'package:gektusclashx/widgets/pop_scope.dart';

import 'chip.dart';

class CommonScaffold extends ConsumerStatefulWidget {
  const CommonScaffold({
    super.key,
    this.appBar,
    required this.body,
    this.sideNavigationBar,
    this.backgroundColor,
    this.bottomNavigationBar,
    this.leading,
    this.title,
    this.titleContent,
    this.titleSpacing,
    this.actionsPadding,
    this.actions,
    this.automaticallyImplyLeading = true,
    this.centerTitle,
    this.appBarEditState,
    this.floatingActionButton,
    this.disableBackground = false,
    this.extendBody = false,
    this.showAppBar = true,
    this.appBarStateId,
    this.enableAppBarScrolledUnderEffect = false,
  });

  CommonScaffold.open({
    Key? key,
    required Widget body,
    required String title,
    required Function onBack,
    required List<Widget> actions,
    bool disableBackground = false,
  }) : this(
          key: key,
          body: body,
          title: title,
          automaticallyImplyLeading: false,
          actions: actions,
          disableBackground: disableBackground,
          leading: BackButton(
            onPressed: () {
              onBack();
            },
          ),
        );
  final AppBar? appBar;
  final Widget body;
  final Widget? bottomNavigationBar;
  final Widget? sideNavigationBar;
  final Color? backgroundColor;
  final String? title;
  final Widget? titleContent;
  final double? titleSpacing;
  final EdgeInsetsGeometry? actionsPadding;
  final Widget? leading;
  final List<Widget>? actions;
  final bool automaticallyImplyLeading;
  final bool? centerTitle;
  final AppBarEditState? appBarEditState;
  final FloatingActionButton? floatingActionButton;
  final bool disableBackground;
  final bool extendBody;
  final bool showAppBar;
  final Object? appBarStateId;
  final bool enableAppBarScrolledUnderEffect;

  @override
  ConsumerState<CommonScaffold> createState() => CommonScaffoldState();
}

class CommonScaffoldState extends ConsumerState<CommonScaffold> {
  late final ValueNotifier<AppBarState> _appBarState;
  final ValueNotifier<Widget?> _floatingActionButton = ValueNotifier(null);
  final ValueNotifier<List<String>> _keywordsNotifier = ValueNotifier([]);
  final ValueNotifier<bool> _loading = ValueNotifier(false);
  final _pageLoads = <Object, String>{};
  final ValueNotifier<bool> _appBarScrolledUnder = ValueNotifier(false);
  final Map<Object?, bool> _appBarScrolledUnderByPage = {};

  final _textController = TextEditingController();

  Function(List<String>)? _onKeywordsUpdate;

  Widget? get _sideNavigationBar => widget.sideNavigationBar;

  set actions(List<Widget> actions) {
    _appBarState.value = _appBarState.value.copyWith(actions: actions);
  }

  bool get _isSearch => _appBarState.value.searchState?.isSearch == true;

  bool get _isEdit => _appBarState.value.editState?.isEdit == true;

  set onKeywordsUpdate(Function(List<String>)? onKeywordsUpdate) {
    _onKeywordsUpdate = onKeywordsUpdate;
  }

  @override
  void initState() {
    super.initState();
    _appBarState = ValueNotifier(
      AppBarState(
        editState: widget.appBarEditState,
      ),
    );
  }

  void updateSearchState(
    AppBarSearchState? Function(AppBarSearchState? state) builder,
  ) {
    _appBarState.value = _appBarState.value.copyWith(
      searchState: builder(
        _appBarState.value.searchState,
      ),
    );
  }

  void updateEditState(
    AppBarEditState? Function(AppBarEditState? state) builder,
  ) {
    _appBarState.value = _appBarState.value.copyWith(
      editState: builder(
        _appBarState.value.editState,
      ),
    );
  }

  set floatingActionButton(Widget? floatingActionButton) {
    if (_floatingActionButton.value != floatingActionButton) {
      _floatingActionButton.value = floatingActionButton;
    }
  }

  Widget _buildSearchingAppBarTheme(Widget child) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Theme(
      data: theme.copyWith(
        appBarTheme: theme.appBarTheme.copyWith(
          backgroundColor: colorScheme.brightness == Brightness.dark
              ? Colors.grey[900]
              : Colors.white,
          iconTheme: theme.primaryIconTheme.copyWith(color: Colors.grey),
          titleTextStyle: theme.textTheme.titleLarge,
          toolbarTextStyle: theme.textTheme.bodyMedium,
        ),
        inputDecorationTheme: InputDecorationTheme(
          hintStyle: theme.inputDecorationTheme.hintStyle,
          border: InputBorder.none,
        ),
      ),
      child: child,
    );
  }

  Future<T?> loadingRun<T>(
    Future<T> Function() futureFunction, {
    String? title,
    String? pageLoadingLabel,
    bool rethrowError = false,
  }) async {
    final operation = Object();
    if (pageLoadingLabel != null) {
      setState(() => _pageLoads[operation] = pageLoadingLabel);
    } else {
      _loading.value = true;
    }
    try {
      return await futureFunction();
    } catch (e) {
      if (rethrowError) {
        rethrow;
      }
      globalState.showMessage(
        title: title ?? appLocalizations.tip,
        message: TextSpan(
          text: e.toString(),
        ),
      );
      return null;
    } finally {
      if (mounted) {
        if (pageLoadingLabel != null) {
          setState(() => _pageLoads.remove(operation));
        } else {
          _loading.value = false;
        }
      }
    }
  }

  void _handleClearInput() {
    _textController.text = "";

    if (_appBarState.value.searchState != null) {
      _appBarState.value.searchState!.onSearch("");
    }
  }

  void _handleClear() {
    if (_textController.text.isNotEmpty) {
      _handleClearInput();
      return;
    }
    updateSearchState(
      (state) => state?.copyWith(
        isSearch: false,
      ),
    );
  }

  void _handleExitSearching() {
    _handleClearInput();
    updateSearchState(
      (state) => state?.copyWith(
        isSearch: false,
      ),
    );
  }

  @override
  void dispose() {
    _appBarState.dispose();
    _textController.dispose();
    _floatingActionButton.dispose();
    _keywordsNotifier.dispose();
    _loading.dispose();
    _appBarScrolledUnder.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(CommonScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    final hasAppBarStateId =
        oldWidget.appBarStateId != null || widget.appBarStateId != null;
    final didChangePage = hasAppBarStateId
        ? oldWidget.appBarStateId != widget.appBarStateId
        : oldWidget.title != widget.title;
    if (didChangePage) {
      _appBarState.value = const AppBarState();
      _floatingActionButton.value = null;
      _textController.text = "";
      _keywordsNotifier.value = [];
      _onKeywordsUpdate = null;
      _appBarScrolledUnder.value = widget.enableAppBarScrolledUnderEffect
          ? _appBarScrolledUnderByPage[widget.appBarStateId] ?? false
          : false;
    } else if (oldWidget.appBarEditState != widget.appBarEditState) {
      _appBarState.value = _appBarState.value.copyWith(
        editState: widget.appBarEditState,
      );
    }
    if (!widget.enableAppBarScrolledUnderEffect && _appBarScrolledUnder.value) {
      _appBarScrolledUnder.value = false;
    }
  }

  bool _updateAppBarScrolledUnder(ScrollMetrics metrics) {
    if (!widget.enableAppBarScrolledUnderEffect ||
        metrics.axis != Axis.vertical) {
      return false;
    }

    final isScrollable = metrics.maxScrollExtent > metrics.minScrollExtent;
    final isScrolledUnder = isScrollable &&
        switch (metrics.axisDirection) {
          AxisDirection.up => metrics.extentAfter > 0,
          AxisDirection.down => metrics.extentBefore > 0,
          AxisDirection.left || AxisDirection.right => false,
        };
    final page = widget.appBarStateId;
    _appBarScrolledUnderByPage[page] = isScrolledUnder;
    if (_appBarScrolledUnder.value != isScrolledUnder) {
      if (SchedulerBinding.instance.schedulerPhase ==
          SchedulerPhase.persistentCallbacks) {
        // Restoring a scroll offset during layout can dispatch a notification.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted &&
              widget.enableAppBarScrolledUnderEffect &&
              widget.appBarStateId == page) {
            _appBarScrolledUnder.value =
                _appBarScrolledUnderByPage[page] ?? false;
          }
        });
      } else {
        _appBarScrolledUnder.value = isScrolledUnder;
      }
    }
    return false;
  }

  bool _handleBodyScrollNotification(ScrollNotification notification) {
    return _updateAppBarScrolledUnder(notification.metrics);
  }

  bool _handleBodyScrollMetricsNotification(
    ScrollMetricsNotification notification,
  ) {
    return _updateAppBarScrolledUnder(notification.metrics);
  }

  void addKeyword(String keyword) {
    final isContains = _keywordsNotifier.value.contains(keyword);
    if (isContains) return;
    final keywords = List<String>.from(_keywordsNotifier.value)..add(keyword);
    _keywordsNotifier.value = keywords;
  }

  void _deleteKeyword(String keyword) {
    final isContains = _keywordsNotifier.value.contains(keyword);
    if (!isContains) return;
    final keywords = List<String>.from(_keywordsNotifier.value)
      ..remove(keyword);
    _keywordsNotifier.value = keywords;
  }

  Widget? _buildLeading() {
    if (_isEdit) {
      return IconButton(
        onPressed: _appBarState.value.editState?.onExit,
        icon: const Icon(Icons.close),
      );
    }
    return _isSearch
        ? IconButton(
            onPressed: _handleExitSearching,
            icon: const Icon(Icons.arrow_back),
          )
        : widget.leading;
  }

  Widget _buildTitle(AppBarSearchState? startState) => _isSearch
      ? TextField(
          autofocus: true,
          controller: _textController,
          style: context.textTheme.titleLarge,
          onChanged: (value) {
            if (startState != null) {
              startState.onSearch(value);
            }
          },
          decoration: InputDecoration(
            hintText: appLocalizations.search,
          ),
        )
      : (!_isEdit ? widget.titleContent : null) ??
          Text(
            !_isEdit
                ? widget.title!
                : appLocalizations.selectedCountTitle(
                    "${_appBarState.value.editState?.editCount ?? 0}",
                  ),
            style: context.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          );

  List<Widget> _buildActions(
    AppBarSearchState? searchState,
    List<Widget> actions,
  ) {
    if (_isSearch) {
      return genActions([
        IconButton(
          onPressed: _handleClear,
          icon: const Icon(Icons.close),
        ),
      ]);
    }

    final hasSearch = searchState != null;
    final searchButton = IconButton(
      onPressed: () {
        updateSearchState(
          (state) => state?.copyWith(
            isSearch: true,
          ),
        );
      },
      icon: const Icon(Icons.search),
    );

    if (!hasSearch) {
      return genActions([
        ...actions,
      ]);
    }

    return genActions([
      searchButton,
      ...actions,
    ]);
  }

  Widget _buildAppBarWrap(Widget child) {
    final appBar = _isSearch ? _buildSearchingAppBarTheme(child) : child;
    if (_isEdit || _isSearch) {
      return SystemBackBlock(
        child: CommonPopScope(
          onPop: () {
            if (_isEdit || _isSearch) {
              _handleExitSearching();
              _appBarState.value.editState?.onExit();
              return false;
            }
            return true;
          },
          child: appBar,
        ),
      );
    }
    return appBar;
  }

  PreferredSizeWidget _buildAppBar({required bool isTransparent}) {
    final isAndroidTV = ref.watch(isAndroidTVProvider).valueOrNull ?? false;

    return PreferredSize(
      preferredSize: const Size.fromHeight(kToolbarHeight),
      child: Theme(
        data: Theme.of(context).copyWith(
          appBarTheme: AppBarTheme(
            systemOverlayStyle: SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness:
                  Theme.of(context).brightness == Brightness.dark
                      ? Brightness.light
                      : Brightness.dark,
              systemNavigationBarIconBrightness:
                  Theme.of(context).brightness == Brightness.dark
                      ? Brightness.light
                      : Brightness.dark,
              systemNavigationBarColor: widget.bottomNavigationBar != null
                  ? context.colorScheme.surfaceContainer
                  : context.colorScheme.surface,
              systemNavigationBarDividerColor: Colors.transparent,
            ),
          ),
        ),
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            widget.appBar ??
                ValueListenableBuilder<bool>(
                  valueListenable: _appBarScrolledUnder,
                  builder: (_, isScrolledUnder, __) =>
                      ValueListenableBuilder<AppBarState>(
                    valueListenable: _appBarState,
                    builder: (_, state, __) => _buildAppBarWrap(
                      AppBar(
                        // Don't interpolate the old solid bar over a new wallpaper.
                        key: ValueKey(isTransparent),
                        toolbarHeight: isAndroidTV ? 72 : null,
                        actionsPadding: isAndroidTV
                            ? const EdgeInsetsDirectional.only(end: 32)
                            : widget.actionsPadding,
                        backgroundColor: widget.enableAppBarScrolledUnderEffect
                            ? isScrolledUnder
                                ? context.colorScheme.surfaceContainer
                                    .withValues(alpha: 0.96)
                                : isTransparent
                                    ? Colors.transparent
                                    : context.colorScheme.surface
                            : isTransparent
                                ? Colors.transparent
                                : null,
                        elevation: widget.enableAppBarScrolledUnderEffect ||
                                isTransparent
                            ? 0
                            : null,
                        scrolledUnderElevation:
                            widget.enableAppBarScrolledUnderEffect ? 0 : null,
                        surfaceTintColor: widget.enableAppBarScrolledUnderEffect
                            ? Colors.transparent
                            : null,
                        animateColor: !MediaQuery.disableAnimationsOf(context),
                        centerTitle: widget.centerTitle ?? false,
                        titleSpacing: widget.titleSpacing,
                        automaticallyImplyLeading: isAndroidTV
                            ? false
                            : widget.automaticallyImplyLeading,
                        leading: isAndroidTV ? null : _buildLeading(),
                        title: _buildTitle(state.searchState),
                        actions: _buildActions(
                          state.searchState,
                          state.actions.isNotEmpty
                              ? state.actions
                              : widget.actions ?? [],
                        ),
                      ),
                    ),
                  ),
                ),
            ValueListenableBuilder(
              valueListenable: _loading,
              builder: (_, value, __) =>
                  value == true ? const LinearProgressIndicator() : Container(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBackground(String? backgroundUrl) {
    if (backgroundUrl == null || backgroundUrl.isEmpty) {
      return const SizedBox.shrink();
    }

    final fade = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 300);
    return Positioned.fill(
      child: Offstage(
          offstage: widget.disableBackground,
          child: CachedNetworkImage(
            imageUrl: backgroundUrl,
            fit: BoxFit.cover,
            placeholder: (context, url) => const SizedBox.shrink(),
            errorWidget: (context, url, error) => const SizedBox.shrink(),
            fadeInDuration: fade,
            fadeOutDuration: fade,
          )),
    );
  }

  Widget _buildOverlay(BuildContext context, int? opacity) {
    // Dimming overlay over the background image. `opacity` (1-100, from the optional
    // `,<opacity>` suffix of gektusclashx-background) = how visible the image should be:
    // higher opacity → lower overlay alpha → more visible image. Unset → keep the
    // original hardcoded look (image ~10% visible).
    final double topAlpha;
    final double bottomAlpha;
    if (opacity == null) {
      topAlpha = 0.92;
      bottomAlpha = 0.88;
    } else {
      final base = (1 - opacity / 100).clamp(0.0, 1.0);
      topAlpha = base;
      bottomAlpha = (base - 0.04).clamp(0.0, 1.0);
    }
    return Positioned.fill(
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              context.colorScheme.surface.withValues(alpha: topAlpha),
              context.colorScheme.surface.withValues(alpha: bottomAlpha),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_pageLoads.isNotEmpty) {
      return Scaffold(
        backgroundColor: context.colorScheme.surface,
        body: Center(
          child: ExpressiveLoadingIndicator.page(context,
              semanticsLabel: _pageLoads.values.last),
        ),
      );
    }
    assert(
      !widget.showAppBar ||
          widget.appBar != null ||
          widget.title != null ||
          widget.titleContent != null,
    );
    // Keep the home wallpaper decoded behind the opaque settings destination.
    // Standalone sheets and settings routes never request a provider image.
    final backgroundUrl =
        widget.disableBackground && widget.appBarStateId == null
            ? null
            : ref.watch(backgroundUrlProvider);
    final showWallpaper = !widget.disableBackground &&
        backgroundUrl != null &&
        backgroundUrl.isNotEmpty;
    final isAndroidTV = ref.watch(isAndroidTVProvider).valueOrNull ?? false;
    final tvContentPadding = isAndroidTV
        ? EdgeInsets.only(
            left: _sideNavigationBar == null ? 32 : 0,
            right: 32,
          )
        : EdgeInsets.zero;
    final content = Padding(
      padding: tvContentPadding,
      child: widget.body,
    );

    final body = SafeArea(
      bottom: !widget.extendBody,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ValueListenableBuilder(
            valueListenable: _keywordsNotifier,
            builder: (_, keywords, __) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (_onKeywordsUpdate != null) {
                  _onKeywordsUpdate!(keywords);
                }
              });
              if (keywords.isEmpty) {
                return const SizedBox();
              }
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                child: Wrap(
                  runSpacing: 8,
                  spacing: 8,
                  children: [
                    for (final keyword in keywords)
                      CommonChip(
                        label: keyword,
                        type: ChipType.delete,
                        onPressed: () {
                          _deleteKeyword(keyword);
                        },
                      ),
                  ],
                ),
              );
            },
          ),
          Expanded(
            child: NotificationListener<ScrollMetricsNotification>(
              onNotification: _handleBodyScrollMetricsNotification,
              child: NotificationListener<ScrollNotification>(
                onNotification: _handleBodyScrollNotification,
                child: content,
              ),
            ),
          ),
        ],
      ),
    );

    final scaffoldBody = widget.showAppBar
        ? body
        : Stack(
            children: [
              body,
              ValueListenableBuilder(
                valueListenable: _loading,
                builder: (_, value, __) => value == true
                    ? const Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: LinearProgressIndicator(),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          );

    final scaffold = Scaffold(
      appBar:
          widget.showAppBar ? _buildAppBar(isTransparent: showWallpaper) : null,
      body: scaffoldBody,
      extendBody: widget.extendBody,
      resizeToAvoidBottomInset: true,
      backgroundColor:
          showWallpaper ? Colors.transparent : widget.backgroundColor,
      floatingActionButton: Padding(
        padding: isAndroidTV
            ? const EdgeInsets.only(right: 32, bottom: 8)
            : EdgeInsets.zero,
        child: widget.floatingActionButton ??
            ValueListenableBuilder<Widget?>(
              valueListenable: _floatingActionButton,
              builder: (_, value, __) => IntrinsicWidth(
                child: IntrinsicHeight(
                  child: FadeScaleBox(
                    child: value ?? const SizedBox(),
                  ),
                ),
              ),
            ),
      ),
      bottomNavigationBar: widget.bottomNavigationBar,
    );

    // Keep the page subtree mounted when a destination hides the wallpaper.
    final scaffoldWithBackground = Stack(
      fit: StackFit.passthrough,
      children: [
        if (backgroundUrl != null) ...[
          _buildBackground(backgroundUrl),
          if (showWallpaper)
            _buildOverlay(context, ref.watch(backgroundOpacityProvider)),
        ],
        scaffold,
      ],
    );

    if (_sideNavigationBar == null) return scaffoldWithBackground;

    // A TV drawer expands over the page. Keeping the page viewport fixed avoids
    // resizing the PageView (and briefly revealing an adjacent destination)
    // while the drawer animates between its rail and expanded states.
    if (isAndroidTV) {
      return Stack(
        children: [
          PositionedDirectional(
            top: 0,
            bottom: 0,
            start: 80,
            end: 0,
            child: scaffoldWithBackground,
          ),
          PositionedDirectional(
            top: 0,
            bottom: 0,
            start: 0,
            child: _sideNavigationBar!,
          ),
        ],
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _sideNavigationBar!,
        Expanded(
          flex: 1,
          child: scaffoldWithBackground,
        ),
      ],
    );
  }
}

List<Widget> genActions(List<Widget> actions, {double? space}) => <Widget>[
      ...actions.separated(
        SizedBox(
          width: space ?? 4,
        ),
      ),
      const SizedBox(
        width: 8,
      )
    ];
