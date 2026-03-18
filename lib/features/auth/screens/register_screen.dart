import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:animate_do/animate_do.dart';
import '../providers/auth_provider.dart';
import '../../../core/app_colors.dart';
import '../../../widgets/neon_button.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> with SingleTickerProviderStateMixin {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;

  late AnimationController _orbController;

  @override
  void initState() {
    super.initState();
    _orbController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 15),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _orbController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirm = _confirmController.text;

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      _snack('Please fill all fields', isError: true);
      return;
    }

    if (password != confirm) {
      _snack('Passwords do not match', isError: true);
      return;
    }

    setState(() => _isLoading = true);
    final auth = context.read<AuthProvider>();
    final result = await auth.register(name, email, password);

    if (!mounted) return;
    if (result['success'] == true) {
      _snack('Account created! Please sign in.');
      Navigator.of(context).pop(); // Go back to login
    } else {
      setState(() => _isLoading = false);
      _snack(result['message'] ?? 'Registration failed', isError: true);
    }
  }

  void _snack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
            color: isError ? AppColors.danger : AppColors.success,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(msg, style: GoogleFonts.inter(fontSize: 13))),
        ],
      ),
      margin: const EdgeInsets.all(16),
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.surface,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Animated background orbs
          AnimatedBuilder(
            animation: _orbController,
            builder: (_, __) => Stack(
              children: [
                _orb(
                  bottom: -150 + _orbController.value * 40,
                  left: -200 + _orbController.value * 90,
                  size: 550,
                  color: AppColors.cyan.withValues(alpha: 0.12),
                ),
                _orb(
                  top: -300 - _orbController.value * 30,
                  right: -150 + _orbController.value * 100,
                  size: 650,
                  color: AppColors.violet.withValues(alpha: 0.15),
                ),
              ],
            ),
          ),

          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 60),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  children: [
                    FadeInDown(
                      duration: const Duration(milliseconds: 600),
                      child: _buildHeader(),
                    ),
                    const SizedBox(height: 40),

                    // Registration Form
                    FadeInUp(
                      duration: const Duration(milliseconds: 800),
                      child: _buildGlassCard(),
                    ),
                    
                    const SizedBox(height: 24),
                    _buildBackToLogin(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.cyan.withValues(alpha: 0.3)),
            boxShadow: [
              BoxShadow(color: AppColors.cyan.withValues(alpha: 0.1), blurRadius: 20),
            ],
          ),
          child: const Icon(Icons.person_add_outlined, color: AppColors.cyan, size: 32),
        ),
        const SizedBox(height: 16),
        Text(
          'Join NeuroCry',
          style: GoogleFonts.inter(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            color: AppColors.textPrimary,
            letterSpacing: -1,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Create your professional account',
          style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildGlassCard() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            color: Colors.white.withValues(alpha: 0.02),
            border: Border.all(color: AppColors.borderGlass, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _input(hint: 'Full Name', icon: Icons.person_outline, controller: _nameController),
              const SizedBox(height: 16),
              _input(hint: 'Email Address', icon: Icons.email_outlined, controller: _emailController, type: TextInputType.emailAddress),
              const SizedBox(height: 16),
              _input(hint: 'Password', icon: Icons.lock_outline_rounded, controller: _passwordController, obscure: _obscurePassword, isPassword: true),
              const SizedBox(height: 16),
              _input(hint: 'Confirm Password', icon: Icons.verified_user_outlined, controller: _confirmController, obscure: _obscurePassword),
              const SizedBox(height: 32),

              NeonButton(
                label: 'CREATE ACCOUNT',
                icon: Icons.check_circle_outline_rounded,
                onPressed: _isLoading ? null : _register,
                isLoading: _isLoading,
                height: 56,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBackToLogin() {
    return GestureDetector(
      onTap: () => Navigator.pop(context),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Already have an account? ',
            style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary),
          ),
          Text(
            'Sign In',
            style: GoogleFonts.inter(
              fontSize: 13,
              color: AppColors.cyan,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _input({
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    TextInputType type = TextInputType.text,
    bool obscure = false,
    bool isPassword = false,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: type,
      obscureText: obscure,
      style: GoogleFonts.inter(color: AppColors.textPrimary, fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.inter(color: AppColors.textMuted, fontSize: 13),
        prefixIcon: Icon(icon, color: AppColors.textSecondary, size: 18),
        suffixIcon: isPassword ? IconButton(
          icon: Icon(
            _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            color: AppColors.textSecondary,
            size: 18,
          ),
          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
        ) : null,
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderGlass),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderGlass),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.cyan, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
      ),
    );
  }

  Widget _orb({double? top, double? bottom, double? left, double? right, required double size, required Color color}) {
    return Positioned(
      top: top, bottom: bottom, left: left, right: right,
      child: Container(
        width: size, height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 80, sigmaY: 80),
          child: const SizedBox.shrink(),
        ),
      ),
    );
  }
}
