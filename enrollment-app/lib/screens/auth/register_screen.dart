import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/auth_field.dart';
import '../../widgets/auth_layout.dart';
import '../../widgets/error_banner.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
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
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final tr = context.translations.tr;
    if (context.read<AuthProvider>().isBusy) return;
    setState(() => _submitted = true);
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await context.read<AuthProvider>().register(
      email: _emailCtrl.text.trim(),
      password: _passwordCtrl.text,
    );

    // Registered users are signed in right away. Close this screen so the
    // AuthGate underneath (now showing the home screen) becomes visible.
    if (ok && mounted) {
      navigator.pop();
      messenger.showSnackBar(AppToast(tr('Account created.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return AuthLayout(
      title: context.tr('Sign up'),
      subtitle: context.tr('Create your student account.'),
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
                  autocorrect: false,
                  enableSuggestions: false,
                  autofillHints: const [AutofillHints.email],
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    hintText: context.tr('Enter your email'),
                  ),
                  validator: (v) {
                    final t = v?.trim() ?? '';
                    if (t.isEmpty) return context.tr('Enter your email');
                    if (!t.contains('@') || !t.contains('.')) {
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
                  autocorrect: false,
                  enableSuggestions: false,
                  autofillHints: const [AutofillHints.newPassword],
                  obscureText: _obscure,
                  textInputAction: TextInputAction.next,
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
                  validator: (v) => (v == null || v.length < 6)
                      ? context.tr('Use at least 6 characters')
                      : null,
                ),
              ),
              const SizedBox(height: 16),
              AuthField(
                label: context.tr('Confirm password'),
                child: TextFormField(
                  controller: _confirmCtrl,
                  autocorrect: false,
                  enableSuggestions: false,
                  autofillHints: const [AutofillHints.newPassword],
                  obscureText: _obscure,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    hintText: context.tr('Re-enter your password'),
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
                  validator: (v) => v != _passwordCtrl.text
                      ? context.tr('Passwords do not match')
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
                    : Text(context.tr('Create account')),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: auth.isBusy
                    ? null
                    : () => Navigator.of(context).pop(),
                child: Text(context.tr('Have an account? Sign in')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
