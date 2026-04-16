-- Create assignments table for Supabase
-- This table will handle various types of assignments for students

CREATE TABLE IF NOT EXISTS assignments (
    id BIGSERIAL PRIMARY KEY,
    student_id UUID NOT NULL REFERENCES students(id) ON DELETE CASCADE,
    assignment_type VARCHAR(50) NOT NULL CHECK (assignment_type IN ('internship', 'project', 'training', 'other')),
    title VARCHAR(255) NOT NULL,
    description TEXT,
    company_id UUID REFERENCES companies(id) ON DELETE SET NULL,
    required_hours INTEGER DEFAULT 0,
    start_date DATE,
    end_date DATE,
    status VARCHAR(50) DEFAULT 'active' CHECK (status IN ('active', 'completed', 'cancelled', 'on_hold')),
    assigned_by UUID NOT NULL REFERENCES profiles(id),
    assigned_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    completed_at TIMESTAMP WITH TIME ZONE,
    notes TEXT,
    priority VARCHAR(20) DEFAULT 'medium' CHECK (priority IN ('low', 'medium', 'high', 'urgent')),

    -- Indexes for better performance
    CONSTRAINT valid_date_range CHECK (end_date IS NULL OR start_date IS NULL OR end_date >= start_date)
);

-- Create indexes
CREATE INDEX IF NOT EXISTS idx_assignments_student_id ON assignments(student_id);
CREATE INDEX IF NOT EXISTS idx_assignments_company_id ON assignments(company_id);
CREATE INDEX IF NOT EXISTS idx_assignments_type ON assignments(assignment_type);
CREATE INDEX IF NOT EXISTS idx_assignments_status ON assignments(status);
CREATE INDEX IF NOT EXISTS idx_assignments_assigned_by ON assignments(assigned_by);

-- Enable Row Level Security
ALTER TABLE assignments ENABLE ROW LEVEL SECURITY;

-- Create policies for assignments table
-- Students can view their own assignments
CREATE POLICY "Students can view their own assignments" ON assignments
    FOR SELECT USING (
        student_id IN (
            SELECT id FROM students WHERE email = auth.jwt() ->> 'email'
        )
    );

-- Admins can view all assignments
CREATE POLICY "Admins can view all assignments" ON assignments
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM profiles
            WHERE id = auth.uid() AND role = 'admin'
        )
    );

-- Only admins can insert assignments
CREATE POLICY "Only admins can create assignments" ON assignments
    FOR INSERT WITH CHECK (
        EXISTS (
            SELECT 1 FROM profiles
            WHERE id = auth.uid() AND role = 'admin'
        )
    );

-- Only admins can update assignments
CREATE POLICY "Only admins can update assignments" ON assignments
    FOR UPDATE USING (
        EXISTS (
            SELECT 1 FROM profiles
            WHERE id = auth.uid() AND role = 'admin'
        )
    );

-- Only admins can delete assignments
CREATE POLICY "Only admins can delete assignments" ON assignments
    FOR DELETE USING (
        EXISTS (
            SELECT 1 FROM profiles
            WHERE id = auth.uid() AND role = 'admin'
        )
    );

-- Create a view for assignments with student and company details
CREATE OR REPLACE VIEW assignments_with_details AS
SELECT
    a.*,
    s.full_name as student_name,
    s.student_id as student_number,
    s.email as student_email,
    c.company_name,
    p.email as assigned_by_email
FROM assignments a
LEFT JOIN students s ON a.student_id = s.id
LEFT JOIN companies c ON a.company_id = c.id
LEFT JOIN profiles p ON a.assigned_by = p.id;

-- Grant permissions on the view
GRANT SELECT ON assignments_with_details TO authenticated;

-- Create a function to get assignment statistics
CREATE OR REPLACE FUNCTION get_assignment_stats(student_uuid UUID DEFAULT NULL)
RETURNS TABLE (
    total_assignments BIGINT,
    active_assignments BIGINT,
    completed_assignments BIGINT,
    total_required_hours BIGINT,
    completed_hours BIGINT
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        COUNT(*) as total_assignments,
        COUNT(*) FILTER (WHERE status = 'active') as active_assignments,
        COUNT(*) FILTER (WHERE status = 'completed') as completed_assignments,
        COALESCE(SUM(required_hours), 0) as total_required_hours,
        COALESCE(SUM(required_hours) FILTER (WHERE status = 'completed'), 0) as completed_hours
    FROM assignments
    WHERE student_uuid IS NULL OR student_id = student_uuid;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Insert sample data (optional - for testing)
-- You can remove this section after testing
INSERT INTO assignments (student_id, assignment_type, title, description, company_id, required_hours, start_date, assigned_by)
SELECT
    s.id,
    'internship',
    'Software Development Internship',
    'Full-stack development internship with modern technologies',
    c.id,
    240,
    CURRENT_DATE,
    p.id
FROM students s
CROSS JOIN companies c
CROSS JOIN profiles p
WHERE s.id IS NOT NULL
    AND c.id IS NOT NULL
    AND p.role = 'admin'
LIMIT 1;