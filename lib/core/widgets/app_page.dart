import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import '../time/time_formatter.dart';
import 'app_back_button.dart';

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
    this.headingSubtitle,
    this.headingMiddle,
    this.headingTrailing,
  });

  final String? title;
  final String? heading;
  final String? headingSubtitle;
  final Widget? headingMiddle;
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
      final canPop = Navigator.of(context).canPop();
      final hasActions = actions != null && actions!.isNotEmpty;
      final isTabScreen = heading != null;
      final inlineSubPageHeader = !isTabScreen && canPop && !hasActions;
      final showTopBar = !inlineSubPageHeader && (title != null || hasActions);

      Widget buildHeaderRow() {
        if (inlineSubPageHeader) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Row(
              children: [
                const AppBackButton(),
                const SizedBox(width: AppSpacing.md),
                if (topHeading != null)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          topHeading,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        if (headingSubtitle != null) ...[
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            headingSubtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: context.colors.muted),
                          ),
                        ],
                      ],
                    ),
                  ),
                ?trailing,
              ],
            ),
          );
        }
        final titleColumn = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              topHeading!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: isTabScreen
                  ? Theme.of(context).textTheme.headlineLarge
                  : Theme.of(context).textTheme.headlineMedium,
            ),
            if (headingSubtitle != null) ...[
              const SizedBox(height: AppSpacing.xxs),
              Text(
                headingSubtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: context.colors.muted,
                ),
              ),
            ],
          ],
        );
        return LayoutBuilder(
          builder: (context, constraints) => Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (headingMiddle == null)
                Expanded(child: titleColumn)
              else ...[
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth * 0.48,
                  ),
                  child: titleColumn,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: headingMiddle!),
              ],
              if (trailing != null) ...[
                const SizedBox(width: AppSpacing.sm),
                trailing,
              ],
            ],
          ),
        );
      }

      final showHeaderRow = topHeading != null || inlineSubPageHeader;

      final list = ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          AppSizes.pagePadding,
          showTopBar ? AppSpacing.xs : AppSizes.pagePadding,
          AppSizes.pagePadding,
          AppSizes.pagePadding,
        ),
        itemCount: children.length + (showHeaderRow ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
        itemBuilder: (context, i) {
          if (showHeaderRow) {
            if (i == 0) return buildHeaderRow();
            return children[i - 1];
          }
          return children[i];
        },
      );

      return Scaffold(
        appBar: showTopBar
            ? AppBar(
                titleSpacing: 0,
                toolbarHeight: AppSizes.backButton + AppSpacing.lg,
                automaticallyImplyLeading: false,
                leadingWidth:
                    AppSizes.pagePadding + AppSizes.backButton + AppSpacing.sm,
                leading: canPop
                    ? const Padding(
                        padding: EdgeInsets.only(left: AppSizes.pagePadding),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: AppBackButton(),
                        ),
                      )
                    : null,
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
