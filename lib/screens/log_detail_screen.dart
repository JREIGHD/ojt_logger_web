import 'package:flutter/material.dart';
import '../supabase_config.dart';
import '../theme.dart';

class LogDetailScreen extends StatefulWidget {
  final Map<String, dynamic> log;
  const LogDetailScreen({super.key, required this.log});

  @override
  State<LogDetailScreen> createState() => _LogDetailScreenState();
}

class _LogDetailScreenState extends State<LogDetailScreen> {
  String? _userRole;
  bool _isUpdating = false;
  final TextEditingController _feedbackController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUserRole();
    _feedbackController.text = widget.log['coordinator_feedback'] ?? '';
  }

  Future<void> _loadUserRole() async {
    final user = SupabaseConfig.client.auth.currentUser;
    if (user != null) {
      final role = await SupabaseConfig.getUserRole(user);
      if (mounted) setState(() => _userRole = role);
    }
  }

  Future<void> _updateStatus(String status) async {
    setState(() => _isUpdating = true);
    try {
      await SupabaseConfig.client
          .from('ojt_logs')
          .update({
            'status': status,
            'coordinator_feedback': _feedbackController.text.trim(),
          })
          .eq('id', widget.log['id']);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Log successfully $status"),
            backgroundColor: kSuccessColor,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Error updating log")));
      }
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final log = widget.log;
    final imageUrl = SupabaseConfig.getLogImageUrl(log['image_proof_url']);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Review Submission'),
        backgroundColor: kPrimaryColor,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Text Details
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _infoTile(
                        Icons.calendar_today,
                        "Log Date",
                        log['log_date'],
                      ),
                      _infoTile(
                        Icons.timer,
                        "Hours",
                        "${log['hours_rendered']} hrs",
                      ),
                      _infoTile(
                        Icons.description,
                        "Tasks Performed",
                        log['description'],
                      ),
                      const Divider(height: 40),
                      if (_userRole == 'admin' &&
                          log['status'] == 'unverified') ...[
                        const Text(
                          "Coordinator Action",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _feedbackController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            labelText: "Feedback (Optional for rejection)",
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                onPressed: _isUpdating
                                    ? null
                                    : () => _updateStatus('verified'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: kSuccessColor,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.all(16),
                                ),
                                child: const Text("VERIFY LOG"),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _isUpdating
                                    ? null
                                    : () => _updateStatus('rejected'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: kDangerColor,
                                  padding: const EdgeInsets.all(16),
                                ),
                                child: const Text("REJECT"),
                              ),
                            ),
                          ],
                        ),
                      ] else ...[
                        _infoTile(
                          Icons.info,
                          "Current Status",
                          log['status'].toString().toUpperCase(),
                        ),
                        if (log['coordinator_feedback'] != null &&
                            log['coordinator_feedback'].toString().isNotEmpty)
                          _infoTile(
                            Icons.feedback,
                            "Coordinator Feedback",
                            log['coordinator_feedback'],
                          ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 40),
                // Image Display
                Expanded(
                  flex: 3,
                  child: Column(
                    children: [
                      const Text(
                        "IMAGE PROOF",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: kTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          imageUrl ?? '',
                          fit: BoxFit.contain,
                          errorBuilder: (context, e, s) => Container(
                            height: 300,
                            color: kSurfaceColor,
                            child: const Center(
                              child: Icon(Icons.broken_image, size: 50),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoTile(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        children: [
          Icon(icon, color: kPrimaryColor),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: kTextSecondary, fontSize: 12),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
