const { createClient } = require('@supabase/supabase-js');
const supabase = createClient(process.env.SUPABASE_URL, process.env.SUPABASE_KEY);

const getSalary = async (req, res) => {
    try {
        const { data, error } = await supabase
            .from('calculate_remaining_salary')
            .select('*')
            .eq('user_id', req.user.id)
            .single();

        if (error) throw error;
        res.json(data);
    } catch (err) {
        res.status(500).json({ error: 'Failed to retrieve salary data' });
    }
};

const getBill = async (req, res) => {
    const BASE_RATE = 3000; // Monthly Base Rate
    const DAILY_REBATE = 100; // Rebate per approved leave day

    try {
        // Count approved leaves for current month
        const startOfMonth = new Date();
        startOfMonth.setDate(1);
        const startStr = startOfMonth.toISOString().split('T')[0];

        const { count, error } = await supabase
            .from('leaves')
            .select('*', { count: 'exact', head: true })
            .eq('user_id', req.user.id)
            .eq('status', 'approved')
            .gte('date', startStr);

        if (error) throw error;

        const rebate = count * DAILY_REBATE;
        const finalBill = Math.max(0, BASE_RATE - rebate);

        res.json({
            baseRate: BASE_RATE,
            approvedLeaves: count,
            rebate: rebate,
            finalBill: finalBill,
            month: startOfMonth.toLocaleString('default', { month: 'long' })
        });

    } catch (err) {
        res.status(500).json({ error: 'Failed to calculate bill' });
    }
};

const requestLeave = async (req, res) => {
    const { date, reason } = req.body;

    // Validate date format YYYY-MM-DD
    const dateRegex = /^\d{4}-\d{2}-\d{2}$/;
    if (!date || !dateRegex.test(date)) {
        return res.status(400).json({ error: 'Invalid date format. Use YYYY-MM-DD.' });
    }

    try {
        const { error } = await supabase.from('leaves').insert({
            user_id: req.user.id,
            date: date,
            reason: reason
        });
        if (error) throw error;
        res.json({ message: 'Leave requested successfully' });
    } catch (err) {
        res.status(500).json({ error: 'Failed to request leave' });
    }
}

module.exports = { getSalary, getBill, requestLeave };
