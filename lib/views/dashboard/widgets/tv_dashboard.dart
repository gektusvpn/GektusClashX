import 'package:flutter/material.dart';

/// TV arranges the shared expressive dashboard cards for a landscape display.
class TVDashboard extends StatelessWidget {
  const TVDashboard({
    super.key,
    required this.identity,
    this.subscription,
    this.newsBuilder,
    this.announcement,
    this.update,
    this.links,
  });

  final Widget identity;
  final Widget? links;
  final Widget? subscription;
  final Widget Function({required bool drawerAtLeft})? newsBuilder;
  final Widget? announcement;
  final Widget? update;

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, constraints) {
        final twoColumns = newsBuilder != null &&
            (subscription != null || links != null) &&
            constraints.maxWidth - 44 >=
                72 + 34 * MediaQuery.textScalerOf(context).scale(16);
        final news = newsBuilder?.call(drawerAtLeft: !twoColumns);
        final primary = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (subscription != null) subscription!,
            if (links != null && subscription != null)
              const SizedBox(height: 14),
            if (links != null) links!,
          ],
        );

        return SingleChildScrollView(
          key: const PageStorageKey('tv-dashboard-scroll'),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 34),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              identity,
              if (update != null) update!,
              if (announcement != null)
                Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: announcement),
              const SizedBox(height: 18),
              if (twoColumns)
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(flex: 11, child: primary),
                  const SizedBox(width: 16),
                  Expanded(flex: 10, child: news!),
                ])
              else ...[
                primary,
                if (news != null)
                  Padding(padding: const EdgeInsets.only(top: 14), child: news),
              ],
            ],
          ),
        );
      });
}
