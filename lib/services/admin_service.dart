import 'package:supabase_flutter/supabase_flutter.dart';
import '../supabase_config.dart';

class AdminService {
  static final SupabaseClient _client = SupabaseConfig.client;

  /// Fetch OJT logs by status with joins to students and companies
  static Future<List<Map<String, dynamic>>> fetchLogsByStatus(
    String status,
  ) async {
    try {
      final response = await _client
          .from('ojt_logs')
          .select(
            '*, students:student_id(full_name), companies:company_id(company_name)',
          )
          .eq('status', status)
          .order('log_date', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching logs: $e');
      return [];
    }
  }

  /// Update log status and optionally feedback
  static Future<bool> updateLogStatus(
    int id,
    String status, {
    String? feedback,
  }) async {
    try {
      final updateData = {'status': status};
      if (feedback != null && feedback.isNotEmpty) {
        updateData['coordinator_feedback'] = feedback;
      }

      await _client.from('ojt_logs').update(updateData).eq('id', id);

      return true;
    } catch (e) {
      print('Error updating log status: $e');
      return false;
    }
  }

  /// Create a new company
  static Future<bool> createCompany(
    String companyName,
    String address,
    double latitude,
    double longitude,
  ) async {
    try {
      await _client.from('companies').insert({
        'company_name': companyName,
        'address': address,
        'latitude': latitude,
        'longitude': longitude,
      });
      return true;
    } catch (e) {
      print('Error creating company: $e');
      return false;
    }
  }

  /// Fetch all companies for dropdown
  static Future<List<Map<String, dynamic>>> fetchCompanies() async {
    try {
      final response = await _client
          .from('companies')
          .select('id, company_name')
          .order('company_name');

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching companies: $e');
      return [];
    }
  }

  /// Create a new internship assignment
  static Future<bool> createInternship(
    String studentId,
    String companyId,
    int requiredHours,
  ) async {
    try {
      await _client.from('internships').insert({
        'student_id': studentId,
        'company_id': companyId,
        'required_hours': requiredHours,
      });
      return true;
    } catch (e) {
      print('Error creating internship: $e');
      return false;
    }
  }

  /// Fetch all students with their details
  static Future<List<Map<String, dynamic>>> fetchStudents() async {
    try {
      final response = await _client
          .from('students')
          .select('id, full_name, student_id, email, course, year_level')
          .order('full_name');

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching students: $e');
      return [];
    }
  }

  /// Fetch logs for a specific student
  static Future<List<Map<String, dynamic>>> fetchStudentLogs(String studentId) async {
    try {
      final response = await _client
          .from('ojt_logs')
          .select('*, students:student_id(full_name), companies:company_id(company_name)')
          .eq('student_id', studentId)
          .order('log_date', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching student logs: $e');
      return [];
    }
  }

  /// Fetch students for dropdown
  static Future<List<Map<String, dynamic>>> fetchStudentsForDropdown() async {
    try {
      final response = await _client
          .from('students')
          .select('id, full_name')
          .order('full_name');

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching students: $e');
      return [];
    }
  }

  /// Fetch all internships with student and company details
  static Future<List<Map<String, dynamic>>> fetchInternships() async {
    try {
      final response = await _client
          .from('internships')
          .select(
            '*, students:student_id(full_name), companies:company_id(company_name)',
          )
          .order('student_id');

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching internships: $e');
      return [];
    }
  }

  /// Fetch companies for dropdown (same as fetchCompanies)
  static Future<List<Map<String, dynamic>>> fetchCompaniesForDropdown() async {
    return fetchCompanies();
  }

  /// Update an internship assignment
  static Future<bool> updateInternship(
    int id,
    String companyId,
    int requiredHours,
  ) async {
    try {
      await _client
          .from('internships')
          .update({'company_id': companyId, 'required_hours': requiredHours})
          .eq('id', id);

      return true;
    } catch (e) {
      print('Error updating internship: $e');
      return false;
    }
  }

  // ===== ASSIGNMENTS MANAGEMENT =====

  /// Create a new assignment
  static Future<bool> createAssignment({
    required String studentId,
    required String assignmentType,
    required String title,
    String? description,
    String? companyId,
    int? requiredHours,
    DateTime? startDate,
    DateTime? endDate,
    String priority = 'medium',
  }) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return false;

      final assignmentData = {
        'student_id': studentId,
        'assignment_type': assignmentType,
        'title': title,
        'description': description,
        'company_id': companyId,
        'required_hours': requiredHours ?? 0,
        'start_date': startDate?.toIso8601String().split('T')[0],
        'end_date': endDate?.toIso8601String().split('T')[0],
        'priority': priority,
        'assigned_by': user.id,
      };

      await _client.from('assignments').insert(assignmentData);
      return true;
    } catch (e) {
      print('Error creating assignment: $e');
      return false;
    }
  }

  /// Fetch all assignments with student and company details
  static Future<List<Map<String, dynamic>>> fetchAssignments() async {
    try {
      final response = await _client
          .from('assignments')
          .select(
            '*, students:student_id(full_name, student_id, email), companies:company_id(company_name), profiles:assigned_by(email)',
          )
          .order('assigned_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching assignments: $e');
      return [];
    }
  }

  /// Update an assignment
  static Future<bool> updateAssignment(
    int id, {
    String? assignmentType,
    String? title,
    String? description,
    String? companyId,
    int? requiredHours,
    DateTime? startDate,
    DateTime? endDate,
    String? status,
    String? priority,
  }) async {
    try {
      final updateData = <String, dynamic>{};
      if (assignmentType != null) updateData['assignment_type'] = assignmentType;
      if (title != null) updateData['title'] = title;
      if (description != null) updateData['description'] = description;
      if (companyId != null) updateData['company_id'] = companyId;
      if (requiredHours != null) updateData['required_hours'] = requiredHours;
      if (startDate != null) updateData['start_date'] = startDate.toIso8601String().split('T')[0];
      if (endDate != null) updateData['end_date'] = endDate.toIso8601String().split('T')[0];
      if (status != null) updateData['status'] = status;
      if (priority != null) updateData['priority'] = priority;

      if (status == 'completed') {
        updateData['completed_at'] = DateTime.now().toIso8601String();
      }

      await _client
          .from('assignments')
          .update(updateData)
          .eq('id', id);

      return true;
    } catch (e) {
      print('Error updating assignment: $e');
      return false;
    }
  }

  /// Delete an assignment
  static Future<bool> deleteAssignment(int id) async {
    try {
      await _client.from('assignments').delete().eq('id', id);
      return true;
    } catch (e) {
      print('Error deleting assignment: $e');
      return false;
    }
  }

  /// Fetch assignments for a specific student
  static Future<List<Map<String, dynamic>>> fetchStudentAssignments(String studentId) async {
    try {
      final response = await _client
          .from('assignments')
          .select(
            '*, companies:company_id(company_name), profiles:assigned_by(email)',
          )
          .eq('student_id', studentId)
          .order('assigned_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching student assignments: $e');
      return [];
    }
  }

  /// Get assignment statistics
  static Future<Map<String, dynamic>?> getAssignmentStats({String? studentId}) async {
    try {
      final response = await _client.rpc('get_assignment_stats', params: {
        'student_uuid': studentId,
      });

      return response as Map<String, dynamic>;
    } catch (e) {
      print('Error fetching assignment stats: $e');
      return null;
    }
  }
}
