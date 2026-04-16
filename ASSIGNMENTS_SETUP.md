# OJT Logger Web - Database Setup

## Assignments Table Setup

This application uses a comprehensive assignments system that allows admins to assign various types of tasks to students, including internships, projects, training, and other assignments.

### Database Setup

1. **Run the SQL script** in your Supabase SQL editor:
   - Copy the contents of `supabase_assignments_table.sql`
   - Paste it into your Supabase project's SQL Editor
   - Click "Run" to create the assignments table and related components

### Table Structure

The `assignments` table includes:
- **id**: Unique identifier (auto-generated)
- **student_id**: Reference to the assigned student
- **assignment_type**: Type of assignment (internship, project, training, other)
- **title**: Assignment title
- **description**: Detailed description (optional)
- **company_id**: Associated company (optional)
- **required_hours**: Hours required to complete
- **start_date/end_date**: Assignment timeframe (optional)
- **status**: Current status (active, completed, cancelled, on_hold)
- **priority**: Priority level (low, medium, high, urgent)
- **assigned_by**: Admin who created the assignment
- **assigned_at**: Timestamp when created
- **completed_at**: Timestamp when completed (auto-set)
- **notes**: Additional notes (optional)

### Features

#### Admin Management
- **Create Assignments**: Assign various types of tasks to students
- **Edit Assignments**: Update assignment details, status, and priority
- **View All Assignments**: See all assignments with student and company details
- **Assignment Statistics**: Get overview of assignment completion rates

#### Student Dashboard
- **View Assignments**: Students can see their assigned tasks
- **Assignment Details**: View assignment requirements and status
- **Progress Tracking**: Track completion status and hours

#### Security
- **Row Level Security**: Students can only see their own assignments
- **Admin Only Operations**: Only admins can create, edit, or delete assignments
- **Audit Trail**: Track who assigned each task and when

### Assignment Types

1. **Internship**: Traditional OJT internship assignments
2. **Project**: Specific project-based assignments
3. **Training**: Training programs or courses
4. **Other**: Custom assignment types

### Status Workflow

- **Active**: Assignment is currently in progress
- **Completed**: Assignment has been finished
- **Cancelled**: Assignment was cancelled
- **On Hold**: Assignment is temporarily paused

### Priority Levels

- **Low**: Normal priority
- **Medium**: Standard priority
- **High**: Important assignments
- **Urgent**: Requires immediate attention

### API Methods

The `AdminService` class provides the following assignment methods:

```dart
// Create new assignment
AdminService.createAssignment(
  studentId: 'student-uuid',
  assignmentType: 'internship',
  title: 'Software Development Internship',
  description: 'Full-stack development work',
  companyId: 'company-uuid', // optional
  requiredHours: 240,
  priority: 'high',
);

// Fetch all assignments
List<Map<String, dynamic>> assignments = await AdminService.fetchAssignments();

// Update assignment
AdminService.updateAssignment(
  assignmentId,
  status: 'completed',
  priority: 'medium',
);

// Delete assignment
AdminService.deleteAssignment(assignmentId);

// Get student assignments
List<Map<String, dynamic>> studentAssignments =
    await AdminService.fetchStudentAssignments(studentId);

// Get assignment statistics
Map<String, dynamic>? stats = await AdminService.getAssignmentStats();
```

### Usage Instructions

1. **For Admins**:
   - Go to Admin Dashboard → Management tab
   - Click "Create Assignment" to assign new tasks
   - Use "Assign Internship" for traditional internship assignments
   - View and edit assignments in the Assignments tab

2. **For Students**:
   - View assignments in the Assignments tab of the dashboard
   - Track progress and completion status
   - Submit OJT logs related to assignments

### Migration Notes

If you have existing internship data, you can migrate it to the new assignments table:

```sql
-- Migrate existing internships to assignments
INSERT INTO assignments (
  student_id,
  assignment_type,
  title,
  company_id,
  required_hours,
  assigned_by,
  assigned_at
)
SELECT
  student_id,
  'internship' as assignment_type,
  'Internship Assignment' as title,
  company_id,
  required_hours,
  (SELECT id FROM profiles WHERE role = 'admin' LIMIT 1), -- Default admin
  NOW()
FROM internships;
```

### Troubleshooting

- **Table not found**: Make sure you've run the SQL script in Supabase
- **Permission errors**: Check that RLS policies are correctly applied
- **Data not showing**: Verify that student_id and company_id references are valid
- **Assignment not updating**: Ensure the assignment ID is correct and you have admin privileges

### Future Enhancements

- Assignment templates for common task types
- Bulk assignment creation
- Assignment categories and tags
- Progress tracking with milestones
- Integration with calendar systems
- Automated reminders and notifications