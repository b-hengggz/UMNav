// Page 2 — Sign in (web: #page-signin). Visual mock only: the app has no
// backend, so any non-empty email + password lets you in.

import 'package:material_ui/material_ui.dart';
import '../theme.dart';
import '../widgets.dart';

class SignInScreen extends StatefulWidget {
  final VoidCallback onSignedIn;
  final VoidCallback onBack;
  const SignInScreen(
      {super.key, required this.onSignedIn, required this.onBack});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'Enter your email and password to continue.');
      return;
    }
    widget.onSignedIn();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.gap + 8, vertical: 24),
        child: Column(
          children: [
            const BumLogo(size: 64),
            const SizedBox(height: 10),
            const Text('Welcome back',
                style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy)),
            const SizedBox(height: 4),
            const Text('Sign in to plan your next trip.',
                style: TextStyle(color: AppColors.textDim)),
            const SizedBox(height: 20),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const FieldLabel('Email'),
                  const SizedBox(height: 5),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration:
                        const InputDecoration(hintText: 'you@um.edu.my'),
                  ),
                  const SizedBox(height: AppSizes.gap),
                  const FieldLabel('Password'),
                  const SizedBox(height: 5),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    onSubmitted: (_) => _submit(),
                    decoration: const InputDecoration(hintText: '••••••••'),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: AppSizes.gap),
                    Text(_error!,
                        style: const TextStyle(
                            color: AppColors.danger, fontSize: 13.5)),
                  ],
                  const SizedBox(height: AppSizes.gap),
                  PrimaryButton(label: 'Sign in', onPressed: _submit),
                ],
              ),
            ),
            const SizedBox(height: 12),
            GhostButton(label: '← Back', onPressed: widget.onBack),
          ],
        ),
      ),
    );
  }
}
