import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ums_app/core/app_theme.dart';
import 'package:ums_app/viewmodels/auth_viewmodel.dart';
import 'package:ums_app/views/admin/admin_home_screen.dart';
import 'package:ums_app/views/head/head_home_screen.dart';
import 'package:ums_app/views/lecturer/lecturer_home_screen.dart';
import 'package:ums_app/views/student/student_home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _hidePassword = true;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Widget _homeForRole(String role) {
    switch (role) {
      case 'admin':
        return const AdminHomeScreen();
      case 'lecturer':
        return const LecturerHomeScreen();
      case 'student':
        return const StudentHomeScreen();
      case 'head':
        return const HeadHomeScreen();
      default:
        return const LoginScreen();
    }
  }

  Future<void> _submit() async {
    // 1. Check the input fields
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthViewModel>();
    final success = await auth.login(
      _usernameController.text,
      _passwordController.text,
    );

    if (!mounted) return;

    if (success) {
      // 2. Show success message and open the home screen for the role
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Welcome, ${auth.user!.name}'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => _homeForRole(auth.user!.role)),
      );
    } else {
      // 3. Show error message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.errorMessage ?? 'Login failed'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  // ---------- Background shapes ----------

  Widget _ring(double size, Color color, double thickness) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: thickness),
      ),
    );
  }

  Widget _bar(double width, double height, List<Color> colors) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(width / 2),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ),
      ),
    );
  }

  List<Widget> _decorations() {
    return [
      Positioned(
        top: -90,
        left: -90,
        child: _ring(280, AppColors.primary.withValues(alpha: 0.45), 30),
      ),
      Positioned(
        bottom: -120,
        right: -70,
        child: _ring(340, AppColors.accent.withValues(alpha: 0.22), 38),
      ),
      Positioned(
        top: -60,
        right: 90,
        child: Transform.rotate(
          angle: 0.7,
          child: _bar(110, 420, [
            AppColors.accent.withValues(alpha: 0.35),
            AppColors.primary.withValues(alpha: 0.05),
          ]),
        ),
      ),
      Positioned(
        top: 0,
        left: 140,
        child: _bar(6, 130, [
          AppColors.accent.withValues(alpha: 0.35),
          AppColors.accent.withValues(alpha: 0.0),
        ]),
      ),
      Positioned(
        top: 0,
        left: 170,
        child: _bar(6, 170, [
          AppColors.accent.withValues(alpha: 0.35),
          AppColors.accent.withValues(alpha: 0.0),
        ]),
      ),
      Positioned(
        bottom: 60,
        left: 40,
        child: Transform.rotate(
          angle: -0.5,
          child: _bar(70, 260, [
            AppColors.primary.withValues(alpha: 0.35),
            AppColors.primary.withValues(alpha: 0.0),
          ]),
        ),
      ),
    ];
  }

  // ---------- Page parts ----------

  // School logo only (no circle). Change 120 to make it bigger or smaller.
  // Falls back to an icon if the logo file is missing.
  Widget _logo() {
    return Image.asset(
      'assets/images/logo.png',
      width: 170,
      height: 170,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) => const SizedBox(
        width: 170,
        height: 170,
        child: Icon(
          Icons.school_rounded,
          size: 85,
          color: AppColors.mint,
        ),
      ),
    );
  }

  Widget _welcomeText({required bool compact}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          compact ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        _logo(),
        SizedBox(height: compact ? 20 : 40),
        Text(
          'Welcome!',
          style: TextStyle(
            fontSize: compact ? 36 : 64,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 16),
        Container(width: 80, height: 3, color: AppColors.accent),
        const SizedBox(height: 16),
        Text(
          'University Management System',
          textAlign: compact ? TextAlign.center : TextAlign.start,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AppColors.mint,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Manage students, lecturers, courses, attendance and grades in one place.',
          textAlign: compact ? TextAlign.center : TextAlign.start,
          style: TextStyle(
            fontSize: 15,
            height: 1.5,
            color: Colors.white.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }

  InputDecoration _fieldDecoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    OutlineInputBorder border(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(30),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    const errorColor = Color(0xFFFFB4AB);

    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.45)),
      prefixIcon: Icon(icon),
      prefixIconColor: AppColors.accent,
      suffixIcon: suffix,
      suffixIconColor: Colors.white70,
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.10),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      border: border(Colors.transparent),
      enabledBorder: border(Colors.white.withValues(alpha: 0.12)),
      disabledBorder: border(Colors.white.withValues(alpha: 0.12)),
      focusedBorder: border(AppColors.accent, 1.5),
      errorBorder: border(errorColor),
      focusedErrorBorder: border(errorColor, 1.5),
      errorStyle: const TextStyle(color: errorColor),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 6, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
    );
  }

  Widget _loginButton(bool isLoading) {
    return Container(
      height: 52,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          colors: [AppColors.accent, AppColors.mint],
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: isLoading ? null : _submit,
          child: Center(
            child: isLoading
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppColors.darkest,
                    ),
                  )
                : const Text(
                    'Login',
                    style: TextStyle(
                      color: AppColors.darkest,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _glassCard(bool isLoading) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
          ),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Sign in',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Center(
                  child: Container(
                    width: 48,
                    height: 3,
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                _label('Username'),
                TextFormField(
                  controller: _usernameController,
                  enabled: !isLoading,
                  style: const TextStyle(color: Colors.white),
                  cursorColor: AppColors.accent,
                  textInputAction: TextInputAction.next,
                  decoration: _fieldDecoration(
                    hint: 'Enter your username',
                    icon: Icons.person_outline,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your username';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                _label('Password'),
                TextFormField(
                  controller: _passwordController,
                  enabled: !isLoading,
                  obscureText: _hidePassword,
                  style: const TextStyle(color: Colors.white),
                  cursorColor: AppColors.accent,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: _fieldDecoration(
                    hint: 'Enter your password',
                    icon: Icons.lock_outline,
                    suffix: IconButton(
                      icon: Icon(
                        _hidePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                      onPressed: () =>
                          setState(() => _hidePassword = !_hidePassword),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your password';
                    }
                    if (value.length < 6) {
                      return 'Password must be at least 6 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 28),
                _loginButton(isLoading),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<AuthViewModel>().isLoading;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.darkest, AppColors.dark, AppColors.deep],
          ),
        ),
        child: Stack(
          children: [
            ..._decorations(),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 800;

                  return Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: isWide
                          ? ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 1000),
                              child: Row(
                                children: [
                                  Expanded(child: _welcomeText(compact: false)),
                                  const SizedBox(width: 48),
                                  SizedBox(
                                    width: 400,
                                    child: _glassCard(isLoading),
                                  ),
                                ],
                              ),
                            )
                          : ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 420),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _welcomeText(compact: true),
                                  const SizedBox(height: 32),
                                  _glassCard(isLoading),
                                ],
                              ),
                            ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}