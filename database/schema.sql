-- Enable Row Level Security
-- ALTER DATABASE postgres SET "app.jwt_secret" TO 'your-super-secret-jwt-token-with-at-least-32-characters-long';

-- USERS TABLE
CREATE TABLE public.users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    full_name TEXT NOT NULL,
    role TEXT CHECK (role IN ('student', 'staff', 'admin')) NOT NULL,
    email TEXT UNIQUE,
    phone_encrypted TEXT UNIQUE NOT NULL, -- Encrypted Phone Number
    password_hash TEXT NOT NULL,
    face_embedding VECTOR(128), -- Google ML Kit Embeddings
    device_uuid TEXT, -- For Admin Device Lock
    requires_password_reset BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;

-- ATTENDANCE LOGS
CREATE TABLE public.attendance_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES public.users(id) NOT NULL,
    scan_time TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    meal_type TEXT CHECK (meal_type IN ('breakfast', 'lunch', 'dinner')) NOT NULL,
    date DATE DEFAULT CURRENT_DATE,
    method TEXT CHECK (method IN ('qr', 'face', 'manual')) NOT NULL,
    UNIQUE(user_id, date, meal_type) -- Composite Key to prevent double scanning
);
ALTER TABLE public.attendance_logs ENABLE ROW LEVEL SECURITY;

-- BILLING / PAYROLL RECORDS
CREATE TABLE public.billing_records (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES public.users(id) NOT NULL,
    type TEXT CHECK (type IN ('bill', 'salary_payment', 'salary_advance')) NOT NULL,
    amount NUMERIC(10, 2) CHECK (amount >= 0) NOT NULL,
    description TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    processed_by UUID REFERENCES public.users(id) -- Admin who processed this
);
ALTER TABLE public.billing_records ENABLE ROW LEVEL SECURITY;

-- LEAVE REQUESTS
CREATE TABLE public.leaves (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES public.users(id) NOT NULL,
    date DATE NOT NULL,
    status TEXT CHECK (status IN ('pending', 'approved', 'rejected')) DEFAULT 'pending',
    reason TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(user_id, date)
);
ALTER TABLE public.leaves ENABLE ROW LEVEL SECURITY;

-- IMMUTABLE AUDIT LOGS
CREATE TABLE public.shadow_audit_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    table_name TEXT NOT NULL,
    operation TEXT NOT NULL,
    old_data JSONB,
    new_data JSONB,
    changed_by UUID DEFAULT auth.uid(),
    changed_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
ALTER TABLE public.shadow_audit_logs ENABLE ROW LEVEL SECURITY;

-- SALARY CALCULATION VIEW
CREATE OR REPLACE VIEW public.calculate_remaining_salary AS
SELECT 
    u.id AS user_id,
    u.full_name,
    COALESCE(attendance.days_present, 0) * 500 AS total_earned, -- Assuming 500 daily wage
    COALESCE(advances.total_advances, 0) AS total_advances,
    (COALESCE(attendance.days_present, 0) * 500) - COALESCE(advances.total_advances, 0) AS remaining_salary
FROM public.users u
LEFT JOIN (
    SELECT user_id, COUNT(*) AS days_present 
    FROM public.attendance_logs 
    GROUP BY user_id
) attendance ON u.id = attendance.user_id
LEFT JOIN (
    SELECT user_id, SUM(amount) AS total_advances 
    FROM public.billing_records 
    WHERE type = 'salary_advance'
    GROUP BY user_id
) advances ON u.id = advances.user_id
WHERE u.role = 'staff';

-- RLS POLICIES
-- Students/Staff can only view their own data
CREATE POLICY "Users can view own profile" ON public.users
    FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can view own attendance" ON public.attendance_logs
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can view own billing" ON public.billing_records
    FOR SELECT USING (auth.uid() = user_id);

-- Admins have full access (Assuming app metadata role is 'admin' or checked via a generic function)
-- For simplicity in this script, we'll assume a custom claim or just check the users table (less secure in pure RLS without custom claims, but standard for starter logic)
-- A more robust way is using Supabase Custom Claims. Here we will use a placeholder for Admin check.
CREATE POLICY "Admins have full access" ON public.users
    FOR ALL USING (EXISTS (SELECT 1 FROM public.users WHERE id = auth.uid() AND role = 'admin'));

-- AUDIT TRIGGER FUNCTION
CREATE OR REPLACE FUNCTION audit_trigger_func()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.shadow_audit_logs (table_name, operation, old_data, new_data, changed_by)
    VALUES (TG_TABLE_NAME, TG_OP, to_jsonb(OLD), to_jsonb(NEW), auth.uid());
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- APPLY TRIGGERS
CREATE TRIGGER audit_users
AFTER UPDATE OR DELETE ON public.users
FOR EACH ROW EXECUTE FUNCTION audit_trigger_func();

CREATE TRIGGER audit_billing
AFTER INSERT OR UPDATE OR DELETE ON public.billing_records
FOR EACH ROW EXECUTE FUNCTION audit_trigger_func();

-- ATOMIC ATTENDANCE FUNCTION (RPC)
CREATE OR REPLACE FUNCTION mark_attendance_atomic(p_user_id UUID, p_meal_type TEXT, p_method TEXT)
RETURNS JSONB AS $$
DECLARE
    v_exists BOOLEAN;
BEGIN
    -- Check if already exists
    SELECT EXISTS(SELECT 1 FROM public.attendance_logs WHERE user_id = p_user_id AND date = CURRENT_DATE AND meal_type = p_meal_type)
    INTO v_exists;

    IF v_exists THEN
        RETURN jsonb_build_object('success', false, 'message', 'Attendance already marked for this meal.');
    END IF;

    -- Insert
    INSERT INTO public.attendance_logs (user_id, meal_type, method)
    VALUES (p_user_id, p_meal_type, p_method);

    RETURN jsonb_build_object('success', true, 'message', 'Attendance marked successfully.');
EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object('success', false, 'message', SQLERRM);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
