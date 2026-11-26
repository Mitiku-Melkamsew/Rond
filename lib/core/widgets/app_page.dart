import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// Standard screen: app bar, safe area, centered max width, consistent padding and spacing.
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
  final String?
  heading; // large title inside the page (used on tab screens instead of an app bar)
  final List<Widget>? actions;
  final List<Widget> children;
  final Widget? bottom; // pinned below the list (primary action)
  final Widget? floatingActionButton;
  final Future<void> Function()? onRefresh;
  final Widget? headingTrailing; // e.g. the sync chip next to the heading

  @override
  Widget build(BuildContext context) {
    final list = ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSizes.pagePadding),
      itemCount: children.length + (heading != null ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, i) {
        if (heading != null) {
          if (i == 0) {
            return Row(
              children: [
                Expanded(
                  child: Text(
                    heading!,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ),
                ?headingTrailing,
              ],
            );
          }
          return children[i - 1];
        }
        return children[i];
      },
    );
    return Scaffold(
      appBar: title == null && actions == null
          ? null
          : AppBar(title: Text(title ?? ''), actions: actions),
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
                    padding: const EdgeInsets.all(AppSizes.pagePadding),
                    child: bottom,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
