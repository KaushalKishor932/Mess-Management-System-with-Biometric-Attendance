import 'package:flutter/material.dart';
import '../config.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../services/auth_service.dart';
import '../services/offline_service.dart';
import 'login_screen.dart';
import 'qr_scanner_screen.dart';
import 'face_scan_screen.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final _authService = AuthService();
  final _storage = const FlutterSecureStorage();
  String _statusMessage = 'Welcome, Admin';
  String _selectedMeal = 'lunch';

  Future<void> _logout() async {
    await _authService.logout();
    if(!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );
  }

  Future<void> _scanQR() async {
    final code = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const QRScannerScreen()),
    );

    if (code != null) {
      _markAttendance(code, 'qr');
    }
  }

  final OfflineService _offlineService = OfflineService();
  
  // ... inside _markAttendance check connectivity
  Future<void> _markAttendance(String userId, String method) async {
    setState(() => _statusMessage = 'Marking attendance...');
    
    final token = await _storage.read(key: 'jwt_token');
    final mealType = _selectedMeal; 

    try {
      final response = await http.post(
        Uri.parse('${Config.baseUrl}/attendance/mark'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'user_id': userId,
          'meal_type': mealType,
          'method': method,
        }),
      );
      
      // ... handle success
      final data = jsonDecode(response.body);
       setState(() {
        if (response.statusCode == 200) {
           _statusMessage = 'Success: ${data['message']}';
        } else {
           _statusMessage = 'Error: ${data['error'] ?? data['message']}';
        }
      });

    } catch (e) {
      // Network Error -> Save Offline
      debugPrint("Network error: $e. Saving offline.");
      await _offlineService.saveAttendance(userId, mealType, method);
      final count = await _offlineService.getPendingCount();
       if (mounted) {
         setState(() => _statusMessage = 'Offline: Saved. ($count pending)');
       }    }
  }

  Future<void> _sync() async {
    setState(() => _statusMessage = 'Syncing...');
    final result = await _offlineService.syncData();
    setState(() => _statusMessage = result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = AppTheme.adminPrimary;
    final accentColor = AppTheme.adminAccent;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          'Mess Manager',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
        ),
        centerTitle: false,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: const Icon(Icons.logout_rounded, size: 20, color: Color(0xFF64748B)),
              onPressed: _logout,
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _sync,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // Welcome Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Dashboard Overview',
                      style: theme.textTheme.displaySmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Real-time mess management operations',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),

            // Quick Stats Row (Placeholder stats for visual appeal)
            SliverToBoxAdapter(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    _buildStatCard(
                      'Today',
                      '124',
                      Icons.people_alt_rounded,
                      Colors.blue,
                    ),
                    _buildStatCard(
                      'Meal',
                      _selectedMeal.toUpperCase(),
                      Icons.restaurant_rounded,
                      Colors.orange,
                    ),
                    _buildStatCard(
                      'Status',
                      _statusMessage.contains('Success') ? 'Online' : 'Active',
                      Icons.dns_rounded,
                      Colors.green,
                    ),
                  ],
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 32)),

            // Session Configuration
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Active Session',
                      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedMeal,
                          isExpanded: true,
                          icon: const Icon(Icons.expand_more_rounded, color: Color(0xFF94A3B8)),
                          items: ['breakfast', 'lunch', 'dinner'].map((String value) {
                            return DropdownMenuItem<String>(
                              value: value,
                              child: Row(
                                children: [
                                  Icon(
                                    value == 'breakfast' ? Icons.wb_sunny_rounded :
                                    value == 'lunch' ? Icons.restaurant_rounded : Icons.nights_stay_rounded,
                                    size: 20,
                                    color: primaryColor,
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    value.toUpperCase(),
                                    style: GoogleFonts.inter(
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF0F172A),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                          onChanged: (val) => setState(() => _selectedMeal = val!),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 32)),

            // Service Grid
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              sliver: SliverToBoxAdapter(
                child: Text(
                  'Operations',
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            
            SliverPadding(
              padding: const EdgeInsets.all(24),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  childAspectRatio: 0.9,
                ),
                delegate: SliverChildListDelegate([
                  _buildServiceCard(
                    'QR Attendance',
                    'Scan student ID',
                    Icons.qr_code_scanner_rounded,
                    const Color(0xFF3B82F6),
                    _scanQR,
                  ),
                  _buildServiceCard(
                    'Face Check',
                    'Biometric entry',
                    Icons.face_retouching_natural_rounded,
                    const Color(0xFF8B5CF6),
                    _scanFace,
                  ),
                  _buildServiceCard(
                    'Register User',
                    'Add new student',
                    Icons.person_add_rounded,
                    const Color(0xFF10B981),
                    _registerFace,
                  ),
                  _buildServiceCard(
                    'System Sync',
                    'Update database',
                    Icons.sync_rounded,
                    const Color(0xFFF59E0B),
                    _sync,
                  ),
                ]),
              ),
            ),
            
            // Console / Logger at bottom
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.terminal_rounded, color: Color(0xFF10B981), size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _statusMessage,
                        style: GoogleFonts.jetBrainsMono(
                          color: const Color(0xFF10B981),
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Container(
      width: 140,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 16),
          Text(
            value,
            style: GoogleFonts.outfit(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: const Color(0xFF64748B),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceCard(String title, String subtitle, IconData icon, Color color, VoidCallback onTap) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 28),
                ),
                const Spacer(),
                Text(
                  title,
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showManualEntryDialog() async {
    String userId = '';
    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Manual Attendance'),
          content: TextField(
            decoration: const InputDecoration(labelText: 'Enter Student ID'),
            onChanged: (value) => userId = value,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                if (userId.isNotEmpty) {
                  _markAttendance(userId, 'manual');
                }
              },
              child: const Text('Mark'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _scanFace() async {
    // 1. Get User ID first
    final userId = await _promptForUserId('Enter Student ID to Verify');
    if (userId == null || userId.isEmpty) return;

    // 2. Navigate to Face Scan Screen in Verify Mode
    if (!mounted) return;
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => FaceScanScreen(mode: 'verify', userId: userId)),
    );

    if (result == true) {
       if (!mounted) return;
       _markAttendance(userId, 'face');
    }
  }

  Future<void> _registerFace() async {
    // 1. Get User ID
    final userId = await _promptForUserId('Enter Student ID to Register Face');
    if (userId == null || userId.isEmpty) return;

    // 2. Navigate to Face Scan Screen in Register Mode
    if (!mounted) return;
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => FaceScanScreen(mode: 'register', userId: userId)),
    );

    if (result == true) {
      if (!mounted) return;
      setState(() => _statusMessage = 'Face Registered Successfully for $userId');
    } else {
      setState(() => _statusMessage = 'Face Registration Failed or Cancelled');
    }
  }

  Future<String?> _promptForUserId(String title) async {
    String userId = '';
    return await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(title),
          content: TextField(
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Student ID'),
            onChanged: (value) => userId = value,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, null),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, userId),
              child: const Text('Continue'),
            ),
          ],
        );
      },
    );
  }
}
