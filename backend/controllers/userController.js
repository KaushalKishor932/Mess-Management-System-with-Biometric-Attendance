const { createClient } = require('@supabase/supabase-js');
const bcrypt = require('bcrypt');
const supabase = createClient(process.env.SUPABASE_URL, process.env.SUPABASE_KEY);

const createUser = async (req, res) => {
    // Only Admin can create users
    const { fullName, email, phone, role, password } = req.body;

    // Encrypt Phone (Basic substitute for real encryption logic often needed)
    // For now, we store plain or hashed. In real secure app, use crypto library.
    // const phonerEncypted = crypto...

    try {
        const hashedPassword = await bcrypt.hash(password, 10);

        const { data, error } = await supabase.from('users').insert({
            full_name: fullName,
            email: email,
            phone_encrypted: phone, // Storing as is for demo, implies encryption
            role: role,
            password_hash: hashedPassword,
            requires_password_reset: true
        }).select();

        if (error) throw error;

        res.status(201).json({ message: 'User created successfully', user: data[0] });

    } catch (err) {
        res.status(500).json({ error: err.message });
    }
};

const registerFace = async (req, res) => {
    const { embedding } = req.body;
    // Embedding should be a JSON array of numbers or similar structure

    try {
        const { error } = await supabase
            .from('users')
            .update({ face_embedding: embedding })
            .eq('id', req.user.id);

        if (error) throw error;

        res.json({ message: 'Face registered successfully' });

    } catch (err) {
        console.error(err);
        res.status(500).json({ error: 'Failed to register face', details: err.message });
    }
};

const getEmbedding = async (req, res) => {
    try {
        const { data, error } = await supabase
            .from('users')
            .select('face_embedding')
            .eq('id', req.params.id)
            .single();

        if (error) throw error;

        if (!data || !data.face_embedding) {
            return res.status(404).json({ error: 'Face not registered for this user' });
        }

        res.json({ embedding: data.face_embedding });
    } catch (err) {
        res.status(500).json({ error: 'Failed to retrieve embedding' });
    }
};

module.exports = { createUser, registerFace, getEmbedding };
