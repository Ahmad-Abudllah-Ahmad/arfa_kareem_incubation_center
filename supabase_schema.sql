-- ============================================
-- AKTI Management System - Supabase Database Schema
-- Generated from Django models analysis
-- ============================================

-- Enable UUID extension for primary keys
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ============================================
-- AUTH: Users Table (Supabase Auth handles this automatically)
-- This is for reference - Supabase uses auth.users
-- ============================================
-- Note: Supabase has built-in auth.users table
-- We'll create a public.users table that references auth.users

CREATE TABLE IF NOT EXISTS public.users (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    username VARCHAR(150) UNIQUE NOT NULL,
    email VARCHAR(254),
    first_name VARCHAR(150),
    last_name VARCHAR(150),
    is_staff BOOLEAN DEFAULT FALSE,
    is_active BOOLEAN DEFAULT TRUE,
    is_superuser BOOLEAN DEFAULT FALSE,
    date_joined TIMESTAMPTZ DEFAULT NOW(),
    last_login TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================
-- CORE APP: Course Table
-- ============================================
CREATE TABLE IF NOT EXISTS public.courses (
    id BIGSERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    trainer_name VARCHAR(100) NOT NULL,
    price DECIMAL(10, 2) NOT NULL,
    duration VARCHAR(100) NOT NULL, -- Comma-separated schedule/duration tags (e.g., "weekend,1_month")
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Index for faster course lookups
CREATE INDEX IF NOT EXISTS idx_courses_name ON public.courses(name);

-- ============================================
-- CORE APP: CSR Profile Table
-- ============================================
CREATE TABLE IF NOT EXISTS public.csr_profiles (
    id BIGSERIAL PRIMARY KEY,
    user_id UUID UNIQUE NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    full_name VARCHAR(100) NOT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    lead_role BOOLEAN DEFAULT FALSE,
    date_joined TIMESTAMPTZ DEFAULT NOW(),
    last_login TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Index for user lookup
CREATE INDEX IF NOT EXISTS idx_csr_profiles_user ON public.csr_profiles(user_id);

-- ============================================
-- CORE APP: Batch Table
-- ============================================
CREATE TABLE IF NOT EXISTS public.batches (
    id BIGSERIAL PRIMARY KEY,
    batch_number VARCHAR(50) UNIQUE NOT NULL,
    status VARCHAR(10) DEFAULT 'active' CHECK (status IN ('active', 'inactive')),
    created_by_id BIGINT REFERENCES public.csr_profiles(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Index for batch lookups
CREATE INDEX IF NOT EXISTS idx_batches_status ON public.batches(status);
CREATE INDEX IF NOT EXISTS idx_batches_created_by ON public.batches(created_by_id);

-- ============================================
-- CORE APP: Student Table
-- ============================================
CREATE TABLE IF NOT EXISTS public.students (
    id BIGSERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    guardian_name VARCHAR(100) DEFAULT '',
    phone_number VARCHAR(15) NOT NULL,
    cnic VARCHAR(15) DEFAULT '', -- CNIC or B-Form number
    batch_id BIGINT NOT NULL REFERENCES public.batches(id) ON DELETE CASCADE,
    discount DECIMAL(5, 2) DEFAULT 0 CHECK (discount >= 0), -- Discount percentage
    total_fees INTEGER NOT NULL CHECK (total_fees >= 0),
    discounted_price INTEGER DEFAULT 0 CHECK (discounted_price >= 0),
    advance_payment INTEGER DEFAULT 0 CHECK (advance_payment >= 0),
    total_amount INTEGER DEFAULT 0 CHECK (total_amount >= 0),
    schedule VARCHAR(15) DEFAULT 'weekend' CHECK (schedule IN ('weekend', 'weekdays', '1_month')),
    second_installment INTEGER DEFAULT 0 CHECK (second_installment >= 0),
    balance INTEGER DEFAULT 0 CHECK (balance >= 0),
    second_installment_due_date DATE,
    due_date DATE, -- Date when pending invoice was generated
    invoice_number VARCHAR(50),
    payment_status VARCHAR(10) DEFAULT 'pending' CHECK (payment_status IN ('pending', 'paid')),
    payment_method VARCHAR(10) DEFAULT 'cash' CHECK (payment_method IN ('cash', 'bank', 'online')),
    created_by_name VARCHAR(100) DEFAULT '', -- Immutable: Name of CSR who enrolled the student
    created_by_id BIGINT REFERENCES public.csr_profiles(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Indexes for student lookups
CREATE INDEX IF NOT EXISTS idx_students_batch ON public.students(batch_id);
CREATE INDEX IF NOT EXISTS idx_students_payment_status ON public.students(payment_status);
CREATE INDEX IF NOT EXISTS idx_students_schedule ON public.students(schedule);
CREATE INDEX IF NOT EXISTS idx_students_created_by ON public.students(created_by_id);
CREATE INDEX IF NOT EXISTS idx_students_name ON public.students(name);

-- ============================================
-- CORE APP: Student-Course Many-to-Many Junction Table
-- ============================================
CREATE TABLE IF NOT EXISTS public.student_courses (
    id BIGSERIAL PRIMARY KEY,
    student_id BIGINT NOT NULL REFERENCES public.students(id) ON DELETE CASCADE,
    course_id BIGINT NOT NULL REFERENCES public.courses(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(student_id, course_id)
);

-- Indexes for junction table
CREATE INDEX IF NOT EXISTS idx_student_courses_student ON public.student_courses(student_id);
CREATE INDEX IF NOT EXISTS idx_student_courses_course ON public.student_courses(course_id);

-- ============================================
-- CORE APP: Invoice Settings Table
-- ============================================
CREATE TABLE IF NOT EXISTS public.invoice_settings (
    id BIGSERIAL PRIMARY KEY,
    csr_id BIGINT UNIQUE NOT NULL REFERENCES public.csr_profiles(id) ON DELETE CASCADE,
    current_serial_number INTEGER DEFAULT 1000 CHECK (current_serial_number >= 1),
    school_name VARCHAR(255) DEFAULT 'Arfa Karim Technology Incubator Pvt Ltd',
    bank_name VARCHAR(100) DEFAULT 'JS Bank',
    account_number VARCHAR(50) DEFAULT '0002587773',
    iban_number VARCHAR(50) DEFAULT 'PK56JSBL9561000002587773',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================
-- CORE APP: Student Invoice Table
-- ============================================
CREATE TABLE IF NOT EXISTS public.student_invoices (
    id BIGSERIAL PRIMARY KEY,
    student_id BIGINT UNIQUE NOT NULL REFERENCES public.students(id) ON DELETE CASCADE,
    present_invoice_no INTEGER DEFAULT 0, -- Regular invoice number, 0 = not yet generated
    pending_invoice_no INTEGER DEFAULT 0, -- Pending payment invoice number, 0 = not yet generated
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================
-- PORTAL APP: Trainer Table
-- ============================================
CREATE TABLE IF NOT EXISTS public.trainers (
    id BIGSERIAL PRIMARY KEY,
    user_id UUID UNIQUE NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    name VARCHAR(100) NOT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Index for trainer lookups
CREATE INDEX IF NOT EXISTS idx_trainers_user ON public.trainers(user_id);
CREATE INDEX IF NOT EXISTS idx_trainers_active ON public.trainers(is_active);

-- ============================================
-- PORTAL APP: Trainer Course Assignment Table
-- ============================================
CREATE TABLE IF NOT EXISTS public.trainer_courses (
    id BIGSERIAL PRIMARY KEY,
    trainer_id BIGINT NOT NULL REFERENCES public.trainers(id) ON DELETE CASCADE,
    course_id BIGINT NOT NULL REFERENCES public.courses(id) ON DELETE CASCADE,
    batch_id BIGINT REFERENCES public.batches(id) ON DELETE CASCADE,
    schedule VARCHAR(15) CHECK (schedule IN ('weekend', 'weekdays', '1_month')),
    assigned_at TIMESTAMPTZ DEFAULT NOW(),
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(trainer_id, course_id, batch_id)
);

-- Indexes for trainer course assignments
CREATE INDEX IF NOT EXISTS idx_trainer_courses_trainer ON public.trainer_courses(trainer_id);
CREATE INDEX IF NOT EXISTS idx_trainer_courses_course ON public.trainer_courses(course_id);
CREATE INDEX IF NOT EXISTS idx_trainer_courses_batch ON public.trainer_courses(batch_id);
CREATE INDEX IF NOT EXISTS idx_trainer_courses_active ON public.trainer_courses(is_active);

-- ============================================
-- PORTAL APP: Lecture Table
-- ============================================
CREATE TABLE IF NOT EXISTS public.lectures (
    id BIGSERIAL PRIMARY KEY,
    trainer_course_id BIGINT NOT NULL REFERENCES public.trainer_courses(id) ON DELETE CASCADE,
    lecture_number INTEGER NOT NULL CHECK (lecture_number >= 1),
    date DATE NOT NULL,
    start_time TIME NOT NULL,
    end_time TIME NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(trainer_course_id, lecture_number)
);

-- Indexes for lecture lookups
CREATE INDEX IF NOT EXISTS idx_lectures_trainer_course ON public.lectures(trainer_course_id);
CREATE INDEX IF NOT EXISTS idx_lectures_date ON public.lectures(date);
CREATE INDEX IF NOT EXISTS idx_lectures_number ON public.lectures(lecture_number);

-- ============================================
-- PORTAL APP: Attendance Table
-- ============================================
CREATE TABLE IF NOT EXISTS public.attendances (
    id BIGSERIAL PRIMARY KEY,
    lecture_id BIGINT NOT NULL REFERENCES public.lectures(id) ON DELETE CASCADE,
    student_id BIGINT NOT NULL REFERENCES public.students(id) ON DELETE CASCADE,
    status VARCHAR(10) DEFAULT 'present' CHECK (status IN ('present', 'absent')),
    marked_by_id BIGINT NOT NULL REFERENCES public.trainers(id) ON DELETE CASCADE,
    marked_at TIMESTAMPTZ DEFAULT NOW(),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(lecture_id, student_id)
);

-- Indexes for attendance lookups
CREATE INDEX IF NOT EXISTS idx_attendances_lecture ON public.attendances(lecture_id);
CREATE INDEX IF NOT EXISTS idx_attendances_student ON public.attendances(student_id);
CREATE INDEX IF NOT EXISTS idx_attendances_marked_by ON public.attendances(marked_by_id);
CREATE INDEX IF NOT EXISTS idx_attendances_status ON public.attendances(status);

-- ============================================
-- PORTAL APP: Attendance Report Table
-- ============================================
CREATE TABLE IF NOT EXISTS public.attendance_reports (
    id BIGSERIAL PRIMARY KEY,
    report_type VARCHAR(20) NOT NULL CHECK (report_type IN ('course', 'batch', 'student', 'trainer')),
    title VARCHAR(200) NOT NULL,
    description TEXT DEFAULT '',
    file_path VARCHAR(500) DEFAULT '',
    generated_by_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    generated_at TIMESTAMPTZ DEFAULT NOW(),
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Indexes for report lookups
CREATE INDEX IF NOT EXISTS idx_attendance_reports_type ON public.attendance_reports(report_type);
CREATE INDEX IF NOT EXISTS idx_attendance_reports_generated_by ON public.attendance_reports(generated_by_id);
CREATE INDEX IF NOT EXISTS idx_attendance_reports_generated_at ON public.attendance_reports(generated_at DESC);

-- ============================================
-- PORTAL APP: Trainer Weekly Feedback Table
-- ============================================
CREATE TABLE IF NOT EXISTS public.trainer_weekly_feedbacks (
    id BIGSERIAL PRIMARY KEY,
    trainer_course_id BIGINT NOT NULL REFERENCES public.trainer_courses(id) ON DELETE CASCADE,
    trainer_id BIGINT NOT NULL REFERENCES public.trainers(id) ON DELETE CASCADE,
    week_start DATE NOT NULL, -- ISO week start (Monday)
    week_end DATE NOT NULL,   -- ISO week end (Sunday)
    classes_required SMALLINT DEFAULT 3 CHECK (classes_required >= 0), -- 3 for weekdays, 2 for weekend
    classes_held SMALLINT DEFAULT 0 CHECK (classes_held >= 0),
    force_open BOOLEAN DEFAULT FALSE, -- Force modal to open regardless of classes held
    status VARCHAR(10) DEFAULT 'pending' CHECK (status IN ('pending', 'submitted')),
    submitted_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(trainer_course_id, week_start)
);

-- Indexes for feedback lookups
CREATE INDEX IF NOT EXISTS idx_trainer_weekly_feedbacks_trainer_course ON public.trainer_weekly_feedbacks(trainer_course_id);
CREATE INDEX IF NOT EXISTS idx_trainer_weekly_feedbacks_trainer ON public.trainer_weekly_feedbacks(trainer_id);
CREATE INDEX IF NOT EXISTS idx_trainer_weekly_feedbacks_week_start ON public.trainer_weekly_feedbacks(week_start DESC);
CREATE INDEX IF NOT EXISTS idx_trainer_weekly_feedbacks_status ON public.trainer_weekly_feedbacks(status);

-- ============================================
-- PORTAL APP: Trainer Question Table
-- ============================================
CREATE TABLE IF NOT EXISTS public.trainer_questions (
    id BIGSERIAL PRIMARY KEY,
    feedback_id BIGINT NOT NULL REFERENCES public.trainer_weekly_feedbacks(id) ON DELETE CASCADE,
    question_text VARCHAR(255) NOT NULL,
    "order" SMALLINT DEFAULT 1 CHECK ("order" >= 1),
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Indexes for question lookups
CREATE INDEX IF NOT EXISTS idx_trainer_questions_feedback ON public.trainer_questions(feedback_id);
CREATE INDEX IF NOT EXISTS idx_trainer_questions_order ON public.trainer_questions("order");

-- ============================================
-- TRIGGERS: Auto-update updated_at timestamp
-- ============================================
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Apply trigger to all tables with updated_at column
DO $$
DECLARE
    t text;
BEGIN
    FOR t IN 
        SELECT c.table_name 
        FROM information_schema.columns c
        JOIN information_schema.tables t ON c.table_name = t.table_name AND c.table_schema = t.table_schema
        WHERE c.column_name = 'updated_at' 
        AND c.table_schema = 'public'
        AND t.table_type = 'BASE TABLE'
    LOOP
        EXECUTE format('
            DROP TRIGGER IF EXISTS update_%I_updated_at ON public.%I;
            CREATE TRIGGER update_%I_updated_at
            BEFORE UPDATE ON public.%I
            FOR EACH ROW
            EXECUTE FUNCTION update_updated_at_column();
        ', t, t, t, t);
    END LOOP;
END $$;

-- ============================================
-- ROW LEVEL SECURITY (RLS) POLICIES
-- ============================================

-- Enable RLS on all tables
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.courses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.csr_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.batches ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.students ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.student_courses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.invoice_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.student_invoices ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.trainers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.trainer_courses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.lectures ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.attendances ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.attendance_reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.trainer_weekly_feedbacks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.trainer_questions ENABLE ROW LEVEL SECURITY;

-- ============================================
-- RLS POLICIES: Admin (staff) users can access everything
-- ============================================

-- Users table policies
DROP POLICY IF EXISTS "Admin users can view all users" ON public.users;
CREATE POLICY "Admin users can view all users" ON public.users
    FOR SELECT USING (
        EXISTS (SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND u.is_staff = TRUE)
    );

DROP POLICY IF EXISTS "Users can view their own profile" ON public.users;
CREATE POLICY "Users can view their own profile" ON public.users
    FOR SELECT USING (id = auth.uid());

DROP POLICY IF EXISTS "Admin users can manage users" ON public.users;
CREATE POLICY "Admin users can manage users" ON public.users
    FOR ALL USING (
        EXISTS (SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND u.is_staff = TRUE)
    );

-- Courses policies (read access for all authenticated, write for admin)
DROP POLICY IF EXISTS "Authenticated users can view courses" ON public.courses;
CREATE POLICY "Authenticated users can view courses" ON public.courses
    FOR SELECT USING (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "Admin users can manage courses" ON public.courses;
CREATE POLICY "Admin users can manage courses" ON public.courses
    FOR ALL USING (
        EXISTS (SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND u.is_staff = TRUE)
    );

-- CSR Profiles policies
DROP POLICY IF EXISTS "CSR can view own profile" ON public.csr_profiles;
CREATE POLICY "CSR can view own profile" ON public.csr_profiles
    FOR SELECT USING (user_id = auth.uid());

DROP POLICY IF EXISTS "Admin users can manage CSR profiles" ON public.csr_profiles;
CREATE POLICY "Admin users can manage CSR profiles" ON public.csr_profiles
    FOR ALL USING (
        EXISTS (SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND u.is_staff = TRUE)
    );

-- Batches policies
DROP POLICY IF EXISTS "Authenticated users can view batches" ON public.batches;
CREATE POLICY "Authenticated users can view batches" ON public.batches
    FOR SELECT USING (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "Admin and CSR can manage batches" ON public.batches;
CREATE POLICY "Admin and CSR can manage batches" ON public.batches
    FOR ALL USING (
        EXISTS (SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND u.is_staff = TRUE)
        OR EXISTS (SELECT 1 FROM public.csr_profiles c WHERE c.user_id = auth.uid())
    );

-- Students policies
DROP POLICY IF EXISTS "Authenticated users can view students" ON public.students;
CREATE POLICY "Authenticated users can view students" ON public.students
    FOR SELECT USING (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "Admin and CSR can manage students" ON public.students;
CREATE POLICY "Admin and CSR can manage students" ON public.students
    FOR ALL USING (
        EXISTS (SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND u.is_staff = TRUE)
        OR EXISTS (SELECT 1 FROM public.csr_profiles c WHERE c.user_id = auth.uid())
    );

-- Student Courses junction table policies
DROP POLICY IF EXISTS "Authenticated users can view student courses" ON public.student_courses;
CREATE POLICY "Authenticated users can view student courses" ON public.student_courses
    FOR SELECT USING (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "Admin and CSR can manage student courses" ON public.student_courses;
CREATE POLICY "Admin and CSR can manage student courses" ON public.student_courses
    FOR ALL USING (
        EXISTS (SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND u.is_staff = TRUE)
        OR EXISTS (SELECT 1 FROM public.csr_profiles c WHERE c.user_id = auth.uid())
    );

-- Invoice Settings policies
DROP POLICY IF EXISTS "CSR can view own invoice settings" ON public.invoice_settings;
CREATE POLICY "CSR can view own invoice settings" ON public.invoice_settings
    FOR SELECT USING (
        EXISTS (SELECT 1 FROM public.csr_profiles c WHERE c.id = csr_id AND c.user_id = auth.uid())
    );

DROP POLICY IF EXISTS "Admin can manage all invoice settings" ON public.invoice_settings;
CREATE POLICY "Admin can manage all invoice settings" ON public.invoice_settings
    FOR ALL USING (
        EXISTS (SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND u.is_staff = TRUE)
    );

DROP POLICY IF EXISTS "CSR can manage own invoice settings" ON public.invoice_settings;
CREATE POLICY "CSR can manage own invoice settings" ON public.invoice_settings
    FOR ALL USING (
        EXISTS (SELECT 1 FROM public.csr_profiles c WHERE c.id = csr_id AND c.user_id = auth.uid())
    );

-- Student Invoices policies
DROP POLICY IF EXISTS "Authenticated users can view student invoices" ON public.student_invoices;
CREATE POLICY "Authenticated users can view student invoices" ON public.student_invoices
    FOR SELECT USING (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "Admin and CSR can manage student invoices" ON public.student_invoices;
CREATE POLICY "Admin and CSR can manage student invoices" ON public.student_invoices
    FOR ALL USING (
        EXISTS (SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND u.is_staff = TRUE)
        OR EXISTS (SELECT 1 FROM public.csr_profiles c WHERE c.user_id = auth.uid())
    );

-- Trainers policies
DROP POLICY IF EXISTS "Trainer can view own profile" ON public.trainers;
CREATE POLICY "Trainer can view own profile" ON public.trainers
    FOR SELECT USING (user_id = auth.uid());

DROP POLICY IF EXISTS "Admin users can view all trainers" ON public.trainers;
CREATE POLICY "Admin users can view all trainers" ON public.trainers
    FOR SELECT USING (
        EXISTS (SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND u.is_staff = TRUE)
    );

DROP POLICY IF EXISTS "Admin users can manage trainers" ON public.trainers;
CREATE POLICY "Admin users can manage trainers" ON public.trainers
    FOR ALL USING (
        EXISTS (SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND u.is_staff = TRUE)
    );

-- Trainer Courses policies
DROP POLICY IF EXISTS "Trainer can view own course assignments" ON public.trainer_courses;
CREATE POLICY "Trainer can view own course assignments" ON public.trainer_courses
    FOR SELECT USING (
        EXISTS (SELECT 1 FROM public.trainers t WHERE t.id = trainer_id AND t.user_id = auth.uid())
    );

DROP POLICY IF EXISTS "Admin users can view all trainer courses" ON public.trainer_courses;
CREATE POLICY "Admin users can view all trainer courses" ON public.trainer_courses
    FOR SELECT USING (
        EXISTS (SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND u.is_staff = TRUE)
    );

DROP POLICY IF EXISTS "Admin users can manage trainer courses" ON public.trainer_courses;
CREATE POLICY "Admin users can manage trainer courses" ON public.trainer_courses
    FOR ALL USING (
        EXISTS (SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND u.is_staff = TRUE)
    );

-- Lectures policies
DROP POLICY IF EXISTS "Trainer can view own lectures" ON public.lectures;
CREATE POLICY "Trainer can view own lectures" ON public.lectures
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.trainer_courses tc 
            JOIN public.trainers t ON t.id = tc.trainer_id 
            WHERE tc.id = trainer_course_id AND t.user_id = auth.uid()
        )
    );

DROP POLICY IF EXISTS "Admin users can view all lectures" ON public.lectures;
CREATE POLICY "Admin users can view all lectures" ON public.lectures
    FOR SELECT USING (
        EXISTS (SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND u.is_staff = TRUE)
    );

DROP POLICY IF EXISTS "Trainer can manage own lectures" ON public.lectures;
CREATE POLICY "Trainer can manage own lectures" ON public.lectures
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.trainer_courses tc 
            JOIN public.trainers t ON t.id = tc.trainer_id 
            WHERE tc.id = trainer_course_id AND t.user_id = auth.uid()
        )
    );

DROP POLICY IF EXISTS "Admin users can manage all lectures" ON public.lectures;
CREATE POLICY "Admin users can manage all lectures" ON public.lectures
    FOR ALL USING (
        EXISTS (SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND u.is_staff = TRUE)
    );

-- Attendances policies
DROP POLICY IF EXISTS "Trainer can view own attendances" ON public.attendances;
CREATE POLICY "Trainer can view own attendances" ON public.attendances
    FOR SELECT USING (
        EXISTS (SELECT 1 FROM public.trainers t WHERE t.id = marked_by_id AND t.user_id = auth.uid())
    );

DROP POLICY IF EXISTS "Admin users can view all attendances" ON public.attendances;
CREATE POLICY "Admin users can view all attendances" ON public.attendances
    FOR SELECT USING (
        EXISTS (SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND u.is_staff = TRUE)
    );

DROP POLICY IF EXISTS "Trainer can manage own attendances" ON public.attendances;
CREATE POLICY "Trainer can manage own attendances" ON public.attendances
    FOR ALL USING (
        EXISTS (SELECT 1 FROM public.trainers t WHERE t.id = marked_by_id AND t.user_id = auth.uid())
    );

DROP POLICY IF EXISTS "Admin users can manage all attendances" ON public.attendances;
CREATE POLICY "Admin users can manage all attendances" ON public.attendances
    FOR ALL USING (
        EXISTS (SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND u.is_staff = TRUE)
    );

-- Attendance Reports policies
DROP POLICY IF EXISTS "User can view own reports" ON public.attendance_reports;
CREATE POLICY "User can view own reports" ON public.attendance_reports
    FOR SELECT USING (generated_by_id = auth.uid());

DROP POLICY IF EXISTS "Admin users can view all reports" ON public.attendance_reports;
CREATE POLICY "Admin users can view all reports" ON public.attendance_reports
    FOR SELECT USING (
        EXISTS (SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND u.is_staff = TRUE)
    );

DROP POLICY IF EXISTS "User can create own reports" ON public.attendance_reports;
CREATE POLICY "User can create own reports" ON public.attendance_reports
    FOR INSERT WITH CHECK (generated_by_id = auth.uid());

DROP POLICY IF EXISTS "Admin users can manage all reports" ON public.attendance_reports;
CREATE POLICY "Admin users can manage all reports" ON public.attendance_reports
    FOR ALL USING (
        EXISTS (SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND u.is_staff = TRUE)
    );

-- Trainer Weekly Feedbacks policies
DROP POLICY IF EXISTS "Trainer can view own feedbacks" ON public.trainer_weekly_feedbacks;
CREATE POLICY "Trainer can view own feedbacks" ON public.trainer_weekly_feedbacks
    FOR SELECT USING (
        EXISTS (SELECT 1 FROM public.trainers t WHERE t.id = trainer_id AND t.user_id = auth.uid())
    );

DROP POLICY IF EXISTS "Admin users can view all feedbacks" ON public.trainer_weekly_feedbacks;
CREATE POLICY "Admin users can view all feedbacks" ON public.trainer_weekly_feedbacks
    FOR SELECT USING (
        EXISTS (SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND u.is_staff = TRUE)
    );

DROP POLICY IF EXISTS "Trainer can manage own feedbacks" ON public.trainer_weekly_feedbacks;
CREATE POLICY "Trainer can manage own feedbacks" ON public.trainer_weekly_feedbacks
    FOR ALL USING (
        EXISTS (SELECT 1 FROM public.trainers t WHERE t.id = trainer_id AND t.user_id = auth.uid())
    );

DROP POLICY IF EXISTS "Admin users can manage all feedbacks" ON public.trainer_weekly_feedbacks;
CREATE POLICY "Admin users can manage all feedbacks" ON public.trainer_weekly_feedbacks
    FOR ALL USING (
        EXISTS (SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND u.is_staff = TRUE)
    );

-- Trainer Questions policies
DROP POLICY IF EXISTS "Trainer can view own questions" ON public.trainer_questions;
CREATE POLICY "Trainer can view own questions" ON public.trainer_questions
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.trainer_weekly_feedbacks f
            JOIN public.trainers t ON t.id = f.trainer_id
            WHERE f.id = feedback_id AND t.user_id = auth.uid()
        )
    );

DROP POLICY IF EXISTS "Admin users can view all questions" ON public.trainer_questions;
CREATE POLICY "Admin users can view all questions" ON public.trainer_questions
    FOR SELECT USING (
        EXISTS (SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND u.is_staff = TRUE)
    );

DROP POLICY IF EXISTS "Trainer can manage own questions" ON public.trainer_questions;
CREATE POLICY "Trainer can manage own questions" ON public.trainer_questions
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.trainer_weekly_feedbacks f
            JOIN public.trainers t ON t.id = f.trainer_id
            WHERE f.id = feedback_id AND t.user_id = auth.uid()
        )
    );

DROP POLICY IF EXISTS "Admin users can manage all questions" ON public.trainer_questions;
CREATE POLICY "Admin users can manage all questions" ON public.trainer_questions
    FOR ALL USING (
        EXISTS (SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND u.is_staff = TRUE)
    );

-- ============================================
-- VIEWS: Commonly used data views
-- ============================================

-- View: Course with student count
CREATE OR REPLACE VIEW public.v_courses_with_stats AS
SELECT 
    c.*,
    COALESCE(sc.student_count, 0) as student_count
FROM public.courses c
LEFT JOIN (
    SELECT course_id, COUNT(*) as student_count
    FROM public.student_courses
    GROUP BY course_id
) sc ON sc.course_id = c.id;

-- View: Trainer with assignment stats
CREATE OR REPLACE VIEW public.v_trainers_with_stats AS
SELECT 
    t.*,
    u.username,
    u.email,
    COALESCE(tc.course_count, 0) as assigned_courses_count
FROM public.trainers t
JOIN public.users u ON u.id = t.user_id
LEFT JOIN (
    SELECT trainer_id, COUNT(*) as course_count
    FROM public.trainer_courses
    WHERE is_active = TRUE
    GROUP BY trainer_id
) tc ON tc.trainer_id = t.id;

-- View: Trainer Course with progress
CREATE OR REPLACE VIEW public.v_trainer_courses_with_progress AS
SELECT 
    tc.*,
    t.name as trainer_name,
    c.name as course_name,
    c.duration as course_duration,
    b.batch_number,
    CASE 
        WHEN c.duration LIKE '%1_month%' THEN 12 
        ELSE 24 
    END as total_lectures,
    COALESCE(lc.completed_lectures, 0) as completed_lectures,
    CASE 
        WHEN (CASE WHEN c.duration LIKE '%1_month%' THEN 12 ELSE 24 END) = 0 THEN 0
        ELSE ROUND(
            (COALESCE(lc.completed_lectures, 0)::DECIMAL / 
            (CASE WHEN c.duration LIKE '%1_month%' THEN 12 ELSE 24 END)) * 100, 1
        )
    END as progress_percentage
FROM public.trainer_courses tc
JOIN public.trainers t ON t.id = tc.trainer_id
JOIN public.courses c ON c.id = tc.course_id
LEFT JOIN public.batches b ON b.id = tc.batch_id
LEFT JOIN (
    SELECT l.trainer_course_id, COUNT(DISTINCT l.id) as completed_lectures
    FROM public.lectures l
    WHERE EXISTS (SELECT 1 FROM public.attendances a WHERE a.lecture_id = l.id)
    GROUP BY l.trainer_course_id
) lc ON lc.trainer_course_id = tc.id;

-- View: Student with attendance stats
CREATE OR REPLACE VIEW public.v_students_with_attendance AS
SELECT 
    s.*,
    b.batch_number,
    COALESCE(att.total_classes, 0) as total_classes,
    COALESCE(att.present_count, 0) as present_count,
    COALESCE(att.absent_count, 0) as absent_count,
    CASE 
        WHEN COALESCE(att.total_classes, 0) = 0 THEN 0
        ELSE ROUND((COALESCE(att.present_count, 0)::DECIMAL / att.total_classes) * 100, 1)
    END as attendance_percentage
FROM public.students s
JOIN public.batches b ON b.id = s.batch_id
LEFT JOIN (
    SELECT 
        student_id,
        COUNT(*) as total_classes,
        SUM(CASE WHEN status = 'present' THEN 1 ELSE 0 END) as present_count,
        SUM(CASE WHEN status = 'absent' THEN 1 ELSE 0 END) as absent_count
    FROM public.attendances
    GROUP BY student_id
) att ON att.student_id = s.id;

-- ============================================
-- FUNCTIONS: Helper functions
-- ============================================

-- Function: Get next invoice serial number for CSR
CREATE OR REPLACE FUNCTION get_next_invoice_number(p_csr_id BIGINT)
RETURNS INTEGER AS $$
DECLARE
    v_serial INTEGER;
BEGIN
    UPDATE public.invoice_settings
    SET current_serial_number = current_serial_number + 1,
        updated_at = NOW()
    WHERE csr_id = p_csr_id
    RETURNING current_serial_number INTO v_serial;
    
    RETURN v_serial;
END;
$$ LANGUAGE plpgsql;

-- Function: Calculate student remaining balance
CREATE OR REPLACE FUNCTION calculate_student_balance(p_student_id BIGINT)
RETURNS INTEGER AS $$
DECLARE
    v_student RECORD;
BEGIN
    SELECT payment_status, second_installment INTO v_student
    FROM public.students WHERE id = p_student_id;
    
    IF v_student.payment_status = 'paid' THEN
        RETURN 0;
    ELSE
        RETURN v_student.second_installment;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- ============================================
-- COMMENTS: Table and column documentation
-- ============================================

COMMENT ON TABLE public.users IS 'User accounts linked to Supabase Auth';
COMMENT ON TABLE public.courses IS 'Available courses in the system';
COMMENT ON TABLE public.csr_profiles IS 'Customer Service Representative profiles';
COMMENT ON TABLE public.batches IS 'Student batches/cohorts';
COMMENT ON TABLE public.students IS 'Student records with enrollment and payment info';
COMMENT ON TABLE public.student_courses IS 'Many-to-many relationship between students and courses';
COMMENT ON TABLE public.invoice_settings IS 'CSR-specific invoice configuration';
COMMENT ON TABLE public.student_invoices IS 'Invoice tracking for students';
COMMENT ON TABLE public.trainers IS 'Trainer profiles linked to users';
COMMENT ON TABLE public.trainer_courses IS 'Course assignments to trainers';
COMMENT ON TABLE public.lectures IS 'Individual lecture sessions';
COMMENT ON TABLE public.attendances IS 'Student attendance records per lecture';
COMMENT ON TABLE public.attendance_reports IS 'Generated attendance reports';
COMMENT ON TABLE public.trainer_weekly_feedbacks IS 'Weekly feedback submissions from trainers';
COMMENT ON TABLE public.trainer_questions IS 'Questions within trainer feedback submissions';

-- ============================================
-- END OF SCHEMA
-- ============================================
