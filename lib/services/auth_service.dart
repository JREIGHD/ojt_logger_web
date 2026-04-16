import 'package:supabase_flutter/supabase_flutter.dart';
import '../supabase_config.dart';

enum RegistrationStatus {
  notLoggedIn,
  loggedInMissingProfile,
  loggedInMissingStudent,
  loggedInIncompleteStudentProfile,
  fullyRegistered,
}

class AuthResult {
  final bool success;
  final String message;

  AuthResult({required this.success, required this.message});

  factory AuthResult.success([String message = 'Success']) =>
      AuthResult(success: true, message: message);
  factory AuthResult.failure(String message) =>
      AuthResult(success: false, message: message);
}

class AuthService {
  static final SupabaseClient _client = SupabaseConfig.client;
  static final RegExp _emailRegex = RegExp(r'.*@.*\.com$');

  static bool validateEmail(String email) => _emailRegex.hasMatch(email.trim());

  static bool validateStudentId(String studentId) =>
      studentId.trim().isNotEmpty;

  static bool validateYearLevel(String yearLevel) {
    final parsed = int.tryParse(yearLevel);
    return parsed != null && parsed > 0;
  }

  static Future<AuthResult> signInWithEmailPassword(
    String email,
    String password,
  ) async {
    try {
      await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      return AuthResult.success('Signed in successfully');
    } on AuthException catch (error) {
      return AuthResult.failure(error.message);
    } catch (error) {
      return AuthResult.failure('Unable to sign in. Please try again.');
    }
  }

  static Future<AuthResult> signUpWithEmailPassword({
    required String fullName,
    required String email,
    required String password,
    required String confirmPassword,
    required String studentId,
    required String course,
    required int yearLevel,
    String role = 'user',
  }) async {
    if (fullName.trim().isEmpty) {
      return AuthResult.failure('Full name is required.');
    }
    if (!validateEmail(email)) {
      return AuthResult.failure('Please enter a valid email address.');
    }
    if (password.trim().isEmpty) {
      return AuthResult.failure('Password is required.');
    }
    if (password != confirmPassword) {
      return AuthResult.failure('Passwords do not match.');
    }

    // Only validate student fields if role is 'user'
    if (role == 'user') {
      if (!validateStudentId(studentId)) {
        return AuthResult.failure('Student ID number is required.');
      }
      if (course.trim().isEmpty) {
        return AuthResult.failure('Course is required.');
      }
      if (yearLevel <= 0) {
        return AuthResult.failure('Please enter a valid year level.');
      }

      final duplicateError = await _checkStudentDuplicates(
        email: email.trim(),
        studentId: studentId.trim(),
      );
      if (duplicateError != null) {
        return AuthResult.failure(duplicateError);
      }
    }

    try {
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
      );
      final user = response.user ?? _client.auth.currentUser;
      if (user == null) {
        return AuthResult.failure(
          'Account created, but we could not sign you in automatically. Please try signing in.',
        );
      }

      final profileSaved = await _createOrUpdateProfile(user, role: role);
      
      // Verify profile was created
      final profileCheck = await fetchProfile(user.id);
      if (profileCheck == null) {
        print('Profile creation failed - profile not found after creation');
        return AuthResult.failure(
          'Account created, but we could not create user profile. Please contact support.',
        );
      }
      
      // Small delay to ensure profile is committed
      await Future.delayed(const Duration(milliseconds: 200));
      
      // Only create student record for users, not admins
      bool studentSaved = true;
      if (role == 'user') {
        studentSaved = await _createOrUpdateStudent(
          userId: user.id,
          fullName: fullName.trim(),
          studentId: studentId.trim(),
          email: email.trim(),
          course: course.trim(),
          yearLevel: yearLevel,
        );
      }

      if (!profileSaved) {
        return AuthResult.failure(
          'Account created, but we could not create user profile. Please contact support.',
        );
      }
      if (role == 'user' && !studentSaved) {
        return AuthResult.failure(
          'Account created, but we could not create student profile. Please contact support.',
        );
      }

      return AuthResult.success('Account created successfully.');
    } on AuthException catch (error) {
      return AuthResult.failure(error.message);
    } catch (error) {
      return AuthResult.failure('Unable to create account. Please try again.');
    }
  }

  static Future<AuthResult> signInWithGoogle() async {
    try {
      await _client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: null,
      );
      return AuthResult.success('Google sign-in started.');
    } on AuthException catch (error) {
      return AuthResult.failure(error.message);
    } catch (error) {
      return AuthResult.failure('Google sign-in failed. Please try again.');
    }
  }

  static Future<void> signOut() async {
    await _client.auth.signOut();
  }

  static Future<RegistrationStatus> checkUserRegistrationStatus() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return RegistrationStatus.notLoggedIn;
    }

    final profile = await fetchProfile(user.id);
    if (profile == null) {
      return RegistrationStatus.loggedInMissingProfile;
    }

    final role = profile['role']?.toString().trim().toLowerCase();
    if (role == 'admin') {
      return RegistrationStatus.fullyRegistered;
    }

    final student = await fetchStudent(user.id);
    if (student == null) {
      return RegistrationStatus.loggedInMissingStudent;
    }

    if (!_isStudentProfileComplete(student)) {
      return RegistrationStatus.loggedInIncompleteStudentProfile;
    }

    return RegistrationStatus.fullyRegistered;
  }

  static Future<Map<String, dynamic>?> fetchProfile(String userId) async {
    try {
      return await _client
          .from('profiles')
          .select('id, email, role')
          .eq('id', userId)
          .maybeSingle();
    } catch (_) {
      return null;
    }
  }

  static Future<Map<String, dynamic>?> fetchStudent(String userId) async {
    try {
      return await _client
          .from('students')
          .select('id, student_id, full_name, email, course, year_level')
          .eq('id', userId)
          .maybeSingle();
    } catch (_) {
      return null;
    }
  }

  static Future<String> getUserRole(User user) async {
    final profile = await fetchProfile(user.id);
    if (profile == null) {
      return 'user';
    }
    final role = profile['role']?.toString().trim().toLowerCase();
    return (role == 'admin') ? 'admin' : 'user';
  }

  static Future<AuthResult> completeGoogleRegistration({
    required String fullName,
    required String studentId,
    required String course,
    required int yearLevel,
    required String email,
    String role = 'user',
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return AuthResult.failure(
        'No logged-in user found. Please sign in again.',
      );
    }

    if (fullName.trim().isEmpty) {
      return AuthResult.failure('Full name is required.');
    }
    if (!validateEmail(email)) {
      return AuthResult.failure('Please enter a valid email address.');
    }

    // Only validate student fields if role is 'user'
    if (role == 'user') {
      if (!validateStudentId(studentId)) {
        return AuthResult.failure('Student ID number is required.');
      }
      if (course.trim().isEmpty) {
        return AuthResult.failure('Course is required.');
      }
      if (yearLevel <= 0) {
        return AuthResult.failure('Please enter a valid year level.');
      }

      final duplicateError = await _checkStudentDuplicates(
        email: email.trim(),
        studentId: studentId.trim(),
        currentUserId: user.id,
      );
      if (duplicateError != null) {
        return AuthResult.failure(duplicateError);
      }
    }

    final profileSaved = await _createOrUpdateProfile(user, role: role);
    
    // Verify profile was created
    final profileCheck = await fetchProfile(user.id);
    if (profileCheck == null) {
      print('Profile creation failed in Google registration - profile not found after creation');
      return AuthResult.failure(
        'Unable to save registration data. Please try again.',
      );
    }

    // Only create student record for users, not admins
    bool studentSaved = true;
    if (role == 'user') {
      studentSaved = await _createOrUpdateStudent(
        userId: user.id,
        fullName: fullName.trim(),
        studentId: studentId.trim(),
        email: email.trim(),
        course: course.trim(),
        yearLevel: yearLevel,
      );
    }

    if (!profileSaved) {
      return AuthResult.failure(
        'Unable to save registration data. Please try again.',
      );
    }
    if (role == 'user' && !studentSaved) {
      return AuthResult.failure(
        'Unable to save student profile data. Please try again.',
      );
    }

    return AuthResult.success('Profile completed successfully.');
  }

  static Future<String?> _checkStudentDuplicates({
    required String email,
    required String studentId,
    String? currentUserId,
  }) async {
    try {
      final existingEmail = await _client
          .from('students')
          .select('id')
          .eq('email', email)
          .maybeSingle();
      if (existingEmail != null && existingEmail['id'] != currentUserId) {
        return 'A student account already exists with that email address.';
      }

      final existingStudentId = await _client
          .from('students')
          .select('id')
          .eq('student_id', studentId)
          .maybeSingle();
      if (existingStudentId != null &&
          existingStudentId['id'] != currentUserId) {
        return 'This student ID number is already registered.';
      }
    } catch (_) {
      // Continue with sign-up or registration; Supabase will report if there is an actual conflict.
    }
    return null;
  }

  static Future<bool> _createOrUpdateProfile(User user, {String role = 'user'}) async {
    try {
      final existing = await fetchProfile(user.id);
      if (existing == null) {
        await _client.from('profiles').insert({
          'id': user.id,
          'email': user.email,
          'role': role,
        });
      } else {
        final updateData = <String, dynamic>{};
        if (user.email != null && existing['email'] != user.email) {
          updateData['email'] = user.email;
        }
        if (existing['role'] != role) {
          updateData['role'] = role;
        }
        if (updateData.isNotEmpty) {
          await _client.from('profiles').update(updateData).eq('id', user.id);
        }
      }
      return true;
    } catch (error) {
      print('Profile save error: $error');
      print('Profile data: userId=${user.id}, email=${user.email}, role=$role');
      return false;
    }
  }

  static Future<bool> _createOrUpdateStudent({
    required String userId,
    required String fullName,
    required String studentId,
    required String email,
    required String course,
    required int yearLevel,
  }) async {
    try {
      final existing = await fetchStudent(userId);
      if (existing == null) {
        await _client.from('students').insert({
          'id': userId,
          'student_id': studentId,
          'full_name': fullName,
          'email': email,
          'course': course,
          'year_level': yearLevel,
        });
      } else {
        await _client
            .from('students')
            .update({
              'student_id': studentId,
              'full_name': fullName,
              'email': email,
              'course': course,
              'year_level': yearLevel,
            })
            .eq('id', userId);
      }
      return true;
    } catch (error) {
      print('Student save error: $error');
      print('Student data: userId=$userId, studentId=$studentId, fullName=$fullName, email=$email, course=$course, yearLevel=$yearLevel');
      print('Error type: ${error.runtimeType}');
      print('Error details: ${error.toString()}');
      return false;
    }
  }

  static bool _isStudentProfileComplete(Map<String, dynamic> student) {
    return student['full_name'] != null &&
        student['full_name'].toString().trim().isNotEmpty &&
        student['student_id'] != null &&
        student['student_id'].toString().trim().isNotEmpty &&
        student['email'] != null &&
        student['email'].toString().trim().isNotEmpty &&
        student['course'] != null &&
        student['course'].toString().trim().isNotEmpty &&
        student['year_level'] != null;
  }
}
