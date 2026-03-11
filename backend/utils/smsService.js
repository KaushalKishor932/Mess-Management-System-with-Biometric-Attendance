const axios = require('axios');

// Placeholder for Fast2SMS or MSG91
const sendSMS = async (phoneNumber, message) => {
    // In production, use process.env.SMS_API_KEY
    console.log(`[SMS-STUB] To: ${phoneNumber} | Msg: ${message}`);

    // Example implementation for Fast2SMS
    /*
    try {
      await axios.post('https://www.fast2sms.com/dev/bulkV2', {
        route: 'v3',
        sender_id: 'TXTIND',
        message: message,
        language: 'english',
        flash: 0,
        numbers: phoneNumber,
      }, {
        headers: {
          "authorization": process.env.SMS_API_KEY
        }
      });
    } catch (err) {
      console.error('SMS Failed:', err.message);
    }
    */
};

module.exports = { sendSMS };
