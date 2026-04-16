// For kIsWeb check
import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import 'dashboard_screen.dart';

class LoginScreen extends StatefulWidget {
  final Future<void> Function()? onAuthChanged;

  const LoginScreen({super.key, this.onAuthChanged});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Controllers for the text fields
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _studentIdController = TextEditingController();
  final TextEditingController _courseController = TextEditingController();

  bool _isLoading = false;
  bool _isSignUp = false; // Toggle between Login and Sign Up mode
  int _selectedYearLevel = 1; // Default year level
  String _selectedRole = 'user'; // Default role

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _fullNameController.dispose();
    _studentIdController.dispose();
    _courseController.dispose();
    super.dispose();
  }

  // --- 1. EMAIL/PASSWORD LOGIN ---
  Future<void> _handleEmailAuth() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    setState(() => _isLoading = true);
    AuthResult result;

    if (_isSignUp) {
      final confirmPassword = _confirmPasswordController.text.trim();
      final fullName = _fullNameController.text.trim();
      final studentId = _studentIdController.text.trim();
      final course = _courseController.text.trim();

      // Validate required fields
      if (fullName.isEmpty || email.isEmpty || password.isEmpty || confirmPassword.isEmpty) {
        setState(() => _isLoading = false);
        _showSnackBar('Please fill in all required fields', isError: true);
        return;
      }

      // Validate student fields only for user role
      if (_selectedRole == 'user') {
        if (studentId.isEmpty || course.isEmpty) {
          setState(() => _isLoading = false);
          _showSnackBar('Please fill in all student fields', isError: true);
          return;
        }
      }

      result = await AuthService.signUpWithEmailPassword(
        fullName: fullName,
        email: email,
        password: password,
        confirmPassword: confirmPassword,
        studentId: _selectedRole == 'user' ? studentId : '',
        course: _selectedRole == 'user' ? course : '',
        yearLevel: _selectedRole == 'user' ? _selectedYearLevel : 1,
        role: _selectedRole,
      );
    } else {
      if (email.isEmpty || password.isEmpty) {
        setState(() => _isLoading = false);
        _showSnackBar('Please fill in all fields', isError: true);
        return;
      }
      result = await AuthService.signInWithEmailPassword(email, password);
    }

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (!result.success) {
      _showSnackBar(result.message, isError: true);
      return;
    }

    // For signup, navigate directly to dashboard since profile is complete
    if (_isSignUp) {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => DashboardScreen()),
        );
      }
    } else {
      // For login, let AuthWrapper handle routing
      widget.onAuthChanged?.call();
    }
  }

  // --- 2. GOOGLE LOGIN ---
  Future<void> _signInWithGoogle() async {
    setState(() => _isLoading = true);
    final result = await AuthService.signInWithGoogle();

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (!result.success) {
      _showSnackBar(result.message, isError: true);
      return;
    }

    _showSnackBar(
      'Google sign-in started. Please complete registration if prompted.',
    );
  }

  // Helper to show messages
  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? kDangerColor : kSuccessColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kPrimaryColor,
      body: Center(
        child: SingleChildScrollView(
          child: Container(
            width: 400,
            margin: const EdgeInsets.symmetric(horizontal: 24),
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(color: Colors.black26, blurRadius: 15),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header Icon
                const Icon(
                  Icons.admin_panel_settings,
                  size: 64,
                  color: kPrimaryColor,
                ),
                const SizedBox(height: 16),

                // Title
                Text(
                  _isSignUp
                      ? "Create Account"
                      : "Student OJT Portfolio Login",
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: kPrimaryColor,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _isSignUp
                      ? "Register to access your OJT dashboard"
                      : "Sign in to continue to your student dashboard",
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: kTextSecondary),
                ),
                const SizedBox(height: 32),

                // Email Field
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: "Email Address",
                    prefixIcon: Icon(Icons.email_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),

                if (_isSignUp) ...[
                  TextField(
                    controller: _fullNameController,
                    decoration: const InputDecoration(
                      labelText: "Full Name",
                      prefixIcon: Icon(Icons.person_outline),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _selectedRole,
                    decoration: const InputDecoration(
                      labelText: "Account Type",
                      prefixIcon: Icon(Icons.account_circle_outlined),
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem<String>(
                        value: 'user',
                        child: Text('Student'),
                      ),
                      DropdownMenuItem<String>(
                        value: 'admin',
                        child: Text('Administrator'),
                      ),
                    ],
                    onChanged: (String? newValue) {
                      if (newValue != null) {
                        setState(() => _selectedRole = newValue);
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  if (_selectedRole == 'user') ...[
                    TextField(
                      controller: _studentIdController,
                      decoration: const InputDecoration(
                        labelText: "Student ID Number",
                        prefixIcon: Icon(Icons.badge_outlined),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _courseController,
                      decoration: const InputDecoration(
                        labelText: "Course",
                        prefixIcon: Icon(Icons.school_outlined),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                      value: _selectedYearLevel,
                      decoration: const InputDecoration(
                        labelText: "Year Level",
                        prefixIcon: Icon(Icons.layers_outlined),
                        border: OutlineInputBorder(),
                      ),
                      items: [1, 2, 3, 4, 5].map((int level) {
                        return DropdownMenuItem<int>(
                          value: level,
                          child: Text('Year $level'),
                        );
                      }).toList(),
                      onChanged: (int? newValue) {
                        if (newValue != null) {
                          setState(() => _selectedYearLevel = newValue);
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                  ],
                ],

                // Password Field
                TextField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: "Password",
                    prefixIcon: Icon(Icons.lock_outline),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                if (_isSignUp)
                  TextField(
                    controller: _confirmPasswordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: "Confirm Password",
                      prefixIcon: Icon(Icons.lock_outline),
                      border: OutlineInputBorder(),
                    ),
                  ),
                if (_isSignUp) const SizedBox(height: 24),
                const SizedBox(height: 24),

                // Action Button (Login / Sign Up)
                _isLoading
                    ? const CircularProgressIndicator()
                    : ElevatedButton(
                        onPressed: _handleEmailAuth,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kPrimaryColor,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 54),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: Text(_isSignUp ? "REGISTER" : "SIGN IN"),
                      ),
                const SizedBox(height: 16),

                // Divider "or"
                Row(
                  children: [
                    Expanded(child: Divider(color: kBorderColor)),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        "or",
                        style: TextStyle(color: kTextSecondary),
                      ),
                    ),
                    Expanded(child: Divider(color: kBorderColor)),
                  ],
                ),
                const SizedBox(height: 16),

                // Google Button
                OutlinedButton.icon(
                  onPressed: _isLoading ? null : _signInWithGoogle,
                  icon: const Icon(Icons.login_outlined),
                  label: const Text("Continue with Google"),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 54),
                    side: const BorderSide(color: kPrimaryColor),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Toggle between Sign In / Sign Up
                TextButton(
                  onPressed: () => setState(() => _isSignUp = !_isSignUp),
                  child: Text(
                    _isSignUp
                        ? "Already have an account? Login"
                        : "Don't have an account? Sign Up",
                    style: const TextStyle(
                      color: kPrimaryColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
