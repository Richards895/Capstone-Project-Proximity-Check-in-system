import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'api.dart';
import 'proxicheck_theme.dart';
import 'register_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.api});
  final Api api;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage>
    with SingleTickerProviderStateMixin {
  final usernameCtrl = TextEditingController();
  final passCtrl = TextEditingController();
  bool loading = false;
  String msg = '';
  bool _obscure = true;

  late final AnimationController _bgAnim;

  @override
  void initState() {
    super.initState();
    _bgAnim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
  }

  @override
  void dispose() {
    _bgAnim.dispose();
    usernameCtrl.dispose();
    passCtrl.dispose();
    super.dispose();
  }

  Future<void> _doLogin() async {
    final username = usernameCtrl.text.trim().toLowerCase();
    final pw = passCtrl.text;
    if (username.isEmpty || pw.isEmpty) {
      setState(() => msg = 'Username and password are required.');
      return;
    }

    setState(() {
      loading = true;
      msg = '';
    });

    try {
      await widget.api.login(username: username, password: pw);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => msg = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _openRegister() async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => RegisterPage(api: widget.api)),
    );
    if (!mounted) return;
    if (ok == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account created! Please sign in.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Animated gradient background orbs
          AnimatedBuilder(
            animation: _bgAnim,
            builder: (_, _) {
              final t = _bgAnim.value * 2 * math.pi;
              return CustomPaint(
                painter: _OrbPainter(t),
                size: Size.infinite,
              );
            },
          ),

          // Content
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ── Logo / brand ───────────────
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            ProxiColors.accentBlue.withValues(alpha: 0.2),
                            ProxiColors.accentViolet.withValues(alpha: 0.15),
                          ],
                        ),
                        border: Border.all(
                          color: ProxiColors.accentBlue.withValues(alpha: 0.2),
                        ),
                      ),
                      child: const Icon(
                        Icons.sensors,
                        size: 36,
                        color: ProxiColors.accentBlue,
                      ),
                    ),
                    const SizedBox(height: 20),
                    ShaderMask(
                      shaderCallback: (bounds) => const LinearGradient(
                        colors: [
                          ProxiColors.accentBlue,
                          ProxiColors.accentViolet,
                        ],
                      ).createShader(bounds),
                      child: Text(
                        'ProxiCheck',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 36,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'BLE PROXIMITY CHECK-IN',
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 10,
                        color: ProxiColors.textMuted,
                        letterSpacing: 3,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 36),

                    // ── Card ──────────────────────
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: ProxiColors.bgCard.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(20),
                        border:
                            Border.all(color: ProxiColors.borderDefault),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.4),
                            blurRadius: 40,
                            offset: const Offset(0, 16),
                          ),
                          BoxShadow(
                            color: ProxiColors.accentBlue
                                .withValues(alpha: 0.05),
                            blurRadius: 60,
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Welcome back',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: ProxiColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Sign in to your account',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 14,
                              color: ProxiColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 28),

                          // Username
                          _FieldLabel('USERNAME'),
                          const SizedBox(height: 8),
                          TextField(
                            controller: usernameCtrl,
                            enabled: !loading,
                            textInputAction: TextInputAction.next,
                            style: GoogleFonts.plusJakartaSans(
                              color: ProxiColors.textPrimary,
                            ),
                            decoration: const InputDecoration(
                              hintText: 'Enter your username',
                              prefixIcon:
                                  Icon(Icons.person_outline, size: 20),
                            ),
                          ),

                          const SizedBox(height: 20),

                          // Password
                          _FieldLabel('PASSWORD'),
                          const SizedBox(height: 8),
                          TextField(
                            controller: passCtrl,
                            enabled: !loading,
                            obscureText: _obscure,
                            style: GoogleFonts.plusJakartaSans(
                              color: ProxiColors.textPrimary,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Enter your password',
                              prefixIcon:
                                  const Icon(Icons.lock_outline, size: 20),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscure
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  size: 20,
                                ),
                                onPressed: () =>
                                    setState(() => _obscure = !_obscure),
                              ),
                            ),
                            onSubmitted: (_) {
                              if (!loading) _doLogin();
                            },
                          ),

                          const SizedBox(height: 28),

                          // Sign in button
                          ProxiGradientButton(
                            onPressed: loading ? null : _doLogin,
                            label: 'Sign In',
                            icon: Icons.arrow_forward_rounded,
                            isLoading: loading,
                          ),

                          const SizedBox(height: 20),

                          // Register link
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                "Don't have an account? ",
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13,
                                  color: ProxiColors.textMuted,
                                ),
                              ),
                              GestureDetector(
                                onTap: loading ? null : _openRegister,
                                child: Text(
                                  'Create one',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: ProxiColors.accentBlue,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          // Error
                          AnimatedSize(
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeOut,
                            child: msg.isEmpty
                                ? const SizedBox.shrink()
                                : Padding(
                                    padding: const EdgeInsets.only(top: 18),
                                    child: Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: ProxiColors.accentRedSoft,
                                        borderRadius:
                                            BorderRadius.circular(12),
                                        border: Border.all(
                                          color: ProxiColors.accentRed
                                              .withValues(alpha: 0.25),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.error_outline,
                                            size: 18,
                                            color: ProxiColors.accentRed,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Text(
                                              msg,
                                              style: GoogleFonts
                                                  .plusJakartaSans(
                                                color:
                                                    ProxiColors.accentRed,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────────

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: GoogleFonts.jetBrainsMono(
        fontSize: 10,
        fontWeight: FontWeight.w700,
        color: ProxiColors.textSecondary,
        letterSpacing: 1.5,
      ),
    );
  }
}

/// Draws slow-moving gradient orbs in the background.
class _OrbPainter extends CustomPainter {
  final double t;
  _OrbPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    // Dark base
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = ProxiColors.bgBase,
    );

    final cx = size.width / 2;
    final cy = size.height / 2;

    // Blue orb — top right
    _drawOrb(
      canvas,
      Offset(cx + 100 * math.cos(t * 0.3), cy - 180 + 30 * math.sin(t * 0.5)),
      180,
      ProxiColors.accentBlue.withValues(alpha: 0.08),
    );

    // Violet orb — bottom left
    _drawOrb(
      canvas,
      Offset(
          cx - 120 + 50 * math.sin(t * 0.4), cy + 160 + 40 * math.cos(t * 0.3)),
      200,
      ProxiColors.accentViolet.withValues(alpha: 0.06),
    );

    // Small emerald orb — center
    _drawOrb(
      canvas,
      Offset(cx + 60 * math.sin(t * 0.6), cy + 50 * math.cos(t * 0.4)),
      100,
      ProxiColors.accentEmerald.withValues(alpha: 0.04),
    );
  }

  void _drawOrb(Canvas canvas, Offset center, double radius, Color color) {
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color, color.withValues(alpha: 0)],
      ).createShader(
        Rect.fromCircle(center: center, radius: radius),
      );
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant _OrbPainter old) => true;
}