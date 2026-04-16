import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../supabase_config.dart';
import '../theme.dart';
import 'dashboard_screen.dart';

class CompleteProfileScreen extends StatefulWidget {
  const CompleteProfileScreen({super.key});

  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _studentIdController = TextEditingController();
  final TextEditingController _courseController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  bool _isLoading = false;
  bool _emailReadOnly = false;
  int _selectedYearLevel = 1;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _studentIdController.dispose();
    _courseController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    final user = SupabaseConfig.client.auth.currentUser;
    if (user == null) return;

    if (user.email != null && user.email!.isNotEmpty) {
      _emailController.text = user.email!;
      _emailReadOnly = true;
    }

    final student = await AuthService.fetchStudent(user.id);
    if (student != null) {
      _fullNameController.text = student['full_name'] ?? '';
      _studentIdController.text = student['student_id'] ?? '';
      _courseController.text = student['course'] ?? '';
      _selectedYearLevel = student['year_level'] ?? 1;
      if (_emailController.text.isEmpty) {
        _emailController.text = student['email'] ?? '';
      }
    }

    if (mounted) setState(() {});
  }

  Future<void> _submit() async {
    final studentId = _studentIdController.text.trim();
    final course = _courseController.text.trim();
    final email = _emailController.text.trim();

    if (_fullNameController.text.trim().isEmpty ||
        studentId.isEmpty ||
        course.isEmpty ||
        email.isEmpty) {
      _showSnackBar('Please fill in all required fields.', isError: true);
      return;
    }

    if (!AuthService.validateEmail(email)) {
      _showSnackBar('Please use a valid email address.', isError: true);
      return;
    }

    setState(() => _isLoading = true);
    final result = await AuthService.completeGoogleRegistration(
      fullName: _fullNameController.text.trim(),
      studentId: studentId,
      course: course,
      yearLevel: _selectedYearLevel,
      email: email,
      role: 'user', // Google registration is for students
    );
    setState(() => _isLoading = false);

    if (!mounted) return;
    if (!result.success) {
      _showSnackBar(result.message, isError: true);
      return;
    }

    _showSnackBar(result.message);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const DashboardScreen()),
    );
  }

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
      appBar: AppBar(
        title: const Text('Complete Your Profile'),
        backgroundColor: kPrimaryColor,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Container(
            width: 480,
            margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(color: Colors.black26, blurRadius: 14),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Complete Registration',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: kPrimaryColor,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Finish your student profile before using the dashboard.',
                  style: TextStyle(color: kTextSecondary),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _emailController,
                  readOnly: _emailReadOnly,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email address',
                    prefixIcon: Icon(Icons.email_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _fullNameController,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    prefixIcon: Icon(Icons.person_outline),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _studentIdController,
                  decoration: const InputDecoration(
                    labelText: 'Student ID number',
                    prefixIcon: Icon(Icons.badge_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _courseController,
                  decoration: const InputDecoration(
                    labelText: 'Course',
                    prefixIcon: Icon(Icons.school_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  value: _selectedYearLevel,
                  decoration: const InputDecoration(
                    labelText: 'Year Level',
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
                const SizedBox(height: 24),
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: kPrimaryColor,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(double.infinity, 54),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text('Save Profile'),
                        ),
                      ),
                const SizedBox(height: 16),
                const Text(
                  'Your student profile is required before you can access the student dashboard.',
                  style: TextStyle(color: kTextSecondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
