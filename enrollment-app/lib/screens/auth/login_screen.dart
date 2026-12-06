import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/auth_field.dart';
import '../../widgets/auth_layout.dart';
import '../../widgets/error_banner.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscure = true;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthProvider>().clearError();
    });
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final tr = context.translations.tr;
    if (context.read<AuthProvider>().isBusy) return;
    setState(() => _submitted = true);
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    // On success, AuthGate swaps this screen for the home screen by itself.
    final messenger = ScaffoldMessenger.of(context);
    final success = await context.read<AuthProvider>().login(
      _emailCtrl.text.trim(),
      _passwordCtrl.text,
    );
    if (success && messenger.mounted) {
      messenger.showSnackBar(AppToast(tr('Signed in successfully')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return AuthLayout(
      title: context.tr('Welcome back'),
      subtitle: context.tr('Sign in to continue.'),
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          autovalidateMode: _submitted
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (auth.error != null) ...[
                ErrorBanner(auth.error!),
                const SizedBox(height: 16),
              ],
              AuthField(
                label: context.tr('Email address'),
                child: TextFormField(
                  controller: _emailCtrl,
                  autofillHints: const [AutofillHints.email],
                  autocorrect: false,
                  enableSuggestions: false,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    hintText: context.tr('Enter your email'),
                  ),
                  validator: (v) {
                    final t = v?.trim() ?? '';
                    if (t.isEmpty) return context.tr('Enter your email');
                    if (!t.contains('@')) {
                      return context.tr('Enter a valid email');
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(height: 16),
              AuthField(
                label: context.tr('Password'),
                child: TextFormField(
                  controller: _passwordCtrl,
                  autofillHints: const [AutofillHints.password],
                  autocorrect: false,
                  enableSuggestions: false,
                  obscureText: _obscure,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    hintText: context.tr('Enter your password'),
                    suffixIcon: IconButton(
                      tooltip: _obscure
                          ? context.tr('Show password')
                          : context.tr('Hide password'),
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  validator: (v) => (v == null || v.isEmpty)
                      ? context.tr('Enter your password')
                      : null,
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: auth.isBusy ? null : _submit,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: auth.isBusy
                    ? SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.onInk,
                        ),
                      )
                    : Text(context.tr('Sign in')),
              ),
              const SizedBox(height: 24),
              Text(
                context.tr("Don't have an account?"),
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted),
              ),
              TextButton(
                onPressed: auth.isBusy
                    ? null
                    : () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const RegisterScreen(),
                        ),
                      ),
                child: Text(context.tr('Sign up')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
