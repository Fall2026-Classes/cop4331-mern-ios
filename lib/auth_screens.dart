import 'package:flutter/material.dart';

import 'api.dart';
import 'diary_screen.dart';
import 'widgets.dart';

/// Lets the user point the app at a different server (e.g. http://192.168.1.20:5000).
Future<void> showServerDialog(BuildContext context) async {
  final ctrl = TextEditingController(text: Api.baseUrl);
  final saved = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Server'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: ctrl,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: const InputDecoration(hintText: 'https://mern.najoalan.xyz'),
          ),
          const SizedBox(height: 8),
          const Text('Address of the ReelTalk web server (it serves the /api routes).',
              style: TextStyle(color: kMuted, fontSize: 12)),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            ctrl.text = Api.defaultBaseUrl;
          },
          child: const Text('Default'),
        ),
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
      ],
    ),
  );
  if (saved == true) await Api.setBaseUrl(ctrl.text);
}

class _AuthScaffold extends StatelessWidget {
  const _AuthScaffold({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kBg,
        actions: [
          IconButton(
            tooltip: 'Server',
            icon: const Icon(Icons.dns_outlined),
            onPressed: () => showServerDialog(context),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: kBorder),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Brand(size: 32),
                    const SizedBox(height: 4),
                    const Text('Rate and review every movie and show you watch.', style: TextStyle(color: kMuted)),
                    const SizedBox(height: 20),
                    Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    ...children,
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

class _Message extends StatelessWidget {
  const _Message(this.text, {this.error = true});
  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final color = error ? kDanger : kAccent;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
      child: Text(text, style: TextStyle(color: color)),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.login = '', this.justRegistered = false, this.notice});
  final String login;
  final bool justRegistered;
  final String? notice;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  late final _login = TextEditingController(text: widget.login);
  final _password = TextEditingController();
  bool _busy = false;
  bool _needsVerify = false;
  String? _error;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
      _needsVerify = false;
    });
    try {
      await Api.login(_login.text.trim(), _password.text);
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const DiaryScreen()),
        (_) => false,
      );
    } on ApiException catch (e) {
      setState(() {
        _busy = false;
        _needsVerify = e.status == 403;
        _error = switch (e.status) {
          0 || 403 => e.message, // can't reach server / email not verified yet
          401 => 'The username or password is incorrect.',
          _ => 'Login failed: ${e.message}',
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      title: 'Log in',
      children: [
        if (widget.justRegistered && _error == null)
          const _Message('Account created. Check your email to verify your account before logging in.', error: false),
        if (widget.notice != null && _error == null) _Message(widget.notice!, error: false),
        if (_error != null) _Message(_error!),
        if (_needsVerify)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: OutlinedButton(
              onPressed: () => _push(context, const VerifyEmailScreen()),
              child: const Text('I have the verification link'),
            ),
          ),
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _login,
                decoration: const InputDecoration(labelText: 'Username'),
                autocorrect: false,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.username],
                validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _password,
                decoration: const InputDecoration(labelText: 'Password'),
                obscureText: true,
                autofillHints: const [AutofillHints.password],
                onFieldSubmitted: (_) => _submit(),
                validator: (v) => (v ?? '').isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(_busy ? 'Logging in...' : 'Log in'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => _push(context, const ForgotPasswordScreen()),
          child: const Text('Forgot your password?'),
        ),
        TextButton(
          onPressed: () => _push(context, const RegisterScreen()),
          child: const Text("Don't have an account? Register"),
        ),
      ],
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _email = TextEditingController();
  final _login = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final login = _login.text.trim();
      await Api.register(
        firstName: _first.text.trim(),
        lastName: _last.text.trim(),
        email: _email.text.trim(),
        login: login,
        password: _password.text,
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => LoginScreen(login: login, justRegistered: true)),
        (_) => false,
      );
    } on ApiException catch (e) {
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  String? _required(String? v) => (v ?? '').trim().isEmpty ? 'Required' : null;

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      title: 'Create an account',
      children: [
        if (_error != null) _Message(_error!),
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Expanded(
                  child: TextFormField(
                    controller: _first,
                    decoration: const InputDecoration(labelText: 'First name'),
                    textInputAction: TextInputAction.next,
                    validator: _required,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _last,
                    decoration: const InputDecoration(labelText: 'Last name'),
                    textInputAction: TextInputAction.next,
                    validator: _required,
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              TextFormField(
                controller: _email,
                decoration: const InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                validator: _emailValidator,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _login,
                decoration: const InputDecoration(labelText: 'Username (3-30 characters)'),
                autocorrect: false,
                textInputAction: TextInputAction.next,
                validator: (v) {
                  final s = (v ?? '').trim();
                  return s.length < 3 || s.length > 30 ? 'Must be 3-30 characters' : null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _password,
                decoration: const InputDecoration(labelText: 'Password (6+ characters)'),
                obscureText: true,
                textInputAction: TextInputAction.next,
                validator: (v) => (v ?? '').length < 6 ? 'At least 6 characters' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _confirm,
                decoration: const InputDecoration(labelText: 'Confirm password'),
                obscureText: true,
                onFieldSubmitted: (_) => _submit(),
                validator: (v) => v != _password.text ? 'Passwords do not match.' : null,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(_busy ? 'Creating...' : 'Register'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Already have an account? Log in'),
        ),
      ],
    );
  }
}

void _push(BuildContext context, Widget screen) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

String? _emailValidator(String? v) =>
    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch((v ?? '').trim()) ? null : 'Enter a valid email';

/// Asks the API to email a password reset link.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _busy = false;
  String? _message;
  String? _error;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _message = null;
      _error = null;
    });
    try {
      final msg = await Api.forgotPassword(_email.text.trim());
      if (mounted) setState(() => _message = msg);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      title: 'Forgot password',
      children: [
        const Text('Enter the email address associated with your account.', style: TextStyle(color: kMuted)),
        const SizedBox(height: 12),
        if (_message != null) _Message(_message!, error: false),
        if (_error != null) _Message(_error!),
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _email,
                decoration: const InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                autofillHints: const [AutofillHints.email],
                onFieldSubmitted: (_) => _submit(),
                validator: _emailValidator,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(_busy ? 'Sending...' : 'Send reset link'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => _push(context, const ResetPasswordScreen()),
          child: const Text('I have the reset link'),
        ),
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Back to login')),
      ],
    );
  }
}

/// Sets a new password using the link (or token) from the reset email.
/// The link also opens the web app's reset page, so this is just a shortcut.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _link = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Api.resetPassword(_link.text, _password.text);
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const LoginScreen(
            notice: 'Password reset successfully. You can log in with your new password.',
          ),
        ),
        (_) => false,
      );
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      title: 'Reset password',
      children: [
        const Text('Paste the reset link from your email, then choose a new password.',
            style: TextStyle(color: kMuted)),
        const SizedBox(height: 12),
        if (_error != null) _Message(_error!),
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _link,
                decoration: const InputDecoration(labelText: 'Reset link'),
                autocorrect: false,
                keyboardType: TextInputType.url,
                validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _password,
                decoration: const InputDecoration(labelText: 'New password (6+ characters)'),
                obscureText: true,
                validator: (v) => (v ?? '').length < 6 ? 'At least 6 characters' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _confirm,
                decoration: const InputDecoration(labelText: 'Confirm new password'),
                obscureText: true,
                onFieldSubmitted: (_) => _submit(),
                validator: (v) => v != _password.text ? 'Passwords do not match.' : null,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(_busy ? 'Resetting...' : 'Reset password'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Verifies an account using the link (or token) from the verification email.
/// Opening the link in Safari does the same thing through the web app.
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  final _link = TextEditingController();
  bool _busy = false;
  String? _error;

  Future<void> _submit() async {
    if (_link.text.trim().isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final msg = await Api.verifyEmail(_link.text);
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => LoginScreen(notice: msg)),
        (_) => false,
      );
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      title: 'Verify email',
      children: [
        const Text('Paste the verification link from your email, or just open the link on this phone.',
            style: TextStyle(color: kMuted)),
        const SizedBox(height: 12),
        if (_error != null) _Message(_error!),
        TextField(
          controller: _link,
          decoration: const InputDecoration(labelText: 'Verification link'),
          autocorrect: false,
          keyboardType: TextInputType.url,
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(_busy ? 'Verifying...' : 'Verify'),
          ),
        ),
      ],
    );
  }
}
