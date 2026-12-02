// Bum (UMNav) — Flutter port of the UM Campus Bus Route Planner.
// UI follows the Figma-based light theme first built for the retired web prototype:
// Get started → Sign in (mock) → Plan trip / Bus routes / Saved.

import 'package:material_ui/material_ui.dart';
import 'state/app_state.dart';
import 'ui/app_shell.dart';
import 'ui/journey_map_3d.dart';
import 'ui/screens/onboarding_screen.dart';
import 'ui/screens/signin_screen.dart';
import 'ui/theme.dart';

void main() {
  useBundledMapLibreJs();
  runApp(const UmNavApp());
}

class UmNavApp extends StatelessWidget {
  const UmNavApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bum — UM Campus Bus Route Planner',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const RootPage(),
    );
  }
}

enum _Gate { onboarding, signIn }

class RootPage extends StatefulWidget {
  const RootPage({super.key});
  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends State<RootPage> {
  final _state = AppState();
  _Gate _gate = _Gate.onboarding;

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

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
              } else if (_gate == _Gate.signIn) {
                page = SignInScreen(
                  key: const ValueKey('signin'),
                  onSignedIn: _state.signIn,
                  onBack: () => setState(() => _gate = _Gate.onboarding),
                );
              } else {
                page = SafeArea(
                  key: const ValueKey('onboarding'),
                  child: OnboardingScreen(
                    onGetStarted: _state.signIn,
                    onSignIn: () => setState(() => _gate = _Gate.signIn),
                  ),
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
