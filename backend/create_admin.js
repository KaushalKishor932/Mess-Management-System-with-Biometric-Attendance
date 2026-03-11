require('dotenv').config();
const { createClient } = require('@supabase/supabase-js');
const bcrypt = require('bcrypt');

const supabase = createClient(process.env.SUPABASE_URL, process.env.SUPABASE_KEY);

async function createAdmin() {
    const email = 'admin@example.com';
    const password = 'admin123'; // Default password
    const hashedPassword = await bcrypt.hash(password, 10);

    console.log(`Creating Admin: ${email}`);

    try {
        // Check if user exists
        const { data: existingUser } = await supabase
            .from('users')
            .select('*')
            .eq('email', email)
            .single();

        if (existingUser) {
            console.log('Admin user already exists.');
            return;
        }

        const { data, error } = await supabase
            .from('users')
            .insert({
                full_name: 'System Admin',
                email: email,
                password_hash: hashedPassword,
                role: 'admin',
                phone_encrypted: '0000000000',
                requires_password_reset: false
            })
            .select();

        if (error) {
            console.error('Error creating admin:', error.message);
        } else {
            console.log('Admin user created successfully!');
            console.log('Email:', email);
            console.log('Password:', password);
            console.log('Password:', password);
            console.log('-----------------------------------');
            console.log('Admin user ready for use.');
        }

    } catch (err) {
        console.error('Unexpected error:', err);
    }
}

createAdmin();
