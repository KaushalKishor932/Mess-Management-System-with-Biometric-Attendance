# Smart Hybrid Mess Management System (SHMMS)

A secure, full-stack mess management system with a Flutter mobile app and Node.js backend.

## 🚀 Getting Started

### Prerequisites
- **Node.js**: v16+
- **Flutter SDK**: Latest Stable
- **Android Studio**: For mobile development
- **Supabase Account**: For database

### 1. Backend Setup (Node.js)
1. Navigate to `backend/`:
   ```bash
   cd backend
   ```
2. Install dependencies:
   ```bash
   npm install
   ```
3. Configure `.env`:
   - Copy the `.env.example` or create `.env` with your Supabase URL, Key, and JWT Secret.
4. Start the server:
   ```bash
   npm start
   ```

### 2. Frontend Setup (Flutter / Android Studio)
The project is now configured as a Flutter project at the root level.

1. **Open in Android Studio**:
   - Open Android Studio.
   - Select **Open** and choose the root `Mess_Attendance_System` folder.
   - It should be recognized as a Flutter project.

2. **Install Dependencies**:
   ```bash
   flutter pub get
   ```

3. **Run the App**:
   - Create a Virtual Device (AVD) or connect a physical device.
   - Click **Run** (Green Arrow) in Android Studio.

### 3. Database Setup
- Run the SQL scripts in `database/` in your Supabase SQL Editor to set up tables and policies.

## Features
- **Admin**: QR/Face Scan Attendance, Device Lock, Offline Sync.
- **Student**: Digital ID, Bill View, Leave Requests.
- **Security**: Liveness Detection, Audit Logs, JWT Auth.
