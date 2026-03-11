require('dotenv').config();
const { createClient } = require('@supabase/supabase-js');

const supabaseUrl = process.env.SUPABASE_URL;
const supabaseKey = process.env.SUPABASE_KEY;

if (!supabaseUrl || !supabaseKey) {
    console.error('Error: SUPABASE_URL or SUPABASE_KEY is missing in .env');
    console.log('URL present:', !!supabaseUrl);
    console.log('Key present:', !!supabaseKey);
    process.exit(1);
}

console.log(`Using URL: ${supabaseUrl}`);
console.log(`Using Key: ${supabaseKey.substring(0, 10)}... (truncated)`);

const supabase = createClient(supabaseUrl, supabaseKey);

async function testConnection() {
    console.log('Testing connection to Supabase...');
    try {
        const { data, error } = await supabase.from('users').select('count', { count: 'exact', head: true });

        if (error) {
            throw error;
        }

        console.log('Connection successful!');
        console.log(`Found ${data === null ? 0 : 'some'} users (HEAD request). Table "users" exists.`);
    } catch (err) {
        console.error('Connection failed full error:', err);
        if (err.code === 'PGRST204') {
            console.error('Hint: Did you run the schema.sql in Supabase SQL Editor? The "users" table was not found.');
        }
        process.exit(1);
    }
}

testConnection();
