import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'model/look.dart';
import 'providers.dart';
import 'services/juice.dart';
import 'ui/splash_page.dart';

/// Built on [WidgetsApp] rather than Material: there are no ripples, overlays
/// or theme animations to switch off for e-ink.
class InkwellApp extends ConsumerStatefulWidget {
  const InkwellApp({super.key});

  @override
  ConsumerState<InkwellApp> createState() => _InkwellAppState();
}

class _InkwellAppState extends ConsumerState<InkwellApp>
    with WidgetsBindingObserver {
  late final _screens = _ScreenObserver(() {
    ref.read(juiceProvider).send(JuiceEvent.screenChanged);
  });

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(todayProvider.notifier).refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final look = ref.watch(lookProvider);
    return WidgetsApp(
      title: 'Inkwell Almanac',
      color: paper,
      textStyle: bodyStyle,
      debugShowCheckedModeBanner: false,
      navigatorObservers: [_screens],
      pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
        settings: settings,
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (context, _, _) => builder(context),
      ),
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Color(0x00000000),
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
          systemNavigationBarColor: paper,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations:
                !look.motion || MediaQuery.disableAnimationsOf(context),
          ),
          child: child!,
        ),
      ),
      home: const SplashPage(),
    );
  }
}

class _ScreenObserver extends NavigatorObserver {
  _ScreenObserver(this.onChange);
  final VoidCallback onChange;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute != null) onChange();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      onChange();

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      onChange();
}
