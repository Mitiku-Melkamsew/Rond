import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rond/core/l10n/app_strings.dart';
import 'package:rond/core/result/failure.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/core/theme/app_theme.dart';
import 'package:rond/core/util/run_action.dart';
import 'package:rond/core/widgets/confirm_dialog.dart';
import 'package:rond/core/widgets/prompt_dialog.dart';

void main() {
  testWidgets(
    'NFR-MNT-1 runAction, confirmDialog, and promptDialog show feedback and return choices',
    (tester) async {
      bool? confirmed;
      String? entered;
      String? failedMessage;

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: Builder(
              builder: (ctx) => Column(
                children: [
                  TextButton(
                    onPressed: () => runAction(
                      ctx,
                      () async => const Ok<void>(null),
                      success: 'Saved ok',
                    ),
                    child: const Text('Run'),
                  ),
                  TextButton(
                    onPressed: () async {
                      final ok = await runAction(
                        ctx,
                        () async => const Err<void>(OfflineFailure()),
                      );
                      if (!ok) failedMessage = AppStrings.connectToEdit;
                    },
                    child: const Text('Fail'),
                  ),
                  TextButton(
                    onPressed: () async {
                      confirmed = await confirmDialog(
                        ctx,
                        title: 'Confirm?',
                        message: 'Sure?',
                        confirmLabel: 'Yes',
                        danger: true,
                      );
                    },
                    child: const Text('Ask'),
                  ),
                  TextButton(
                    onPressed: () async {
                      entered = await promptDialog(
                        ctx,
                        title: 'Prompt',
                        label: 'Name',
                      );
                    },
                    child: const Text('Prompt'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Run'));
      await tester.pump();
      expect(find.text('Saved ok'), findsOneWidget);
      ScaffoldMessenger.of(tester.element(find.text('Run'))).clearSnackBars();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Fail'));
      await tester.pump();
      expect(failedMessage, AppStrings.connectToEdit);
      expect(find.text(AppStrings.connectToEdit), findsOneWidget);

      await tester.tap(find.text('Ask'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yes'));
      await tester.pumpAndSettle();
      expect(confirmed, isTrue);

      await tester.tap(find.text('Prompt'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(entered, isNull);
    },
  );
}
