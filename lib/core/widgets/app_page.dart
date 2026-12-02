import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../time/time_formatter.dart';

/// Standard screen: clean minimal header bar, large bold page heading,
/// centered max width, consistent padding, and optional pinned bottom CTA.
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    this.title,
    this.actions,
    required this.children,
    this.bottom,
    this.floatingActionButton,
    this.onRefresh,
    this.heading,
    this.headingTrailing,
  });

  final String? title;
  final String? heading;
  final List<Widget>? actions;
  final List<Widget> children;
  final Widget? bottom;
  final Widget? floatingActionButton;
  final Future<void> Function()? onRefresh;
  final Widget? headingTrailing;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: TimeFormatter.version,
    builder: (context, _, _) {
      final topHeading =
          heading ?? ((title != null && title!.isNotEmpty) ? title : null);
      final trailing = headingTrailing;
      final showTopBar =
          title != null || (actions != null && actions!.isNotEmpty);

      final list = ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          AppSizes.pagePadding,
          showTopBar ? AppSpacing.xs : AppSizes.pagePadding,
          AppSizes.pagePadding,
          AppSizes.pagePadding,
        ),
        itemCount: children.length + (topHeading != null ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
        itemBuilder: (context, i) {
          if (topHeading != null) {
            if (i == 0) {
              return Row(
                children: [
                  Expanded(
                    child: Text(
                      topHeading,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                  ?trailing,
                ],
              );
            }
            return children[i - 1];
          }
          return children[i];
        },
      );

      return Scaffold(
        appBar: showTopBar
            ? AppBar(
                titleSpacing: 0,
                actions: actions,
                backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              )
            : null,
        floatingActionButton: floatingActionButton,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSizes.maxContentWidth,
              ),
              child: Column(
                children: [
                  Expanded(
                    child: onRefresh == null
                        ? list
                        : RefreshIndicator(onRefresh: onRefresh!, child: list),
                  ),
                  if (bottom != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSizes.pagePadding,
                        AppSpacing.sm,
                        AppSizes.pagePadding,
                        AppSizes.pagePadding,
                      ),
                      child: bottom,
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
