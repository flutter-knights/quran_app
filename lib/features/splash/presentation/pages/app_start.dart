import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:quran_app/config/theme/app_theme.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/features/splash/presentation/pages/splash_page.dart';
import 'package:quran_app/features/splash/presentation/pages/start_failure_page.dart';

class AppStart extends StatefulWidget {
  const AppStart({
    super.key,
    required this.open,
    required this.isStorageFull,
    required this.builder,
  });

  final Future<void> Function() open;
  final bool Function(Object error) isStorageFull;
  final WidgetBuilder builder;

  @override
  State<AppStart> createState() => _AppStartState();
}

class _AppStartState extends State<AppStart> {
  Object? _error;
  bool _trying = true;
  bool _opened = false;
  bool _covered = true;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    try {
      await widget.open();
      _opened = true;
    } catch (error, stack) {
      debugPrint('Start-up failed: $error\n$stack');
      _error = error;
    }
    _trying = false;
    if (mounted) setState(() {});
  }

  void _retry() {
    if (_trying) return;
    setState(() => _trying = true);
    _open();
  }

  @override
  Widget build(BuildContext context) => Stack(
    textDirection: TextDirection.ltr,
    fit: StackFit.expand,
    children: [
      if (_opened) widget.builder(context),
      if (_covered)
        IgnorePointer(
          ignoring: _opened,
          child: ExcludeSemantics(
            excluding: _opened,
            child: AnimatedOpacity(
              opacity: _opened ? 0 : 1,
              duration: AppMotion.fade,
              onEnd: () => setState(() => _covered = false),
              child: _cover(context),
            ),
          ),
        ),
    ],
  );

  Widget _cover(BuildContext context) {
    final phone = View.of(context).platformDispatcher.locale.languageCode;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: furqanTheme(FurqanColors.light),
      darkTheme: furqanTheme(FurqanColors.dark),
      locale: Locale(phone == 'en' ? 'en' : 'ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => AnnotatedRegion(
        value: systemBars(context.furqan),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 2,
          child: child!,
        ),
      ),
      home: switch (_error) {
        null => const SplashPage(),
        final error => StartFailurePage(
          storageFull: widget.isStorageFull(error),
          trying: _trying,
          onRetry: _retry,
        ),
      },
    );
  }
}
