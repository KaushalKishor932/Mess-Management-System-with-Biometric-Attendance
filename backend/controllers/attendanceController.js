const { createClient } = require('@supabase/supabase-js');
const supabase = createClient(process.env.SUPABASE_URL, process.env.SUPABASE_KEY);

const markAttendance = async (req, res) => {
    const { user_id, meal_type, method } = req.body;

    // Basic Validation
    if (!user_id && req.user.role === 'admin') {
        return res.status(400).json({ error: 'User ID is required for manual/face entry' });
    }
    if (!['qr', 'face', 'manual'].includes(method)) {
        return res.status(400).json({ error: 'Invalid attendance method' });
    }
    if (!['breakfast', 'lunch', 'dinner'].includes(meal_type)) {
        return res.status(400).json({ error: 'Invalid meal type' });
    }

    // If method is 'manual', ensure it's an Admin
    if (method === 'manual' && req.user.role !== 'admin') {
        return res.status(403).json({ error: 'Manual attendance requires Admin privileges' });
    }

    // If method is 'qr' or 'face', ensure the authenticated user is marking for themselves 
    // OR it's being marked by an Admin/System. 
    // In SHMMS, the student scans the QR (User initiates) OR Admin scans student face (Admin initiates).
    // For 'face', usually it's a kiosk mode or admin app.
    // For 'qr', student scans a static QR code, so the request comes from Student's phone.

    const targetUserId = (req.user.role === 'admin' && user_id) ? user_id : req.user.id;
    const today = new Date().toISOString().split('T')[0];

    try {
        // Attempt Insert directly. 
        // RELIES ON UNIQUE INDEX on (user_id, date, meal_type)
        const { error } = await supabase
            .from('attendance')
            .insert({
                user_id: targetUserId,
                date: today,
                meal_type: meal_type,
                method: method,
                timestamp: new Date().toISOString()
            });

        if (error) {
            // Check for Postgres Unique Violation Code usually 23505
            if (error.code === '23505') {
                return res.status(409).json({ error: `Attendance already marked for ${meal_type} today.` });
            }
            throw error;
        }

        res.json({ message: 'Attendance marked successfully' });

    } catch (err) {
        console.error(err);
        res.status(500).json({ error: 'Attendance marking failed', details: err.message });
    }
};

module.exports = { markAttendance };
