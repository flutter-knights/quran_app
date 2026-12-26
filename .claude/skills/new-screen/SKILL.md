---
name: new-screen
description: Add a new screen/page to an existing feature with proper Cubit integration and routing
user-invocable: true
argument-hint: "<screen-name>"
---

# Add New Screen

Read `routing-and-navigation.md`, `state-management-patterns.md`, `detail-screen-reuse.md`, `loading-states.md` and `core-widgets.md` first.

## 1. Create the page file

`lib/features/<feature>/presentation/pages/<view_name>_page.dart`. Widgets only this screen uses go in `pages/widgets/`.

```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/feedback/app_skeleton.dart';
import 'package:quran_app/core/widgets/feedback/state_view.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';

class ExamplePage extends StatelessWidget {
  const ExamplePage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return AppPage(
      title: s.example_title,
      child: BlocBuilder<ExampleCubit, ExampleState>(
        builder: (context, state) => switch (state) {
          ExampleLoading() => const SkeletonRows(),
          ExampleLoaded(:final items) => ListView(
            primary: true,
            padding: EdgeInsets.only(
              bottom: MediaQuery.paddingOf(context).bottom + 12,
            ),
            children: [
              RowGroup(
                children: [for (final item in items) AppRow(title: item.name)],
              ),
            ],
          ),
          ExampleFailed(:final message) => StateView(
            icon: AppIcons.error,
            title: s.example_failed,
            message: message,
            action: AppButton(
              s.common_retry,
              kind: AppButtonKind.tonal,
              onPressed: context.read<ExampleCubit>().load,
            ),
          ),
        },
      ),
    );
  }
}
```

- Loading is a skeleton (`SkeletonRows`, or `AppSkeleton` over `Bone`s shaped like the loaded layout), never a spinner. An empty list gets its own `StateView`.
- Text is `AppText(role: TextRole.x)`, colours are `context.furqan`, icons are `AppIcons`.
- Snackbars, navigation and sheets go in a `BlocListener` or a callback, never in `builder`.

## 2. Add the route

Path constant in `lib/config/router/app_router.dart`:

```dart
static const examplePath = "/example";
```

Route in `lib/config/router/app_routes.dart`: inside the tab's `StatefulShellBranch` when the page keeps the bar, else at the root (`_dockedPage((context, state) => …)` when it needs the mini player):

```dart
GoRoute(
  path: AppRouter.examplePath,
  pageBuilder: _fadePage(
    builder: (context, state) => BlocProvider(
      create: (_) => sl<ExampleCubit>()..load(),
      child: const ExamplePage(),
    ),
  ),
),
```

Params go in `extra` with a typed cast (`state.extra as int`). Navigate with `context.push(AppRouter.examplePath)`.

## 3. Strings

Add each key to `PendingS` (`lib/core/localization/pending_s.dart`), `lib/l10n/intl_ar.arb` and `lib/l10n/intl_en.arb`, word for word the same (see `localization.md`). Never edit `lib/generated/`.

## 4. Test

Pump the page with `tester.pumpApp(…)` (`test/support/app_harness.dart`): loading, loaded, empty and failed, in Arabic and English, and at `textScale: 2` without overflow.
