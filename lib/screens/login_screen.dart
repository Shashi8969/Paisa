import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../theme/app_theme.dart';
import '../providers/app_providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  // tabs: 'signin' | 'signup'
  String _tab = 'signin';

  final _nameCtrl    = TextEditingController();
  final _emailCtrl   = TextEditingController();
  final _passCtrl    = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _loading       = false;
  bool _obscurePass   = true;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose(); _emailCtrl.dispose();
    _passCtrl.dispose(); _confirmCtrl.dispose();
    super.dispose();
  }

  void _setError(String? msg) => setState(() => _error = msg);
  void _setLoading(bool v)    => setState(() => _loading = v);

  // ── Google Sign-In ─────────────────────────────────────────────────────────
  Future<void> _googleSignIn() async {
    _setError(null);
    _setLoading(true);
    try {
      final result = await ref.read(authServiceProvider).signInWithGoogle();
      if (result != null && mounted) context.go('/dashboard');
    } catch (e) {
      _setError('Google sign-in failed. Try again.');
    } finally {
      if (mounted) _setLoading(false);
    }
  }

  // ── Email Sign In ──────────────────────────────────────────────────────────
  Future<void> _emailSignIn() async {
    _setError(null);
    final email = _emailCtrl.text.trim();
    final pass  = _passCtrl.text;
    if (email.isEmpty || pass.isEmpty) {
      _setError('Enter email and password');
      return;
    }
    _setLoading(true);
    try {
      await ref.read(authServiceProvider).signInWithEmail(
          email: email, password: pass);
      if (mounted) context.go('/dashboard');
    } on Exception catch (e) {
      _setError(_friendlyError(e.toString()));
    } finally {
      if (mounted) _setLoading(false);
    }
  }

  // ── Email Sign Up ──────────────────────────────────────────────────────────
  Future<void> _emailSignUp() async {
    _setError(null);
    final name  = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final pass  = _passCtrl.text;
    final conf  = _confirmCtrl.text;

    if (name.isEmpty)  { _setError('Enter your name'); return; }
    if (email.isEmpty) { _setError('Enter your email'); return; }
    if (pass.length < 6) { _setError('Password must be at least 6 characters'); return; }
    if (pass != conf)  { _setError('Passwords do not match'); return; }

    _setLoading(true);
    try {
      await ref.read(authServiceProvider).signUpWithEmail(
          name: name, email: email, password: pass);
      if (mounted) context.go('/dashboard');
    } on Exception catch (e) {
      _setError(_friendlyError(e.toString()));
    } finally {
      if (mounted) _setLoading(false);
    }
  }

  // ── Forgot password ────────────────────────────────────────────────────────
  Future<void> _forgotPassword() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty) { _setError('Enter your email first, then tap forgot password'); return; }
    try {
      await ref.read(authServiceProvider).sendPasswordReset(email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Reset link sent! Check your email.')));
      }
    } catch (e) {
      _setError('Could not send reset email.');
    }
  }

  String _friendlyError(String raw) {
    if (raw.contains('user-not-found'))   return 'No account with this email.';
    if (raw.contains('wrong-password'))   return 'Incorrect password.';
    if (raw.contains('email-already'))    return 'Account already exists. Sign in instead.';
    if (raw.contains('invalid-email'))    return 'Invalid email address.';
    if (raw.contains('weak-password'))    return 'Password is too weak.';
    if (raw.contains('network-request'))  return 'No internet connection.';
    return 'Something went wrong. Try again.';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Logo ──────────────────────────────────────────────────
              Row(children: [
                Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(
                    color: PaisaColors.primary,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.currency_rupee, color: Colors.white, size: 26),
                ),
                const SizedBox(width: 12),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Paisa', style: Theme.of(context).textTheme.headlineMedium),
                  Text('Free payment manager',
                    style: Theme.of(context).textTheme.bodySmall),
                ]),
              ]),
              const SizedBox(height: 36),

              // ── Tab selector ───────────────────────────────────────────
              Container(
                decoration: BoxDecoration(
                  color: PaisaColors.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.all(4),
                child: Row(children: [
                  _Tab(label: 'Sign in', active: _tab == 'signin',
                      onTap: () => setState(() { _tab = 'signin'; _error = null; })),
                  _Tab(label: 'Create account', active: _tab == 'signup',
                      onTap: () => setState(() { _tab = 'signup'; _error = null; })),
                ]),
              ),
              const SizedBox(height: 28),

              // ── Google button (always shown) ───────────────────────────
              _GoogleButton(loading: _loading, onTap: _googleSignIn),
              const SizedBox(height: 20),

              // ── Divider ────────────────────────────────────────────────
              Row(children: [
                const Expanded(child: Divider(color: PaisaColors.border)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text('or use email',
                    style: Theme.of(context).textTheme.bodySmall),
                ),
                const Expanded(child: Divider(color: PaisaColors.border)),
              ]),
              const SizedBox(height: 20),

              // ── Name field (signup only) ───────────────────────────────
              if (_tab == 'signup') ...[
                _Field(controller: _nameCtrl, hint: 'Your full name',
                    icon: Icons.person_outline),
                const SizedBox(height: 12),
              ],

              // ── Email ──────────────────────────────────────────────────
              _Field(controller: _emailCtrl, hint: 'Email address',
                  icon: Icons.mail_outline,
                  keyboardType: TextInputType.emailAddress),
              const SizedBox(height: 12),

              // ── Password ───────────────────────────────────────────────
              TextField(
                controller: _passCtrl,
                obscureText: _obscurePass,
                style: const TextStyle(color: PaisaColors.textPrimary),
                decoration: InputDecoration(
                  hintText: _tab == 'signup' ? 'Create password (min 6 chars)' : 'Password',
                  prefixIcon: const Icon(Icons.lock_outline, color: PaisaColors.textMuted, size: 20),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePass ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      color: PaisaColors.textMuted, size: 20),
                    onPressed: () => setState(() => _obscurePass = !_obscurePass),
                  ),
                ),
              ),

              // ── Confirm password (signup only) ─────────────────────────
              if (_tab == 'signup') ...[
                const SizedBox(height: 12),
                _Field(controller: _confirmCtrl, hint: 'Confirm password',
                    icon: Icons.lock_outline, obscure: true),
              ],

              // ── Forgot password (signin only) ──────────────────────────
              if (_tab == 'signin') ...[
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _forgotPassword,
                    child: const Text('Forgot password?',
                      style: TextStyle(color: PaisaColors.primary, fontSize: 12)),
                  ),
                ),
              ] else
                const SizedBox(height: 16),

              // ── Error message ──────────────────────────────────────────
              if (_error != null) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: PaisaColors.debit.withAlpha(25),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: PaisaColors.debit.withAlpha(60)),
                  ),
                  child: Row(children: [
                    const Icon(Icons.error_outline, color: PaisaColors.debit, size: 16),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_error!,
                      style: const TextStyle(color: PaisaColors.debit, fontSize: 12))),
                  ]),
                ),
                const SizedBox(height: 12),
              ],

              // ── Submit button ──────────────────────────────────────────
              ElevatedButton(
                onPressed: _loading ? null
                    : (_tab == 'signin' ? _emailSignIn : _emailSignUp),
                child: _loading
                    ? const SizedBox(height: 20, width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(_tab == 'signin' ? 'Sign in' : 'Create account'),
              ),

              const SizedBox(height: 32),

              // ── Privacy note ───────────────────────────────────────────
              Center(
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.shield_outlined, size: 13, color: PaisaColors.credit),
                  const SizedBox(width: 6),
                  Text('Free forever · No ads · 100% private',
                    style: Theme.of(context).textTheme.bodySmall),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Reusable tab pill ──────────────────────────────────────────────────────────
class _Tab extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _Tab({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? PaisaColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color:      active ? Colors.white : PaisaColors.textMuted,
              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
              fontSize:   13,
            )),
        ),
      ),
    );
  }
}

// ── Google Sign-In button ──────────────────────────────────────────────────────
class _GoogleButton extends StatelessWidget {
  final bool loading;
  final VoidCallback onTap;
  const _GoogleButton({required this.loading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: loading ? null : onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: PaisaColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: PaisaColors.border),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          // Google 'G' logo drawn with coloured text
          const Text('G',
            style: TextStyle(
              fontSize: 20, fontWeight: FontWeight.w700,
              color: Color(0xFF4285F4),
            )),
          const SizedBox(width: 10),
          Text('Continue with Google',
            style: Theme.of(context).textTheme.titleMedium),
        ]),
      ),
    );
  }
}

// ── Generic input field ────────────────────────────────────────────────────────
class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final TextInputType? keyboardType;
  final bool obscure;
  const _Field({
    required this.controller,
    required this.hint,
    required this.icon,
    this.keyboardType,
    this.obscure = false,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      style: const TextStyle(color: PaisaColors.textPrimary),
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, color: PaisaColors.textMuted, size: 20),
      ),
    );
  }
}
