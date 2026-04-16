import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../supabase_config.dart';
import '../services/admin_service.dart';
import '../theme.dart';
import 'account_screen.dart';
import 'log_detail_screen.dart';
import 'login_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String? _userRole;
  User? _currentUser;

  @override
  void initState() {
    super.initState();
    _currentUser = SupabaseConfig.client.auth.currentUser;
    _loadUserRole();
  }

  Future<void> _loadUserRole() async {
    if (_currentUser != null) {
      final role = await SupabaseConfig.getUserRole(_currentUser!);
      if (mounted) setState(() => _userRole = role);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('OJT Monitoring System'),
        backgroundColor: kPrimaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle),
            tooltip: 'My Account',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const AccountScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () async {
              await SupabaseConfig.client.auth.signOut();
              if (mounted) {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => LoginScreen()),
                );
              }
            },
          ),
        ],
      ),
      body: _userRole == null
          ? const Center(child: CircularProgressIndicator())
          : _userRole == 'admin'
          ? _buildAdminDashboard()
          : _buildStudentDashboard(),
    );
  }

  // ==========================================
  // ADMIN DASHBOARD SECTION
  // ==========================================
  Widget _buildAdminDashboard() {
    return DefaultTabController(
      length: 5,
      child: Row(
        children: [
          _buildAdminSidebar(),
          Expanded(
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  child: const Text(
                    'Admin Dashboard',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                ),
                TabBar(
                  isScrollable: false,
                  indicatorSize: TabBarIndicatorSize.tab,
                  labelColor: kPrimaryColor,
                  unselectedLabelColor: kTextSecondary,
                  indicator: BoxDecoration(
                    color: kPrimaryColor.withAlpha(31),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  labelPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500),
                  labelStyle: const TextStyle(fontWeight: FontWeight.w600),
                  tabs: const [
                    Tab(text: "Pending", icon: Icon(Icons.hourglass_empty)),
                    Tab(
                      text: "Verified",
                      icon: Icon(Icons.check_circle_outline),
                    ),
                    Tab(text: "Rejected", icon: Icon(Icons.cancel_outlined)),
                    Tab(text: "Assignments", icon: Icon(Icons.assignment)),
                    Tab(text: "Management", icon: Icon(Icons.settings)),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _buildLogGrid('unverified'),
                      _buildLogGrid('verified'),
                      _buildLogGrid('rejected'),
                      _buildAssignmentsTab(),
                      _buildManagementTab(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdminSidebar() {
    return StreamBuilder(
      // Real-time listener for the pending logs count
      stream: SupabaseConfig.client
          .from('ojt_logs')
          .stream(primaryKey: ['id'])
          .eq('status', 'unverified'),
      builder: (context, snapshot) {
        final count = snapshot.data?.length ?? 0;
        return Container(
          width: 280,
          color: kSurfaceColor,
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Admin Panel',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              const Text('Review submissions and track OJT progress.'),
              const SizedBox(height: 32),
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'LOGS WAITING',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: kTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$count',
                        style: const TextStyle(
                          fontSize: 40,
                          color: kPrimaryColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Text('Needs Verification'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLogGrid(String statusFilter) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      // RELATIONAL JOIN: Gets student and company names
      future: SupabaseConfig.client
          .from('ojt_logs')
          .select('*, students(full_name), companies(company_name)')
          .eq('status', statusFilter)
          .order('log_date', ascending: false),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final logs = snapshot.data ?? [];
        if (logs.isEmpty) {
          return Center(child: Text("No $statusFilter logs found."));
        }

        return GridView.builder(
          padding: const EdgeInsets.all(24),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 400,
            childAspectRatio: 0.8,
            crossAxisSpacing: 20,
            mainAxisSpacing: 20,
          ),
          itemCount: logs.length,
          itemBuilder: (context, index) {
            final log = logs[index];
            final studentName =
                log['students']?['full_name'] ?? 'Unknown Student';
            final companyName =
                log['companies']?['company_name'] ?? 'General Site';
            final imageUrl = SupabaseConfig.getLogImageUrl(log['image_proof_url']);

            return Card(
              clipBehavior: Clip.antiAlias,
              color: kCardColor,
              elevation: 0,
              shadowColor: Colors.black.withAlpha(13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => LogDetailScreen(log: log),
                  ),
                ).then((_) => setState(() {})), // Refresh on back
                borderRadius: BorderRadius.circular(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Image.network(
                        imageUrl ?? '',
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (context, e, s) => Container(
                          color: kSurfaceColor,
                          child: const Icon(Icons.broken_image, size: 40),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            studentName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 18,
                              color: kTextPrimary,
                            ),
                          ),
                          Text(
                            companyName,
                            style: const TextStyle(
                              color: kTextSecondary,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                log['log_date'],
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: kTextSecondary,
                                ),
                              ),
                              Text(
                                '${log['hours_rendered']} hrs',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: kPrimaryColor,
                                ),
                              ),
                            ],
                          ),
                          if (statusFilter == 'unverified') ...[
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: () => _updateLogStatus(log['id'], 'verified'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: kSuccessColor,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                      padding: const EdgeInsets.symmetric(vertical: 12),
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
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                    ),
                                    child: const Text('Reject'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _updateLogStatus(int id, String status, {String? feedback}) async {
    final success = await AdminService.updateLogStatus(id, status, feedback: feedback);
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Log ${status == 'verified' ? 'approved' : 'rejected'} successfully')),
      );
      setState(() {}); // Refresh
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

  Widget _buildAssignmentsTab() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: AdminService.fetchAssignments(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final assignments = snapshot.data ?? [];
        if (assignments.isEmpty) {
          return const Center(child: Text("No assignments found."));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(24),
          itemCount: assignments.length,
          itemBuilder: (context, index) {
            final assignment = assignments[index];
            final studentName = assignment['students']?['full_name'] ?? 'Unknown Student';
            final companyName = assignment['companies']?['company_name'] ?? 'Unknown Company';
            final assignmentType = assignment['assignment_type'] ?? 'other';
            final status = assignment['status'] ?? 'active';
            final priority = assignment['priority'] ?? 'medium';

            // Get color based on status
            Color statusColor;
            switch (status) {
              case 'completed':
                statusColor = kSuccessColor;
                break;
              case 'cancelled':
                statusColor = kDangerColor;
                break;
              case 'on_hold':
                statusColor = kWarningColor;
                break;
              default:
                statusColor = kPrimaryColor;
            }

            // Get color based on priority
            Color priorityColor;
            switch (priority) {
              case 'urgent':
                priorityColor = kDangerColor;
                break;
              case 'high':
                priorityColor = Colors.orange;
                break;
              case 'low':
                priorityColor = Colors.grey;
                break;
              default:
                priorityColor = kPrimaryColor;
            }

            return Card(
              margin: const EdgeInsets.only(bottom: 16),
              color: kCardColor,
              elevation: 0,
              shadowColor: Colors.black.withAlpha(13),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                title: Row(
                  children: [
                    Expanded(
                      child: Text(
                        assignment['title'] ?? 'Untitled Assignment',
                        style: const TextStyle(fontWeight: FontWeight.w700, color: kTextPrimary),
                      ),
                    ),
                    Container(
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
                  ],
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$studentName • ${assignmentType.toUpperCase()}',
                      style: const TextStyle(color: kTextSecondary),
                    ),
                    if (companyName != 'Unknown Company')
                      Text(
                        companyName,
                        style: const TextStyle(color: kTextSecondary),
                      ),
                    if (assignment['required_hours'] != null && assignment['required_hours'] > 0)
                      Text(
                        '${assignment['required_hours']} hrs required',
                        style: const TextStyle(color: kTextSecondary),
                      ),
                    Row(
                      children: [
                        Icon(Icons.flag, size: 14, color: priorityColor),
                        const SizedBox(width: 4),
                        Text(
                          priority.toUpperCase(),
                          style: TextStyle(color: priorityColor, fontSize: 12, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ],
                ),
                trailing: _userRole == 'admin' ? IconButton(
                  icon: const Icon(Icons.edit, color: kPrimaryColor),
                  onPressed: () => _showEditAssignmentDialog(assignment),
                ) : null,
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildManagementTab() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Management',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Card(
                  color: kCardColor,
                  elevation: 0,
                  shadowColor: Colors.black.withAlpha(13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  child: InkWell(
                    onTap: _showAddCompanyDialog,
                    borderRadius: BorderRadius.circular(20),
                    child: const Padding(
                      padding: EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Icon(Icons.business, size: 48, color: kPrimaryColor),
                          SizedBox(height: 16),
                          Text('Add Company', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kTextPrimary)),
                          SizedBox(height: 8),
                          Text('Register a new company for internships', style: TextStyle(color: kTextSecondary)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Card(
                  color: kCardColor,
                  elevation: 0,
                  shadowColor: Colors.black.withAlpha(13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  child: InkWell(
                    onTap: _showCreateAssignmentDialog,
                    borderRadius: BorderRadius.circular(20),
                    child: const Padding(
                      padding: EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Icon(Icons.assignment_add, size: 48, color: kSuccessColor),
                          SizedBox(height: 16),
                          Text('Create Assignment', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kTextPrimary)),
                          SizedBox(height: 8),
                          Text('Create tasks and assignments for students', style: TextStyle(color: kTextSecondary)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showAddCompanyDialog() async {
    final nameController = TextEditingController();
    final addressController = TextEditingController();
    final latController = TextEditingController();
    final lngController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showDialog(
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
                validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
              ),
              TextFormField(
                controller: addressController,
                decoration: const InputDecoration(labelText: 'Address'),
                validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
              ),
              TextFormField(
                controller: latController,
                decoration: const InputDecoration(labelText: 'Latitude'),
                keyboardType: TextInputType.number,
                validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
              ),
              TextFormField(
                controller: lngController,
                decoration: const InputDecoration(labelText: 'Longitude'),
                keyboardType: TextInputType.number,
                validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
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
    List<Map<String, dynamic>> students = [];
    List<Map<String, dynamic>> companies = [];
    bool isLoading = true;
    String? errorMessage;

    // Fetch data first
    try {
      students = await AdminService.fetchStudentsForDropdown();
      companies = await AdminService.fetchCompaniesForDropdown();
    } catch (e) {
      errorMessage = 'Failed to load data: $e';
    } finally {
      isLoading = false;
    }

    if (!mounted) return;

    String? selectedStudentId;
    String? selectedCompanyId;
    final hoursController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Assign Internship'),
        content: isLoading
            ? const SizedBox(height: 100, child: Center(child: CircularProgressIndicator()))
            : errorMessage != null
                ? SizedBox(height: 100, child: Center(child: Text(errorMessage!)))
                : Form(
                    key: formKey,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          DropdownButtonFormField<String>(
                            decoration: const InputDecoration(labelText: 'Student'),
                            items: students.map((s) => DropdownMenuItem<String>(
                              value: s['id'] as String,
                              child: Text(s['full_name'] as String),
                            )).toList(),
                            onChanged: (value) => selectedStudentId = value,
                            validator: (value) => value == null ? 'Required' : null,
                          ),
                          DropdownButtonFormField<String>(
                            decoration: const InputDecoration(labelText: 'Company'),
                            items: companies.map((c) => DropdownMenuItem<String>(
                              value: c['id'] as String,
                              child: Text(c['company_name'] as String),
                            )).toList(),
                            onChanged: (value) => selectedCompanyId = value,
                            validator: (value) => value == null ? 'Required' : null,
                          ),
                          TextFormField(
                            controller: hoursController,
                            decoration: const InputDecoration(labelText: 'Required Hours'),
                            keyboardType: TextInputType.number,
                            validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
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
          if (!isLoading && errorMessage == null)
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState?.validate() ?? false && selectedStudentId != null && selectedCompanyId != null) {
                  final success = await AdminService.createInternship(
                    selectedStudentId!,
                    selectedCompanyId!,
                    int.parse(hoursController.text),
                  );
                  if (success) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Internship assigned successfully')),
                    );
                    Navigator.of(context).pop();
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Failed to assign internship')),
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
                  setState(() {}); // Refresh the tab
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

  void _showEditInternshipDialog(Map<String, dynamic> internship) async {
    final companies = await AdminService.fetchCompaniesForDropdown();
    String? selectedCompanyId = internship['company_id'];
    final hoursController = TextEditingController(text: internship['required_hours'].toString());
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Internship Assignment'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Student: ${internship['students']?['full_name'] ?? 'Unknown'}'),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedCompanyId,
                  decoration: const InputDecoration(labelText: 'Company'),
                  items: companies.map((c) => DropdownMenuItem<String>(
                    value: c['id'] as String,
                    child: Text(c['company_name'] as String),
                  )).toList(),
                  onChanged: (value) => selectedCompanyId = value,
                  validator: (value) => value == null ? 'Required' : null,
                ),
                TextFormField(
                  controller: hoursController,
                  decoration: const InputDecoration(labelText: 'Required Hours'),
                  keyboardType: TextInputType.number,
                  validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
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
              if (formKey.currentState?.validate() ?? false && selectedCompanyId != null) {
                final success = await AdminService.updateInternship(
                  internship['id'],
                  selectedCompanyId!,
                  int.parse(hoursController.text),
                );
                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Internship updated successfully')),
                  );
                  Navigator.of(context).pop();
                  setState(() {}); // Refresh the tab
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Failed to update internship')),
                  );
                }
              }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  void _showEditAssignmentDialog(Map<String, dynamic> assignment) async {
    final companies = await AdminService.fetchCompaniesForDropdown();
    String selectedType = assignment['assignment_type'] ?? 'internship';
    String selectedStatus = assignment['status'] ?? 'active';
    String selectedPriority = assignment['priority'] ?? 'medium';
    String? selectedCompanyId = assignment['company_id'];
    final titleController = TextEditingController(text: assignment['title'] ?? '');
    final descriptionController = TextEditingController(text: assignment['description'] ?? '');
    final hoursController = TextEditingController(text: assignment['required_hours']?.toString() ?? '');
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Assignment'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Student: ${assignment['students']?['full_name'] ?? 'Unknown'}'),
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
                  value: selectedCompanyId,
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
                  value: selectedStatus,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: const [
                    DropdownMenuItem(value: 'active', child: Text('Active')),
                    DropdownMenuItem(value: 'completed', child: Text('Completed')),
                    DropdownMenuItem(value: 'cancelled', child: Text('Cancelled')),
                    DropdownMenuItem(value: 'on_hold', child: Text('On Hold')),
                  ],
                  onChanged: (value) => setState(() => selectedStatus = value!),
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
                final success = await AdminService.updateAssignment(
                  assignment['id'],
                  assignmentType: selectedType,
                  title: titleController.text.trim(),
                  description: descriptionController.text.isNotEmpty ? descriptionController.text.trim() : null,
                  companyId: selectedCompanyId,
                  requiredHours: hoursController.text.isNotEmpty ? int.tryParse(hoursController.text) : null,
                  status: selectedStatus,
                  priority: selectedPriority,
                );
                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Assignment updated successfully')),
                  );
                  Navigator.of(context).pop();
                  setState(() {}); // Refresh the tab
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Failed to update assignment')),
                  );
                }
              }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // STUDENT DASHBOARD SECTION
  // ==========================================
  Widget _buildStudentDashboard() {
    final userId = _currentUser?.id;
    return FutureBuilder<List<dynamic>>(
      future: Future.wait([
        SupabaseConfig.client
            .from('hours_summary')
            .select()
            .eq('student_id', userId!)
            .maybeSingle(),
        SupabaseConfig.client
            .from('internships')
            .select()
            .eq('student_id', userId)
            .maybeSingle(),
        SupabaseConfig.client
            .from('ojt_logs')
            .select()
            .eq('student_id', userId)
            .order('log_date'),
      ]),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final summary = snapshot.data![0];
        final internship = snapshot.data![1];
        final logs = List<Map<String, dynamic>>.from(snapshot.data![2]);

        double earned = (summary?['total_hours_earned'] ?? 0).toDouble();
        double target = (internship?['required_hours'] ?? 480).toDouble();
        double progress = (earned / target).clamp(0, 1);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'My Progress',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              _buildStudentProgressCard(earned, target, progress),
              const SizedBox(height: 32),
              const Text(
                'Recent Log History',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ...logs.map((log) => _buildStudentLogTile(log)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStudentProgressCard(
    double earned,
    double target,
    double progress,
  ) {
    return Card(
      color: kCardColor,
      elevation: 0,
      shadowColor: Colors.black.withAlpha(13),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Row(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 100,
                  height: 100,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 10,
                    color: kPrimaryColor,
                    backgroundColor: kSurfaceColor,
                  ),
                ),
                Text(
                  '${(progress * 100).toInt()}%',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 32),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${earned.toStringAsFixed(1)} / ${target.toStringAsFixed(0)} Hours',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text('Total Hours Verified'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStudentLogTile(Map<String, dynamic> log) {
    String status = log['status'] ?? 'unverified';
    Color color = status == 'verified'
        ? kSuccessColor
        : (status == 'rejected' ? kDangerColor : kWarningColor);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: kCardColor,
      elevation: 0,
      shadowColor: Colors.black.withAlpha(13),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => LogDetailScreen(log: log)),
        ),
        title: Text('Shift Date: ${log['log_date']}', style: const TextStyle(color: kTextPrimary, fontWeight: FontWeight.w700)),
        subtitle: Text('${log['hours_rendered']} hours', style: const TextStyle(color: kTextSecondary)),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: color.withAlpha(30),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            status.toUpperCase(),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 10,
            ),
          ),
        ),
      ),
    );
  }
}
