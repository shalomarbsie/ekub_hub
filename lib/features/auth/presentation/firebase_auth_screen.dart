import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../domain/auth_repository.dart';
import '../domain/user.dart';
import 'providers/auth_session_provider.dart';

class FirebaseAuthScreen extends ConsumerStatefulWidget {
  const FirebaseAuthScreen({super.key, this.registering = false});

  final bool registering;

  @override
  ConsumerState<FirebaseAuthScreen> createState() => _FirebaseAuthScreenState();
}

class _FirebaseAuthScreenState extends ConsumerState<FirebaseAuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _phone = TextEditingController();

  bool _busy = false;
  String? _createdUid;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    ref.listenManual(authSessionProvider, (_, session) {
      if (session.asData?.value == null) return;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ref.read(authSessionProvider).asData?.value != null) {
          context.goNamed('dashboard');
        }
      });
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  String? _required(String? value) {
    return (value ?? '').trim().isEmpty ? 'This field is required.' : null;
  }

  Future<void> _submit(String? existingUid) async {
    if (_busy || !_formKey.currentState!.validate()) return;

    setState(() {
      _busy = true;
      _submitError = null;
    });

    final email = _email.text.trim().toLowerCase();
    final password = _password.text;
    final fullName = _name.text.trim();
    final phone = _phone.text.trim();
    final auth = ref.read(authRepositoryProvider);
    final profiles = ref.read(profileRepositoryProvider);

    try {
      if (!widget.registering && existingUid == null) {
        await auth.signIn(email: email, password: password);
        return;
      }

      final uid =
          existingUid ?? await auth.register(email: email, password: password);
      _createdUid = uid;

      await profiles.upsertOwnProfile(
        User(
          id: uid,
          fullName: fullName,
          email: email,
          phone: phone,
          createdAt: DateTime.now().toUtc(),
        ),
      );

      if (mounted) {
        ref.invalidate(profileByUidProvider(uid));
      }
    } on AuthFailure catch (error) {
      if (mounted) {
        setState(() => _submitError = error.message);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _submitError = 'Could not save your profile. Try again.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  void _retrySession() {
    final uid = ref.read(authUidProvider).asData?.value;
    if (uid == null) {
      ref.invalidate(authUidProvider);
    } else {
      ref.invalidate(profileByUidProvider(uid));
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authSessionProvider);
    final sessionError = session.asError?.error;
    final existingUid =
        _createdUid ??
        (sessionError is ProfileRequired ? sessionError.uid : null);
    final showProfileFields = widget.registering || existingUid != null;
    final loadFailed = sessionError != null && sessionError is! ProfileRequired;
    final title = existingUid != null
        ? 'Complete profile'
        : widget.registering
        ? 'Register'
        : 'Sign In';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (showProfileFields)
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Full name'),
                validator: _required,
              ),
            TextFormField(
              controller: _email,
              decoration: const InputDecoration(labelText: 'Email'),
              keyboardType: TextInputType.emailAddress,
              validator: _required,
            ),
            if (existingUid == null)
              TextFormField(
                controller: _password,
                decoration: const InputDecoration(labelText: 'Password'),
                obscureText: true,
                validator: _required,
              ),
            if (showProfileFields)
              TextFormField(
                controller: _phone,
                decoration: const InputDecoration(labelText: 'Phone'),
                keyboardType: TextInputType.phone,
                validator: _required,
              ),
            const SizedBox(height: 16),
            if (_busy || session.isLoading) const LinearProgressIndicator(),
            if (_submitError != null) Text(_submitError!),
            if (loadFailed) ...[
              const Text('Could not load your session.'),
              TextButton(onPressed: _retrySession, child: const Text('Retry')),
            ],
            FilledButton(
              onPressed: _busy || session.isLoading || loadFailed
                  ? null
                  : () => _submit(existingUid),
              child: Text(existingUid == null ? title : 'Save profile'),
            ),
            if (existingUid == null)
              TextButton(
                onPressed: _busy
                    ? null
                    : () => context.goNamed(
                        widget.registering ? 'signIn' : 'register',
                      ),
                child: Text(
                  widget.registering ? 'Back to Sign In' : 'Register',
                ),
              ),
          ],
        ),
      ),
    );
  }
}
