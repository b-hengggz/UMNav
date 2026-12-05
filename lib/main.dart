// Bum (UMNav) — Flutter port of the UM Campus Bus Route Planner.
// UI follows the Figma-based light theme first built for the retired web prototype:
// Get started → Plan trip / Bus routes / Saved. Sign-in was dropped for the
// hackathon demo (same decision as the web version).

import 'package:material_ui/material_ui.dart';
import 'state/app_state.dart';
import 'ui/app_shell.dart';
import 'ui/journey_map_3d.dart';
import 'ui/screens/onboarding_screen.dart';
import 'ui/theme.dart';

void main() {
  useBundledMapLibreJs();
  runApp(const UmNavApp());
}

class UmNavApp extends StatelessWidget {
  const UmNavApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _rootState,
      builder: (context, _) => MaterialApp(
        title: 'Bum — UM Campus Bus Route Planner',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(dark: _rootState.darkMode),
        home: const RootPage(),
      ),
    );
  }
}

/// Single app-level state: the theme switch in Settings rebuilds the
/// MaterialApp through this.
final AppState _rootState = AppState();

/// Test hook: widget tests share one process, so the singleton state must
/// be reset between tests (the previous test may have signed in).
@visibleForTesting
void resetRootStateForTests() {
  _rootState
    ..signedIn = false
    ..darkMode = false
    ..fromId = null
    ..toId = null
    ..results = null
    ..recent.clear()
    ..saved.clear();
}

class RootPage extends StatefulWidget {
  const RootPage({super.key});
  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends State<RootPage> {
  AppState get _state => _rootState;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        // Same 480px mobile column as the web layout on wide screens.
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.maxWidth),
          child: ListenableBuilder(
            listenable: _state,
            builder: (context, _) {
              final Widget page;
              if (_state.signedIn) {
                page = AppShell(key: const ValueKey('app'), state: _state);
              } else {
                // One "Get started" tap enters the app directly — no sign-in
                // gate, matching the demo-simplification decision on web.
                page = SafeArea(
                  key: const ValueKey('onboarding'),
                  child: OnboardingScreen(onGetStarted: _state.signIn),
                );
              }
              return AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200), child: page);
            },
          ),
        ),
      ),
    );
  }
}
