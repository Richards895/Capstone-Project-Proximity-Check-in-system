import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'api.dart';
import 'proxicheck_theme.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key, required this.api});

  final Api api;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final fullNameCtrl = TextEditingController();
  final usernameCtrl = TextEditingController();
  final idNumberCtrl = TextEditingController();
  final passCtrl = TextEditingController();

  final String role = 'user';
  bool loading = false;
  String msg = '';
  bool _obscure = true;

  Future<void> _doRegister() async {
    final fullName = fullNameCtrl.text.trim();
    final username = usernameCtrl.text.trim().toLowerCase();
    final pw = passCtrl.text;

    if (fullName.isEmpty || username.isEmpty || pw.isEmpty) {
      setState(() {
        msg = 'Full name, username, and password are required.';
      });
      return;
    }

    if (pw.length < 8) {
      setState(() {
        msg = 'Password must be at least 8 characters.';
      });
      return;
    }

    setState(() {
      loading = true;
      msg = '';
    });

    try {
      await widget.api.register(
        fullName: fullName,
        username: username,
        password: pw,
        role: role,
        idNumber:
            idNumberCtrl.text.trim().isNotEmpty ? idNumberCtrl.text.trim() : null,
      );

      if (!mounted) return;

      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        msg = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  @override
  void dispose() {
    fullNameCtrl.dispose();
    usernameCtrl.dispose();
    idNumberCtrl.dispose();
    passCtrl.dispose();
    super.dispose();
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: GoogleFonts.spaceMono(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: ProxiColors.textSecondary,
          letterSpacing: 1,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Account'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: ProxiColors.bgCard,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: ProxiColors.borderDefault),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label('FULL NAME'),
              TextField(
                controller: fullNameCtrl,
                enabled: !loading,
                style: GoogleFonts.outfit(color: ProxiColors.textPrimary),
                decoration: const InputDecoration(
                  hintText: 'e.g. Javier Richards',
                  prefixIcon: Icon(Icons.person_outline, size: 20),
                ),
              ),
              const SizedBox(height: 18),

              _label('USERNAME'),
              TextField(
                controller: usernameCtrl,
                enabled: !loading,
                style: GoogleFonts.outfit(color: ProxiColors.textPrimary),
                decoration: const InputDecoration(
                  hintText: 'e.g. jrichards',
                  prefixIcon: Icon(Icons.alternate_email, size: 20),
                ),
              ),
              const SizedBox(height: 18),

              _label('ID NUMBER (OPTIONAL)'),
              TextField(
                controller: idNumberCtrl,
                enabled: !loading,
                style: GoogleFonts.outfit(color: ProxiColors.textPrimary),
                decoration: const InputDecoration(
                  hintText: 'e.g. EMP001, STU001, or national/company ID',
                  prefixIcon: Icon(Icons.badge_outlined, size: 20),
                ),
              ),
              const SizedBox(height: 18),

              _label('ACCOUNT TYPE'),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                decoration: BoxDecoration(
                  color: ProxiColors.bgInput,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: ProxiColors.borderInput),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.person_outline,
                      size: 20,
                      color: ProxiColors.textMuted,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'User',
                        style: GoogleFonts.outfit(
                          color: ProxiColors.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              Text(
                'Supervisor and administrator accounts must be created from the admin website.',
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  color: ProxiColors.textMuted,
                ),
              ),
              const SizedBox(height: 18),

              _label('PASSWORD'),
              TextField(
                controller: passCtrl,
                enabled: !loading,
                obscureText: _obscure,
                style: GoogleFonts.outfit(color: ProxiColors.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Minimum 8 characters',
                  prefixIcon: const Icon(Icons.lock_outline, size: 20),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 20,
                    ),
                    onPressed: () {
                      setState(() => _obscure = !_obscure);
                    },
                  ),
                ),
                onSubmitted: (_) {
                  if (!loading) _doRegister();
                },
              ),
              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: loading ? null : _doRegister,
                  child: loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          'Create Account',
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                ),
              ),

              if (msg.isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: ProxiColors.accentRedSoft,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: ProxiColors.accentRed.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 18,
                        color: ProxiColors.accentRed,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          msg,
                          style: GoogleFonts.outfit(
                            color: ProxiColors.accentRed,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}