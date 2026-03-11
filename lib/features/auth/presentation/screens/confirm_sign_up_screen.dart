import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vektorkit_pro/core/routing/route_paths.dart';
import 'package:vektorkit_pro/features/auth/application/auth_controller.dart';

class ConfirmSignUpScreen extends ConsumerStatefulWidget {
  const ConfirmSignUpScreen({super.key});

  @override
  ConsumerState<ConfirmSignUpScreen> createState() =>
      _ConfirmSignUpScreenState();
}

class _ConfirmSignUpScreenState extends ConsumerState<ConfirmSignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final pendingEmail = ref.read(authControllerProvider).pendingEmail;
    if (pendingEmail != null) _emailController.text = pendingEmail;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final controller = ref.read(authControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Confirm Email')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Email is required'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _codeController,
                decoration: const InputDecoration(labelText: 'Confirmation Code'),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Code is required'
                    : null,
              ),
              if (authState.errorMessage != null) ...[
                const SizedBox(height: 8),
                Text(
                  authState.errorMessage!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: authState.isBusy
                    ? null
                    : () async {
                        if (!_formKey.currentState!.validate()) return;
                        final ok = await controller.confirmSignUp(
                          email: _emailController.text.trim(),
                          code: _codeController.text.trim(),
                        );
                        if (!ok || !context.mounted) return;
                        context.go(RoutePaths.signIn);
                      },
                child: authState.isBusy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Confirm'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: authState.isBusy
                    ? null
                    : () => controller.resendCode(_emailController.text.trim()),
                child: const Text('Resend Code'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
