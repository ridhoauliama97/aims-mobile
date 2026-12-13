import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../data/models/branding.dart';
import '../session/session_controller.dart';
import 'login_controller.dart';
import 'login_preferences.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nik = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final lastNik = await ref.read(loginPreferencesProvider).lastNik();
      if (!mounted ||
          lastNik == null ||
          lastNik.isEmpty ||
          _nik.text.isNotEmpty) {
        return;
      }
      _nik.text = lastNik;
    });
  }

  @override
  void dispose() {
    _nik.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    FocusScope.of(context).unfocus();
    await ref
        .read(loginControllerProvider.notifier)
        .submit(_nik.text.trim(), _password.text);
  }

  @override
  Widget build(BuildContext context) {
    final login = ref.watch(loginControllerProvider);
    final session = ref.watch(sessionControllerProvider);
    final sessionError = session is SessionUnauthenticated
        ? session.message
        : null;
    final branding = ref.watch(brandingProvider).value ?? Branding.fallback;
    final logo = ref.watch(brandingLogoProvider).value;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _BrandHeader(branding: branding, logo: logo),
                    const SizedBox(height: 28),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AimsColors.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AimsColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            key: const Key('login-nik'),
                            controller: _nik,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.username],
                            decoration: const InputDecoration(labelText: 'NIK'),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? 'NIK wajib diisi'
                                : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            key: const Key('login-password'),
                            controller: _password,
                            obscureText: _obscure,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.password],
                            decoration: InputDecoration(
                              labelText: 'Password',
                              suffixIcon: IconButton(
                                tooltip: _obscure
                                    ? 'Tampilkan password'
                                    : 'Sembunyikan password',
                                icon: Icon(
                                  _obscure
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                                onPressed: () =>
                                    setState(() => _obscure = !_obscure),
                              ),
                            ),
                            validator: (value) => value == null || value.isEmpty
                                ? 'Password wajib diisi'
                                : null,
                            onFieldSubmitted: (_) => _submit(),
                          ),
                          if (login.error != null || sessionError != null) ...[
                            const SizedBox(height: 16),
                            Text(
                              login.error ?? sessionError!,
                              style: const TextStyle(
                                color: AimsColors.nonComply,
                              ),
                            ),
                          ],
                          const SizedBox(height: 24),
                          FilledButton(
                            onPressed: login.loading ? null : _submit,
                            child: login.loading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Masuk'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Gunakan NIK dan password AIMS Anda.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader({required this.branding, required this.logo});

  final Branding branding;
  final Uint8List? logo;

  @override
  Widget build(BuildContext context) {
    final logoBytes = logo;
    return Column(
      children: [
        if (logoBytes != null)
          Image.memory(logoBytes, height: 64, fit: BoxFit.contain)
        else
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AimsColors.navy,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              branding.appName.isEmpty ? 'A' : branding.appName.substring(0, 1),
              style: const TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 30,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        const SizedBox(height: 16),
        Text(
          branding.appName,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.displaySmall,
        ),
        const SizedBox(height: 4),
        Text(
          branding.appSubtitle,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
