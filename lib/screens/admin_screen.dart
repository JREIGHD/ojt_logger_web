import 'package:flutter/material.dart';
import '../supabase_config.dart';
import '../services/admin_service.dart';
import '../theme.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _userRole = '';
  bool _isLoadingRole = true;
  String _currentStatus = 'unverified';
  List<Map<String, dynamic>> _logs = [];
  bool _isLoadingLogs = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _tabController.addListener(_onTabChanged);
    _checkUserRole();
    _fetchLogs();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (_tabController.index < 3) {
      final statuses = ['unverified', 'verified', 'rejected'];
      setState(() {
        _currentStatus = statuses[_tabController.index];
        _fetchLogs();
      });
    }
  }

  Future<void> _checkUserRole() async {
    final user = SupabaseConfig.client.auth.currentUser;
    if (user != null) {
      _userRole = await SupabaseConfig.getUserRole(user);
    }
    setState(() {
      _isLoadingRole = false;
    });
  }

  Future<void> _fetchLogs() async {
    setState(() {
      _isLoadingLogs = true;
    });
    _logs = await AdminService.fetchLogsByStatus(_currentStatus);
    setState(() {
      _isLoadingLogs = false;
    });
  }

  Future<void> _updateLogStatus(
    int id,
    String status, {
    String? feedback,
  }) async {
    final success = await AdminService.updateLogStatus(
      id,
      status,
      feedback: feedback,
    );
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Log ${status == 'verified' ? 'approved' : 'rejected'} successfully',
          ),
        ),
      );
      _fetchLogs(); // Refresh
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to update log status')),
      );
    }
  }

  void _showRejectDialog(int logId) {
    final feedbackController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Log'),
        content: TextField(
          controller: feedbackController,
          decoration: const InputDecoration(labelText: 'Coordinator Feedback'),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final feedback = feedbackController.text.trim();
              if (feedback.isNotEmpty) {
                _updateLogStatus(logId, 'rejected', feedback: feedback);
                Navigator.of(context).pop();
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please provide feedback')),
                );
              }
            },
            child: const Text('Reject'),
          ),
        ],
      ),
    );
  }

  void _showLogDetails(Map<String, dynamic> log) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log Details'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Student: ${log['students']?['full_name'] ?? 'Unknown'}'),
              Text(
                'Company: ${log['companies']?['company_name'] ?? 'Unknown'}',
              ),
              Text('Date: ${log['log_date']}'),
              Text('Hours: ${log['hours_rendered']}'),
              Text('Description: ${log['description']}'),
              Text('Status: ${log['status']}'),
              if (log['coordinator_feedback'] != null)
                Text('Feedback: ${log['coordinator_feedback']}'),
              if (log['image_proof_url'] != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Image.network(
                    log['image_proof_url'],
                    height: 200,
                    fit: BoxFit.cover,
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showAddCompanyDialog() {
    final nameController = TextEditingController();
    final addressController = TextEditingController();
    final latController = TextEditingController();
    final lngController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Company'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Company Name'),
                validator: (value) =>
                    value?.isEmpty ?? true ? 'Required' : null,
              ),
              TextFormField(
                controller: addressController,
                decoration: const InputDecoration(labelText: 'Address'),
                validator: (value) =>
                    value?.isEmpty ?? true ? 'Required' : null,
              ),
              TextFormField(
                controller: latController,
                decoration: const InputDecoration(labelText: 'Latitude'),
                keyboardType: TextInputType.number,
                validator: (value) =>
                    value?.isEmpty ?? true ? 'Required' : null,
              ),
              TextFormField(
                controller: lngController,
                decoration: const InputDecoration(labelText: 'Longitude'),
                keyboardType: TextInputType.number,
                validator: (value) =>
                    value?.isEmpty ?? true ? 'Required' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState?.validate() ?? false) {
                final success = await AdminService.createCompany(
                  nameController.text.trim(),
                  addressController.text.trim(),
                  double.parse(latController.text),
                  double.parse(lngController.text),
                );
                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Company added successfully')),
                  );
                  Navigator.of(context).pop();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Failed to add company')),
                  );
                }
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _showAssignInternshipDialog() async {
    final students = await AdminService.fetchStudentsForDropdown();
    final companies = await AdminService.fetchCompaniesForDropdown();
    String? selectedStudentId;
    String? selectedCompanyId;
    final hoursController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Assign Internship'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'Student'),
                items: students
                    .map(
                      (s) => DropdownMenuItem<String>(
                        value: s['id'] as String,
                        child: Text(s['full_name'] as String),
                      ),
                    )
                    .toList(),
                onChanged: (value) => selectedStudentId = value,
                validator: (value) => value == null ? 'Required' : null,
              ),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'Company'),
                items: companies
                    .map(
                      (c) => DropdownMenuItem<String>(
                        value: c['id'] as String,
                        child: Text(c['company_name'] as String),
                      ),
                    )
                    .toList(),
                onChanged: (value) => selectedCompanyId = value,
                validator: (value) => value == null ? 'Required' : null,
              ),
              TextFormField(
                controller: hoursController,
                decoration: const InputDecoration(labelText: 'Required Hours'),
                keyboardType: TextInputType.number,
                validator: (value) =>
                    value?.isEmpty ?? true ? 'Required' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState?.validate() ??
                  false &&
                      selectedStudentId != null &&
                      selectedCompanyId != null) {
                final success = await AdminService.createInternship(
                  selectedStudentId!,
                  selectedCompanyId!,
                  int.parse(hoursController.text),
                );
                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Internship assigned successfully'),
                    ),
                  );
                  Navigator.of(context).pop();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Failed to assign internship'),
                    ),
                  );
                }
              }
            },
            child: const Text('Assign'),
          ),
        ],
      ),
    );
  }

  void _showCreateAssignmentDialog() async {
    final students = await AdminService.fetchStudentsForDropdown();
    final companies = await AdminService.fetchCompaniesForDropdown();
    String? selectedStudentId;
    String? selectedCompanyId;
    String selectedType = 'internship';
    String selectedPriority = 'medium';
    final titleController = TextEditingController();
    final descriptionController = TextEditingController();
    final hoursController = TextEditingController();
    DateTime? startDate;
    DateTime? endDate;
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create Assignment'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: selectedType,
                  decoration: const InputDecoration(labelText: 'Assignment Type'),
                  items: const [
                    DropdownMenuItem(value: 'internship', child: Text('Internship')),
                    DropdownMenuItem(value: 'project', child: Text('Project')),
                    DropdownMenuItem(value: 'training', child: Text('Training')),
                    DropdownMenuItem(value: 'other', child: Text('Other')),
                  ],
                  onChanged: (value) => setState(() => selectedType = value!),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: 'Title'),
                  validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: descriptionController,
                  decoration: const InputDecoration(labelText: 'Description'),
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(labelText: 'Student'),
                  items: students
                      .map(
                        (s) => DropdownMenuItem<String>(
                          value: s['id'] as String,
                          child: Text(s['full_name'] as String),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => selectedStudentId = value,
                  validator: (value) => value == null ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(labelText: 'Company (Optional)'),
                  items: companies
                      .map(
                        (c) => DropdownMenuItem<String>(
                          value: c['id'] as String,
                          child: Text(c['company_name'] as String),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => selectedCompanyId = value,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: hoursController,
                  decoration: const InputDecoration(labelText: 'Required Hours'),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedPriority,
                  decoration: const InputDecoration(labelText: 'Priority'),
                  items: const [
                    DropdownMenuItem(value: 'low', child: Text('Low')),
                    DropdownMenuItem(value: 'medium', child: Text('Medium')),
                    DropdownMenuItem(value: 'high', child: Text('High')),
                    DropdownMenuItem(value: 'urgent', child: Text('Urgent')),
                  ],
                  onChanged: (value) => setState(() => selectedPriority = value!),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState?.validate() ?? false && selectedStudentId != null) {
                final success = await AdminService.createAssignment(
                  studentId: selectedStudentId!,
                  assignmentType: selectedType,
                  title: titleController.text.trim(),
                  description: descriptionController.text.isNotEmpty ? descriptionController.text.trim() : null,
                  companyId: selectedCompanyId,
                  requiredHours: hoursController.text.isNotEmpty ? int.tryParse(hoursController.text) : null,
                  startDate: startDate,
                  endDate: endDate,
                  priority: selectedPriority,
                );
                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Assignment created successfully')),
                  );
                  Navigator.of(context).pop();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Failed to create assignment')),
                  );
                }
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _showCreateAssignmentDialogForStudent(Map<String, dynamic> student) async {
    final companies = await AdminService.fetchCompaniesForDropdown();
    String selectedType = 'internship';
    String selectedPriority = 'medium';
    final titleController = TextEditingController();
    final descriptionController = TextEditingController();
    final hoursController = TextEditingController();
    String? selectedCompanyId;
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Create Assignment for ${student['full_name']}'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Student: ${student['full_name']}'),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedType,
                  decoration: const InputDecoration(labelText: 'Assignment Type'),
                  items: const [
                    DropdownMenuItem(value: 'internship', child: Text('Internship')),
                    DropdownMenuItem(value: 'project', child: Text('Project')),
                    DropdownMenuItem(value: 'training', child: Text('Training')),
                    DropdownMenuItem(value: 'other', child: Text('Other')),
                  ],
                  onChanged: (value) => setState(() => selectedType = value!),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: 'Title'),
                  validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: descriptionController,
                  decoration: const InputDecoration(labelText: 'Description'),
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(labelText: 'Company (Optional)'),
                  items: companies.map((c) => DropdownMenuItem<String>(
                    value: c['id'] as String,
                    child: Text(c['company_name'] as String),
                  )).toList(),
                  onChanged: (value) => selectedCompanyId = value,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: hoursController,
                  decoration: const InputDecoration(labelText: 'Required Hours'),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedPriority,
                  decoration: const InputDecoration(labelText: 'Priority'),
                  items: const [
                    DropdownMenuItem(value: 'low', child: Text('Low')),
                    DropdownMenuItem(value: 'medium', child: Text('Medium')),
                    DropdownMenuItem(value: 'high', child: Text('High')),
                    DropdownMenuItem(value: 'urgent', child: Text('Urgent')),
                  ],
                  onChanged: (value) => setState(() => selectedPriority = value!),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState?.validate() ?? false) {
                final success = await AdminService.createAssignment(
                  studentId: student['id'],
                  assignmentType: selectedType,
                  title: titleController.text.trim(),
                  description: descriptionController.text.isNotEmpty ? descriptionController.text.trim() : null,
                  companyId: selectedCompanyId,
                  requiredHours: hoursController.text.isNotEmpty ? int.tryParse(hoursController.text) : null,
                  priority: selectedPriority,
                );
                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Assignment created successfully')),
                  );
                  Navigator.of(context).pop();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Failed to create assignment')),
                  );
                }
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _showAssignInternshipDialogForStudent(Map<String, dynamic> student) async {
    final companies = await AdminService.fetchCompaniesForDropdown();
    String? selectedCompanyId;
    final hoursController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Assign Internship to ${student['full_name']}'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Student: ${student['full_name']}'),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'Company'),
                items: companies
                    .map(
                      (c) => DropdownMenuItem<String>(
                        value: c['id'] as String,
                        child: Text(c['company_name'] as String),
                      ),
                    )
                    .toList(),
                onChanged: (value) => selectedCompanyId = value,
                validator: (value) => value == null ? 'Required' : null,
              ),
              TextFormField(
                controller: hoursController,
                decoration: const InputDecoration(labelText: 'Required Hours'),
                keyboardType: TextInputType.number,
                validator: (value) =>
                    value?.isEmpty ?? true ? 'Required' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState?.validate() ??
                  false && selectedCompanyId != null) {
                final success = await AdminService.createInternship(
                  student['id'],
                  selectedCompanyId!,
                  int.parse(hoursController.text),
                );
                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Internship assigned successfully'),
                    ),
                  );
                  Navigator.of(context).pop();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Failed to assign internship'),
                    ),
                  );
                }
              }
            },
            child: const Text('Assign'),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'unverified':
        return kWarningColor;
      case 'verified':
        return kSuccessColor;
      case 'rejected':
        return kDangerColor;
      default:
        return kTextSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingRole) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_userRole != 'admin') {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Access Denied'),
          backgroundColor: kPrimaryColor,
          foregroundColor: Colors.white,
        ),
        body: const Center(child: Text('You do not have admin access.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Admin Dashboard"),
        backgroundColor: kPrimaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async => await SupabaseConfig.client.auth.signOut(),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicator: BoxDecoration(
            color: kPrimaryColor.withAlpha(36),
            borderRadius: BorderRadius.circular(12),
          ),
          labelColor: kPrimaryColor,
          unselectedLabelColor: kTextSecondary,
          labelStyle: const TextStyle(fontWeight: FontWeight.w600),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500),
          tabs: const [
            Tab(text: 'Pending'),
            Tab(text: 'Verified'),
            Tab(text: 'Rejected'),
            Tab(text: 'Students'),
            Tab(text: 'Management'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildLogsTab(),
          _buildLogsTab(),
          _buildLogsTab(),
          _buildStudentsTab(),
          _buildManagementTab(),
        ],
      ),
    );
  }

  Widget _buildLogsTab() {
    if (_isLoadingLogs) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_logs.isEmpty) {
      return const Center(child: Text('No logs found.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      itemCount: _logs.length,
      itemBuilder: (context, index) {
        final log = _logs[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 20),
          color: kCardColor,
          elevation: 0,
          shadowColor: Colors.black.withAlpha(13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        log['students']?['full_name'] ?? 'Unknown Student',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _getStatusColor(log['status']),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        log['status'],
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  'Company: ${log['companies']?['company_name'] ?? 'Unknown'}',
                ),
                Text('Date: ${log['log_date']}'),
                Text('Hours: ${log['hours_rendered']}'),
                Text('Description: ${log['description']}'),
                if (log['image_proof_url'] != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Image.network(
                      log['image_proof_url'],
                      height: 100,
                      fit: BoxFit.cover,
                    ),
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _showLogDetails(log),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kPrimaryColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text('View Details'),
                      ),
                    ),
                    if (_currentStatus == 'unverified') ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () =>
                              _updateLogStatus(log['id'], 'verified'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: kSuccessColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: const Text('Approve'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => _showRejectDialog(log['id']),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: kDangerColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: const Text('Reject'),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStudentsTab() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: AdminService.fetchStudents(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final students = snapshot.data ?? [];
        if (students.isEmpty) {
          return const Center(child: Text('No students found.'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: students.length,
          itemBuilder: (context, index) {
            final student = students[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ExpansionTile(
                title: Text(
                  student['full_name'] ?? 'Unknown Student',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  'ID: ${student['student_id'] ?? 'N/A'} • ${student['email'] ?? 'No email'}',
                ),
                children: [
                  FutureBuilder<List<Map<String, dynamic>>>(
                    future: AdminService.fetchStudentLogs(student['id']),
                    builder: (context, logsSnapshot) {
                      if (logsSnapshot.connectionState == ConnectionState.waiting) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }

                      final logs = logsSnapshot.data ?? [];
                      if (logs.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('No logs found for this student.'),
                        );
                      }

                      return Column(
                        children: logs.map((log) {
                          final status = log['status'] ?? 'unverified';
                          Color statusColor;
                          switch (status) {
                            case 'verified':
                              statusColor = kSuccessColor;
                              break;
                            case 'rejected':
                              statusColor = kDangerColor;
                              break;
                            default:
                              statusColor = kWarningColor;
                          }

                          return ListTile(
                            dense: true,
                            title: Text(
                              '${log['companies']?['company_name'] ?? 'Unknown Company'} - ${log['hours_rendered']} hrs',
                            ),
                            subtitle: Text(
                              '${log['log_date']} • ${log['description'] ?? 'No description'}',
                            ),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: statusColor.withAlpha(26),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                status.toUpperCase(),
                                style: TextStyle(
                                  color: statusColor,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            onTap: () => _showLogDetails(log),
                          );
                        }).toList(),
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _showCreateAssignmentDialogForStudent(student),
                            icon: const Icon(Icons.assignment),
                            label: const Text('Assign Task'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: kPrimaryColor,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _showAssignInternshipDialogForStudent(student),
                            icon: const Icon(Icons.business),
                            label: const Text('Assign Internship'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: kSuccessColor,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildManagementTab() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Company Management',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _showAddCompanyDialog,
            icon: const Icon(Icons.business),
            label: const Text('Add Company'),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 50),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Assignment Management',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _showAssignInternshipDialog,
            icon: const Icon(Icons.business_center),
            label: const Text('Assign Internship'),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 50),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _showCreateAssignmentDialog,
            icon: const Icon(Icons.assignment),
            label: const Text('Create Assignment'),
            style: ElevatedButton.styleFrom(
              backgroundColor: kSuccessColor,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 50),
            ),
          ),
        ],
      ),
    );
  }
}
