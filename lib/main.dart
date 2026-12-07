import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_ai/firebase_ai.dart' hide LatLng;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:video_player/video_player.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:pdf/pdf.dart' as pdfcore;
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'firebase_options.dart';


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await FirebaseAppCheck.instance.activate(
    androidProvider: AndroidProvider.debug,
  );

  runApp(const MessMateApp());
}





// =====================================================
// APP
// =====================================================

class MessMateApp extends StatelessWidget {
  const MessMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MessMate',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
            TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
            TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
            TargetPlatform.macOS: FadeUpwardsPageTransitionsBuilder(),
            TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
          },
        ),
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: Color(0xFFF7F9F7),
        ),
      ),
      home: const AuthGate(),
    );
  }
}

// =====================================================
// AUTH GATE
// =====================================================

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.data == null) {
          return const WelcomeScreen();
        }

        return const DashboardScreen();
      },
    );
  }
}

// =====================================================
// WELCOME SCREEN
// =====================================================

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.restaurant_menu, size: 90, color: Colors.green),
              const SizedBox(height: 25),
              const Text(
                'MessMate',
                style: TextStyle(fontSize: 38, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                'Smart Mess Management',
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
              const SizedBox(height: 20),
              const Text(
                'Manage meals, bazar, expenses,\n'
                'payments and mess members easily.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, height: 1.5),
              ),
              const SizedBox(height: 45),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                    );
                  },
                  child: const Text(
                    'Get Started',
                    style: TextStyle(fontSize: 18),
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  );
                },
                child: const Text('Already have an account? Login'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =====================================================
// LOGIN
// =====================================================

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool isLoading = false;
  bool obscurePassword = true;

  Future<void> loginUser() async {
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      showMessage(context, 'Please enter email and password.');
      return;
    }

    setState(() => isLoading = true);

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const DashboardScreen()),
        (_) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        showMessage(context, e.message ?? 'Login failed.');
      }
    } catch (e) {
      if (mounted) {
        showMessage(context, 'Login failed: $e');
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> resetPassword() async {
    final email = emailController.text.trim();

    if (email.isEmpty) {
      showMessage(context, 'Enter your email address first.');
      return;
    }

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);

      if (mounted) {
        showMessage(context, 'Password reset email sent.');
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        showMessage(context, e.message ?? 'Could not send email.');
      }
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 30),
              const Icon(Icons.lock_outline, size: 80, color: Colors.green),
              const SizedBox(height: 20),
              const Text(
                'Welcome Back!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 30),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: inputDecoration('Email', Icons.email_outlined),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: passwordController,
                obscureText: obscurePassword,
                decoration: inputDecoration(
                  'Password',
                  Icons.lock_outline,
                  suffix: IconButton(
                    icon: Icon(
                      obscurePassword ? Icons.visibility : Icons.visibility_off,
                    ),
                    onPressed: () {
                      setState(() {
                        obscurePassword = !obscurePassword;
                      });
                    },
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: resetPassword,
                  child: const Text('Forgot Password?'),
                ),
              ),
              const SizedBox(height: 15),
              SizedBox(
                height: 55,
                child: ElevatedButton(
                  onPressed: isLoading ? null : loginUser,
                  child: isLoading
                      ? const CircularProgressIndicator()
                      : const Text('Login'),
                ),
              ),
              const SizedBox(height: 15),
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const RegisterScreen()),
                  );
                },
                child: const Text("Don't have an account? Register"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =====================================================
// REGISTER
// =====================================================

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final fullNameController = TextEditingController();
  final usernameController = TextEditingController();
  final phoneController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  String? selectedDepartment;
  String? selectedSemester;

  bool isLoading = false;
  bool obscurePassword = true;
  bool obscureConfirmPassword = true;

  final departments = [
    'CSE',
    'EEE',
    'BBA',
    'English',
    'Civil Engineering',
    'Other',
  ];

  final semesters = [
    '1st Semester',
    '2nd Semester',
    '3rd Semester',
    '4th Semester',
    '5th Semester',
    '6th Semester',
    '7th Semester',
    '8th Semester',
  ];

  Future<void> registerUser() async {
    final fullName = fullNameController.text.trim();
    final username = usernameController.text.trim().toLowerCase();
    final phone = phoneController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;
    final confirmPassword = confirmPasswordController.text;

    if (fullName.isEmpty ||
        username.isEmpty ||
        phone.isEmpty ||
        email.isEmpty ||
        password.isEmpty ||
        confirmPassword.isEmpty ||
        selectedDepartment == null ||
        selectedSemester == null) {
      showMessage(context, 'Please fill in all fields.');
      return;
    }

    if (!RegExp(r'^[a-z0-9_]{3,20}$').hasMatch(username)) {
      showMessage(context, 'Username must be 3-20 letters, numbers or _.');
      return;
    }

    if (password.length < 6) {
      showMessage(context, 'Password must be at least 6 characters.');
      return;
    }

    if (password != confirmPassword) {
      showMessage(context, 'Passwords do not match.');
      return;
    }

    setState(() => isLoading = true);

    User? newUser;

    try {
      final credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email, password: password);

      newUser = credential.user;

      if (newUser == null) {
        throw Exception('Account creation failed.');
      }

      final db = FirebaseFirestore.instance;

      final usernameRef = db.collection('usernames').doc(username);
      final userRef = db.collection('users').doc(newUser.uid);

      await db.runTransaction((transaction) async {
        final usernameDoc = await transaction.get(usernameRef);

        if (usernameDoc.exists) {
          throw Exception('USERNAME_TAKEN');
        }

        transaction.set(usernameRef, {
          'uid': newUser!.uid,
          'createdAt': FieldValue.serverTimestamp(),
        });

        transaction.set(userRef, {
          'uid': newUser.uid,
          'fullName': fullName,
          'username': username,
          'phone': phone,
          'email': email,
          'department': selectedDepartment,
          'semester': selectedSemester,
          'role': 'member',
          'createdAt': FieldValue.serverTimestamp(),
        });
      });

      await newUser.updateDisplayName(fullName);

      if (!mounted) return;

      showMessage(context, 'Account created successfully!');

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const DashboardScreen()),
        (_) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (newUser != null) {
        try {
          await newUser.delete();
        } catch (_) {}
      }

      if (mounted) {
        showMessage(context, e.message ?? 'Registration failed.');
      }
    } catch (e) {
      if (newUser != null) {
        try {
          await newUser.delete();
        } catch (_) {}
      }

      final message = e.toString().contains('USERNAME_TAKEN')
          ? 'This username is already taken.'
          : 'Could not save profile. Check Firestore Rules and internet.';

      if (mounted) {
        showMessage(context, message);
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    fullNameController.dispose();
    usernameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Account')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.person_add_alt_1, size: 75, color: Colors.green),
              const SizedBox(height: 15),
              const Text(
                'Create your MessMate account',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 25),
              TextField(
                controller: fullNameController,
                decoration: inputDecoration('Full Name', Icons.person_outline),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: usernameController,
                decoration: inputDecoration(
                  'Username',
                  Icons.alternate_email,
                  hint: '3-20 characters, letters/numbers/_',
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: inputDecoration('Phone Number', Icons.phone),
              ),
              const SizedBox(height: 15),
              DropdownButtonFormField<String>(
                initialValue: selectedDepartment,
                isExpanded: true,
                decoration: inputDecoration('Department', Icons.school),
                items: departments.map((value) {
                  return DropdownMenuItem(value: value, child: Text(value));
                }).toList(),
                onChanged: (value) {
                  setState(() => selectedDepartment = value);
                },
              ),
              const SizedBox(height: 15),
              DropdownButtonFormField<String>(
                initialValue: selectedSemester,
                isExpanded: true,
                decoration: inputDecoration('Semester', Icons.calendar_month),
                items: semesters.map((value) {
                  return DropdownMenuItem(value: value, child: Text(value));
                }).toList(),
                onChanged: (value) {
                  setState(() => selectedSemester = value);
                },
              ),
              const SizedBox(height: 15),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: inputDecoration('Email', Icons.email_outlined),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: passwordController,
                obscureText: obscurePassword,
                decoration: inputDecoration(
                  'Password',
                  Icons.lock_outline,
                  hint: 'Minimum 6 characters',
                  suffix: IconButton(
                    icon: Icon(
                      obscurePassword ? Icons.visibility : Icons.visibility_off,
                    ),
                    onPressed: () {
                      setState(() {
                        obscurePassword = !obscurePassword;
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: confirmPasswordController,
                obscureText: obscureConfirmPassword,
                decoration: inputDecoration(
                  'Confirm Password',
                  Icons.lock_reset,
                  suffix: IconButton(
                    icon: Icon(
                      obscureConfirmPassword
                          ? Icons.visibility
                          : Icons.visibility_off,
                    ),
                    onPressed: () {
                      setState(() {
                        obscureConfirmPassword = !obscureConfirmPassword;
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 25),
              SizedBox(
                height: 55,
                child: ElevatedButton(
                  onPressed: isLoading ? null : registerUser,
                  child: isLoading
                      ? const CircularProgressIndicator()
                      : const Text('Create Account'),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Already have an account? Login'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =====================================================
// MESS SERVICE
// =====================================================

class MessService {
  static final db = FirebaseFirestore.instance;

  static String generateCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random.secure();

    return List.generate(8, (_) => chars[random.nextInt(chars.length)]).join();
  }

  // CREATE MESS
  static Future<String> createMess({
    required String name,
    required String address,
    required User user,
    required Map<String, dynamic> profile,
  }) async {
    final messRef = db.collection('messes').doc();
    final memberRef = messRef.collection('members').doc(user.uid);

    for (int attempt = 0; attempt < 5; attempt++) {
      final code = generateCode();
      final codeRef = db.collection('messCodes').doc(code);

      try {
        await db.runTransaction((transaction) async {
          final existingCode = await transaction.get(codeRef);

          if (existingCode.exists) {
            throw Exception('CODE_COLLISION');
          }

          transaction.set(messRef, {
            'name': name,
            'address': address,
            'managerUid': user.uid,
            'managerName': profile['fullName'] ?? user.displayName ?? 'Manager',
            'memberUids': [user.uid],
            'memberCount': 1,
            'messCode': code,
            'createdAt': FieldValue.serverTimestamp(),
          });

          transaction.set(memberRef, {
            'uid': user.uid,
            'name': profile['fullName'] ?? user.displayName ?? 'Manager',
            'email': user.email ?? '',
            'role': 'manager',
            'joinedAt': FieldValue.serverTimestamp(),
          });

          transaction.set(codeRef, {
            'messId': messRef.id,
            'createdAt': FieldValue.serverTimestamp(),
          });
        });

        return messRef.id;
      } catch (e) {
        if (!e.toString().contains('CODE_COLLISION')) {
          rethrow;
        }
      }
    }

    throw Exception('Could not generate a unique Mess Code. Try again.');
  }

  // REQUEST TO JOIN
  static Future<void> requestToJoin({
    required String code,
    required User user,
    required Map<String, dynamic> profile,
  }) async {
    final normalizedCode = code.trim().toUpperCase();

    if (normalizedCode.isEmpty) {
      throw Exception('Enter a Mess Code.');
    }

    final codeRef = db.collection('messCodes').doc(normalizedCode);
    final codeSnapshot = await codeRef.get();

    if (!codeSnapshot.exists) {
      throw Exception('Invalid Mess Code.');
    }

    final messId = codeSnapshot.data()!['messId'] as String;

    final messRef = db.collection('messes').doc(messId);
    final memberRef = messRef.collection('members').doc(user.uid);
    final requestRef = messRef.collection('joinRequests').doc(user.uid);

    await db.runTransaction((transaction) async {
      final messSnapshot = await transaction.get(messRef);
      final memberSnapshot = await transaction.get(memberRef);
      final requestSnapshot = await transaction.get(requestRef);

      if (!messSnapshot.exists) {
        throw Exception('This Mess no longer exists.');
      }

      if (memberSnapshot.exists) {
        throw Exception('You are already a member.');
      }

      if (requestSnapshot.exists &&
          requestSnapshot.data()?['status'] == 'pending') {
        throw Exception('Your request is already pending.');
      }

      transaction.set(requestRef, {
        'uid': user.uid,
        'name': profile['fullName'] ?? user.displayName ?? 'Student',
        'username': profile['username'] ?? '',
        'email': user.email ?? '',
        'status': 'pending',
        'requestedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // MANAGER APPROVE OR REJECT
  static Future<void> reviewRequest({
    required String messId,
    required String memberUid,
    required bool approve,
  }) async {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      throw Exception('Please login first.');
    }

    final messRef = db.collection('messes').doc(messId);
    final requestRef = messRef.collection('joinRequests').doc(memberUid);
    final memberRef = messRef.collection('members').doc(memberUid);

    await db.runTransaction((transaction) async {
      final messSnapshot = await transaction.get(messRef);
      final requestSnapshot = await transaction.get(requestRef);
      final memberSnapshot = await transaction.get(memberRef);

      if (!messSnapshot.exists) {
        throw Exception('Mess not found.');
      }

      if (messSnapshot.data()?['managerUid'] != currentUser.uid) {
        throw Exception('Only Manager can review requests.');
      }

      if (!requestSnapshot.exists) {
        throw Exception('Join request not found.');
      }

      final request = requestSnapshot.data()!;

      if (request['status'] != 'pending') {
        throw Exception('This request has already been reviewed.');
      }

      if (request['uid'] != memberUid) {
        throw Exception('Invalid request.');
      }

      if (approve) {
        if (memberSnapshot.exists) {
          throw Exception('This user is already a member.');
        }

        final currentUids = List<String>.from(
          messSnapshot.data()?['memberUids'] ?? [],
        );

        if (!currentUids.contains(memberUid)) {
          currentUids.add(memberUid);
        }

        transaction.set(memberRef, {
          'uid': memberUid,
          'name': request['name'] ?? 'Member',
          'email': request['email'] ?? '',
          'role': 'member',
          'joinedAt': FieldValue.serverTimestamp(),
        });

        transaction.update(messRef, {
          'memberUids': currentUids,
          'memberCount': currentUids.length,
        });
      }

      transaction.update(requestRef, {
        'status': approve ? 'approved' : 'rejected',
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewedBy': currentUser.uid,
      });
    });
  }
}

// =====================================================
// DASHBOARD
// =====================================================

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  Future<void> logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();

    if (!context.mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser!;

    return Scaffold(
      appBar: AppBar(
        title: const Text('MessMate Dashboard'),
        actions: [
          IconButton(
            onPressed: () => logout(context),
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        future: FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return const Center(child: Text('Could not load profile.'));
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(
              child: Text('Profile not found. Please contact support.'),
            );
          }

          final profile = snapshot.data!.data()!;

          return DashboardContent(user: user, profile: profile);
        },
      ),
    );
  }
}

class DashboardContent extends StatelessWidget {
  final User user;
  final Map<String, dynamic> profile;

  const DashboardContent({
    super.key,
    required this.user,
    required this.profile,
  });

  @override
  Widget build(BuildContext context) {
    final messQuery = FirebaseFirestore.instance
        .collection('messes')
        .where('memberUids', arrayContains: user.uid);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.account_circle, size: 85, color: Colors.green),
          Text(
            'Welcome, ${profile['fullName'] ?? 'User'}!',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            '@${profile['username'] ?? ''}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 20),
          Card(
            child: Column(
              children: [
                profileRow(
                  Icons.email_outlined,
                  'Email',
                  '${profile['email'] ?? ''}',
                ),
                profileRow(
                  Icons.phone_outlined,
                  'Phone',
                  '${profile['phone'] ?? ''}',
                ),
                profileRow(
                  Icons.school_outlined,
                  'Department',
                  '${profile['department'] ?? ''}',
                ),
                profileRow(
                  Icons.calendar_month,
                  'Semester',
                  '${profile['semester'] ?? ''}',
                ),
              ],
            ),
          ),
          const SizedBox(height: 25),
          const Text(
            'My Mess',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: messQuery.snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text('Could not load Mess list: ${snapshot.error}'),
                  ),
                );
              }

              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final messes = snapshot.data!.docs;

              if (messes.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: Text(
                      'You have not joined any Mess yet.\n'
                      'Create a Mess or join one using a code.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              return Column(
                children: messes.map((doc) {
                  final data = doc.data();
                  final messId = doc.id;
                  final isManager = data['managerUid'] == user.uid;

                  final messRef = FirebaseFirestore.instance
                      .collection('messes')
                      .doc(messId);

                  return Card(
                    margin: const EdgeInsets.only(bottom: 14),
                    child: Column(
                      children: [
                        ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: Color(0xFFE8F5E9),
                            child: Icon(Icons.home_work, color: Colors.green),
                          ),
                          title: Text(
                            '${data['name'] ?? 'Unnamed Mess'}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            '${data['memberCount'] ?? 1} members'
                            ' • ${isManager ? 'Manager' : 'Member'}',
                          ),
                          trailing: const Icon(
                            Icons.arrow_forward_ios,
                            size: 16,
                          ),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => MessDetailsScreen(
                                  messId: messId,
                                  currentUser: user,
                                ),
                              ),
                            );
                          },
                        ),

                        if (isManager)
                          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                            stream: messRef
                                .collection('joinRequests')
                                .where('status', isEqualTo: 'pending')
                                .snapshots(),
                            builder: (context, requestSnapshot) {
                              if (requestSnapshot.hasError) {
                                return const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: Text('Could not load join requests.'),
                                );
                              }

                              if (!requestSnapshot.hasData) {
                                return const LinearProgressIndicator();
                              }

                              final count = requestSnapshot.data!.docs.length;

                              return Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: const BoxDecoration(
                                  color: Color(0xFFF1F8E9),
                                  borderRadius: BorderRadius.vertical(
                                    bottom: Radius.circular(12),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.notifications_active,
                                          color: Colors.green,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            count == 0
                                                ? 'No pending requests'
                                                : '$count Pending Join Request(s)',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (count > 0) ...[
                                      const SizedBox(height: 10),
                                      ElevatedButton.icon(
                                        icon: const Icon(Icons.fact_check),
                                        label: const Text('Review Requests'),
                                        onPressed: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => MessDetailsScreen(
                                                messId: messId,
                                                currentUser: user,
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),

          const SizedBox(height: 15),
          SizedBox(
            height: 52,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.add_business),
              label: const Text('Create New Mess'),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        CreateMessScreen(user: user, profile: profile),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 52,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.group_add),
              label: const Text('Join a Mess'),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        JoinMessScreen(user: user, profile: profile),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================
// CREATE MESS SCREEN
// =====================================================

class CreateMessScreen extends StatefulWidget {
  final User user;
  final Map<String, dynamic> profile;

  const CreateMessScreen({
    super.key,
    required this.user,
    required this.profile,
  });

  @override
  State<CreateMessScreen> createState() => _CreateMessScreenState();
}

class _CreateMessScreenState extends State<CreateMessScreen> {
  final nameController = TextEditingController();
  final addressController = TextEditingController();

  bool isLoading = false;

  Future<void> createMess() async {
    final name = nameController.text.trim();
    final address = addressController.text.trim();

    if (name.isEmpty || address.isEmpty) {
      showMessage(context, 'Enter Mess Name and Address.');
      return;
    }

    setState(() => isLoading = true);

    try {
      final messId = await MessService.createMess(
        name: name,
        address: address,
        user: widget.user,
        profile: widget.profile,
      );

      if (!mounted) return;

      showMessage(context, 'Mess created successfully!');

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) =>
              MessDetailsScreen(messId: messId, currentUser: widget.user),
        ),
      );
    } catch (e) {
      if (mounted) {
        showMessage(context, 'Could not create Mess: $e');
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create New Mess')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: nameController,
              decoration: inputDecoration('Mess Name', Icons.home_work),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: addressController,
              maxLines: 2,
              decoration: inputDecoration('Mess Address', Icons.location_on),
            ),
            const SizedBox(height: 25),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: isLoading ? null : createMess,
                child: isLoading
                    ? const CircularProgressIndicator()
                    : const Text('Create Mess'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================
// JOIN MESS SCREEN
// =====================================================

class JoinMessScreen extends StatefulWidget {
  final User user;
  final Map<String, dynamic> profile;

  const JoinMessScreen({super.key, required this.user, required this.profile});

  @override
  State<JoinMessScreen> createState() => _JoinMessScreenState();
}

class _JoinMessScreenState extends State<JoinMessScreen> {
  final codeController = TextEditingController();

  bool isLoading = false;

  Future<void> submitRequest() async {
    if (codeController.text.trim().isEmpty) {
      showMessage(context, 'Please enter a Mess Code.');
      return;
    }

    setState(() => isLoading = true);

    try {
      await MessService.requestToJoin(
        code: codeController.text,
        user: widget.user,
        profile: widget.profile,
      );

      if (!mounted) return;

      showMessage(context, 'Join request sent. Wait for Manager approval.');

      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        showMessage(context, e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Join a Mess')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.group_add, size: 75, color: Colors.green),
            const SizedBox(height: 20),
            const Text(
              'Enter the Mess Code shared by your Manager.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            TextField(
              controller: codeController,
              textCapitalization: TextCapitalization.characters,
              decoration: inputDecoration('Unique Mess Code', Icons.key),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: isLoading ? null : submitRequest,
                child: isLoading
                    ? const CircularProgressIndicator()
                    : const Text('Send Join Request'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================
// MESS DETAILS
// =====================================================

class MessDetailsScreen extends StatelessWidget {
  final String messId;
  final User currentUser;

  const MessDetailsScreen({
    super.key,
    required this.messId,
    required this.currentUser,
  });

  Future<void> copyInvitation(BuildContext context, String code) async {
    final link = 'messmate://join?code=$code';

    await Clipboard.setData(ClipboardData(text: link));

    if (context.mounted) {
      showMessage(context, 'Invitation link copied.');
    }
  }

  Future<void> handleReview({
    required BuildContext context,
    required String memberUid,
    required bool approve,
  }) async {
    try {
      await MessService.reviewRequest(
        messId: messId,
        memberUid: memberUid,
        approve: approve,
      );

      if (!context.mounted) return;

      showMessage(
        context,
        approve ? 'Member approved successfully!' : 'Join request rejected.',
      );
    } catch (e) {
      if (!context.mounted) return;

      showMessage(context, e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    final messRef = FirebaseFirestore.instance.collection('messes').doc(messId);

    return Scaffold(
      appBar: AppBar(title: const Text('Mess Details')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: messRef.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Could not load Mess details.'));
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.data!.exists) {
            return const Center(child: Text('Mess not found.'));
          }

          final mess = snapshot.data!.data()!;
          final isManager = mess['managerUid'] == currentUser.uid;
          final code = '${mess['messCode'] ?? ''}';

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Icon(Icons.home_work, size: 75, color: Colors.green),
              Text(
                '${mess['name'] ?? 'Mess'}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text('${mess['address'] ?? ''}', textAlign: TextAlign.center),
              const SizedBox(height: 20),

              // MESS CODE
              Card(
                child: ListTile(
                  title: const Text('Unique Mess Code'),
                  subtitle: Text(
                    code,
                    style: const TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 3,
                    ),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.copy),
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: code));

                      if (context.mounted) {
                        showMessage(context, 'Mess Code copied.');
                      }
                    },
                  ),
                ),
              ),

              if (isManager)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.link),
                    title: const Text('Copy Invitation Link'),
                    subtitle: const Text('Share this link with students'),
                    onTap: () => copyInvitation(context, code),
                  ),
                ),

              const SizedBox(height: 15),

              // MEMBERS
              Text(
                'Members (${mess['memberCount'] ?? 1})',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: messRef.collection('members').snapshots(),
                builder: (context, memberSnapshot) {
                  if (memberSnapshot.hasError) {
                    return const Text('Could not load members.');
                  }

                  if (!memberSnapshot.hasData) {
                    return const LinearProgressIndicator();
                  }

                  return Column(
                    children: memberSnapshot.data!.docs.map((doc) {
                      final member = doc.data();

                      return Card(
                        child: ListTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.person),
                          ),
                          title: Text('${member['name'] ?? 'Member'}'),
                          subtitle: Text('${member['role'] ?? 'member'}'),
                          trailing: doc.id == currentUser.uid
                              ? const Text('You')
                              : null,
                        ),
                      );
                    }).toList(),
                  );
                },
              ),

              const SizedBox(height: 22),
              Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFE8F5E9),
                    child: Icon(Icons.dashboard_customize, color: Colors.green),
                  ),
                  title: const Text(
                    'MessMate Features',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    'Meal planner, rating, map, video and technology demos',
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MessToolsScreen(
                        messId: messId,
                        currentUser: currentUser,
                        isManager: isManager,
                      ),
                    ),
                  ),
                ),
              ),

              // MANAGER REQUESTS
              if (isManager) ...[
                const SizedBox(height: 25),
                const Text(
                  'Pending Join Requests',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),

                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: messRef
                      .collection('joinRequests')
                      .where('status', isEqualTo: 'pending')
                      .snapshots(),
                  builder: (context, requestSnapshot) {
                    if (requestSnapshot.hasError) {
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            'Could not load requests: '
                            '${requestSnapshot.error}',
                          ),
                        ),
                      );
                    }

                    if (!requestSnapshot.hasData) {
                      return const LinearProgressIndicator();
                    }

                    final requests = requestSnapshot.data!.docs;

                    if (requests.isEmpty) {
                      return const Card(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Text(
                            'No pending requests.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    }

                    return Column(
                      children: requests.map((request) {
                        final data = request.data();

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const CircleAvatar(
                                      child: Icon(Icons.person),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        '${data['name'] ?? 'Student'}',
                                        style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    const Chip(label: Text('Pending')),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text('Email: ${data['email'] ?? ''}'),
                                Text('Username: @${data['username'] ?? ''}'),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        icon: const Icon(Icons.check),
                                        label: const Text('Approve'),
                                        onPressed: () {
                                          handleReview(
                                            context: context,
                                            memberUid: request.id,
                                            approve: true,
                                          );
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        icon: const Icon(Icons.close),
                                        label: const Text('Reject'),
                                        onPressed: () {
                                          handleReview(
                                            context: context,
                                            memberUid: request.id,
                                            approve: false,
                                          );
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

// =====================================================
// MESSMATE FEATURE HUB
// =====================================================

class MessToolsScreen extends StatelessWidget {
  final String messId;
  final User currentUser;
  final bool isManager;

  const MessToolsScreen({
    super.key,
    required this.messId,
    required this.currentUser,
    required this.isManager,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      _Tool(
        'Meal Datepicker',
        'Plan meals by date',
        Icons.calendar_month,
        Colors.green,
        () => MealPlannerScreen(messId: messId, user: currentUser),
      ),
      _Tool(
        'Meal Rating',
        'Give 1–5 star feedback',
        Icons.star_rate,
        Colors.orange,
        () => MealRatingScreen(messId: messId, user: currentUser),
      ),
      _Tool(
        'TensorFlow Lite Meal Recommendation',
        'On-device meal suggestions based on budget and preferences',
        Icons.model_training,
        Colors.teal,
        () => const MealRecommendationScreen(),
      ),
      _Tool(
        'Expense & Professional Reports',
        'Track bazar expenses and export monthly PDF reports',
        Icons.assessment_outlined,
        Colors.indigo,
        () => ExpenseReportScreen(messId: messId, user: currentUser),
      ),
      _Tool(
        'Embedded Video',
        'Play a video inside the app',
        Icons.play_circle,
        Colors.red,
        () => const VideoTutorialScreen(),
      ),
      _Tool(
        'Maps',
        'View or pin the Mess location',
        Icons.map,
        Colors.blue,
        () => MessMapScreen(messId: messId, isManager: isManager),
      ),
      _Tool(
        'Technology Lab',
        'GraphQL, Tailwind CSS, Sass and tRPC examples',
        Icons.code,
        Colors.deepPurple,
        () => const TechnologyLabScreen(),
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('MessMate Features')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 700),
            builder: (context, value, child) => Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(0, 18 * (1 - value)),
                child: child,
              ),
            ),
            child: const Card(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Column(
                  children: [
                    Icon(Icons.auto_awesome, color: Colors.green, size: 42),
                    SizedBox(height: 8),
                    Text(
                      'Explore MessMate',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text('New tools for everyday mess management'),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          ...items.asMap().entries.map((entry) {
            final i = entry.key;
            final item = entry.value;
            return TweenAnimationBuilder<double>(
              key: ValueKey(item.title),
              tween: Tween(begin: 0, end: 1),
              duration: Duration(milliseconds: 300 + i * 100),
              builder: (context, value, child) => Opacity(
                opacity: value,
                child: Transform.translate(
                  offset: Offset(20 * (1 - value), 0),
                  child: child,
                ),
              ),
              child: Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: item.color.withValues(alpha: .12),
                    child: Icon(item.icon, color: item.color),
                  ),
                  title: Text(
                    item.title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(item.subtitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => item.page()),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _Tool {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Widget Function() page;
  const _Tool(this.title, this.subtitle, this.icon, this.color, this.page);
}

// =====================================================
// DATEPICKER + MEAL PLANNER + COLLABORATION
// =====================================================

class MealPlannerScreen extends StatefulWidget {
  final String messId;
  final User user;
  const MealPlannerScreen({
    super.key,
    required this.messId,
    required this.user,
  });

  @override
  State<MealPlannerScreen> createState() => _MealPlannerScreenState();
}

class _MealPlannerScreenState extends State<MealPlannerScreen> {
  final titleController = TextEditingController();
  DateTime date = DateUtils.dateOnly(DateTime.now());
  bool saving = false;

  CollectionReference<Map<String, dynamic>> get plans => FirebaseFirestore
      .instance
      .collection('messes')
      .doc(widget.messId)
      .collection('mealPlans');

  Future<void> pickDate() async {
    final value = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (value != null && mounted) {
      setState(() => date = DateUtils.dateOnly(value));
    }
  }

  Future<void> save() async {
    if (titleController.text.trim().isEmpty) {
      showMessage(context, 'Please enter a meal name.');
      return;
    }
    setState(() => saving = true);
    try {
      await plans.add({
        'title': titleController.text.trim(),
        'date': Timestamp.fromDate(date),
        'createdBy': widget.user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      titleController.clear();
      if (mounted) showMessage(context, 'Meal plan saved!');
    } catch (e) {
      if (mounted) showMessage(context, 'Could not save meal: $e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Meal Planner')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Create a meal plan',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: pickDate,
                  icon: const Icon(Icons.calendar_month),
                  label: Text('${date.day}/${date.month}/${date.year}'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: titleController,
                  decoration: inputDecoration('Meal details', Icons.restaurant),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: saving ? null : save,
                  child: Text(saving ? 'Saving...' : 'Save Meal Plan'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _MealAssistantCard(messId: widget.messId, user: widget.user),
        const SizedBox(height: 16),
        _ShoppingListCard(messId: widget.messId, user: widget.user),
        const SizedBox(height: 16),
        const Text(
          'Meal Plans',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        _PaginatedMealPlans(
          plans: plans,
          messId: widget.messId,
          user: widget.user,
        ),
      ],
    ),
  );
}

class _PaginatedMealPlans extends StatefulWidget {
  final CollectionReference<Map<String, dynamic>> plans;
  final String messId;
  final User user;
  const _PaginatedMealPlans({
    required this.plans,
    required this.messId,
    required this.user,
  });

  @override
  State<_PaginatedMealPlans> createState() => _PaginatedMealPlansState();
}

class _PaginatedMealPlansState extends State<_PaginatedMealPlans> {
  static const int pageSize = 10;
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> olderDocs = [];
  bool loadingMore = false;
  bool hasMore = true;
  QueryDocumentSnapshot<Map<String, dynamic>>? cursor;

  Future<void> loadMore(List<QueryDocumentSnapshot<Map<String, dynamic>>> liveDocs) async {
    if (loadingMore || !hasMore) return;
    final after = olderDocs.isNotEmpty
        ? olderDocs.last
        : (liveDocs.isNotEmpty ? liveDocs.last : null);
    if (after == null) return;
    setState(() => loadingMore = true);
    try {
      final page = await widget.plans
          .orderBy('date', descending: true)
          .startAfterDocument(after)
          .limit(pageSize)
          .get();
      if (!mounted) return;
      setState(() {
        olderDocs.addAll(page.docs);
        cursor = page.docs.isEmpty ? cursor : page.docs.last;
        hasMore = page.docs.length == pageSize;
      });
    } catch (e) {
      if (mounted) showMessage(context, 'Could not load more plans: $e');
    } finally {
      if (mounted) setState(() => loadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: widget.plans.orderBy('date', descending: true).limit(pageSize).snapshots(),
    builder: (context, snapshot) {
      if (snapshot.hasError) return Text('Meal plan error: ${snapshot.error}');
      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
      final liveDocs = snapshot.data!.docs;
      final liveIds = liveDocs.map((d) => d.id).toSet();
      final docs = [...liveDocs, ...olderDocs.where((d) => !liveIds.contains(d.id))];
      if (docs.isEmpty) return const Text('No meal plans yet.');
      return Column(
        children: [
          ...docs.map((doc) => _MealPlanCard(
            key: ValueKey(doc.id),
            plan: doc,
            plans: widget.plans,
            user: widget.user,
          )),
          if (hasMore && liveDocs.length == pageSize)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: OutlinedButton.icon(
                onPressed: loadingMore ? null : () => loadMore(liveDocs),
                icon: loadingMore
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.expand_more),
                label: Text(loadingMore ? 'Loading...' : 'Load older meal plans'),
              ),
            ),
        ],
      );
    },
  );
}

class _MealPlanCard extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> plan;
  final CollectionReference<Map<String, dynamic>> plans;
  final User user;
  const _MealPlanCard({
    super.key,
    required this.plan,
    required this.plans,
    required this.user,
  });

  CollectionReference<Map<String, dynamic>> get votes =>
      plans.doc(plan.id).collection('votes');

  Future<void> vote(String value) async {
    final voteRef = votes.doc(user.uid);
    final existing = await voteRef.get();
    if (existing.exists && existing.data()?['vote'] == value) {
      await voteRef.delete();
    } else {
      await voteRef.set({
        'uid': user.uid,
        'vote': value,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = plan.data();
    final rawDate = data['date'];
    final d = rawDate is Timestamp ? rawDate.toDate() : DateTime.now();
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.restaurant_menu, color: Colors.green),
              title: Text('${data['title'] ?? 'Meal'}', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('${d.day}/${d.month}/${d.year}'),
              trailing: data['createdBy'] == user.uid
                  ? IconButton(
                      tooltip: 'Delete meal plan',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (dialogContext) => AlertDialog(
                            title: const Text('Delete meal plan?'),
                            content: const Text('This will delete the meal plan. Related comments, votes and stored files must be cleaned up separately.'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
                              FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Delete')),
                            ],
                          ),
                        );
                        if (ok == true) await plans.doc(plan.id).delete();
                      },
                    )
                  : null,
            ),
            const Divider(),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: votes.snapshots(),
              builder: (context, snapshot) {
                final voteDocs = snapshot.data?.docs ?? [];
                final likes = voteDocs.where((v) => v.data()['vote'] == 'like').length;
                final dislikes = voteDocs.where((v) => v.data()['vote'] == 'dislike').length;
                final myVotes = voteDocs.where((v) => v.id == user.uid).toList();
                final myVote = myVotes.isEmpty ? null : myVotes.first.data()['vote'];
                return Row(
                  children: [
                    TextButton.icon(
                      onPressed: () => vote('like').catchError((e) => showMessage(context, 'Vote failed: $e')),
                      icon: Icon(Icons.thumb_up_alt_outlined, color: myVote == 'like' ? Colors.green : null),
                      label: Text('$likes'),
                    ),
                    TextButton.icon(
                      onPressed: () => vote('dislike').catchError((e) => showMessage(context, 'Vote failed: $e')),
                      icon: Icon(Icons.thumb_down_alt_outlined, color: myVote == 'dislike' ? Colors.red : null),
                      label: Text('$dislikes'),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () => showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) => _CommentThreadSheet(
                          comments: plans.doc(plan.id).collection('comments'),
                          user: user,
                        ),
                      ),
                      icon: const Icon(Icons.forum_outlined),
                      label: const Text('Comments'),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

String _socialTimeLabel(dynamic value) {
  DateTime? date;
  if (value is Timestamp) {
    date = value.toDate();
  } else if (value is DateTime) {
    date = value;
  }
  // Firestore serverTimestamp can briefly be null while the write is pending.
  if (date == null) return 'Just now';

  final now = DateTime.now();
  final difference = now.difference(date);
  if (difference.isNegative || difference.inSeconds < 60) return 'Just now';
  if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
  if (difference.inHours < 24 && now.day == date.day) return '${difference.inHours}h ago';
  if (now.difference(DateTime(date.year, date.month, date.day)).inDays == 1 &&
      now.day != date.day) {
    return 'Yesterday';
  }
  if (difference.inDays < 7) return '${difference.inDays}d ago';

  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  final period = date.hour >= 12 ? 'PM' : 'AM';
  return '${date.day} ${months[date.month - 1]}, $hour:$minute $period';
}

class _ReplyComposerDialog extends StatefulWidget {
  const _ReplyComposerDialog();

  @override
  State<_ReplyComposerDialog> createState() => _ReplyComposerDialogState();
}

class _ReplyComposerDialogState extends State<_ReplyComposerDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isNotEmpty) Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Write a reply'),
    content: TextField(
      controller: _controller,
      autofocus: true,
      minLines: 1,
      maxLines: 4,
      textCapitalization: TextCapitalization.sentences,
      decoration: const InputDecoration(hintText: 'Your reply...'),
      onSubmitted: (_) => _submit(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton.icon(
        onPressed: _submit,
        icon: const Icon(Icons.send, size: 16),
        label: const Text('Reply'),
      ),
    ],
  );
}

class _CommentThreadSheet extends StatefulWidget {
  final CollectionReference<Map<String, dynamic>> comments;
  final User user;
  const _CommentThreadSheet({required this.comments, required this.user});

  @override
  State<_CommentThreadSheet> createState() => _CommentThreadSheetState();
}

class _CommentThreadSheetState extends State<_CommentThreadSheet> {
  final controller = TextEditingController();
  final olderComments = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
  bool sending = false;
  bool loadingMore = false;
  bool hasMore = true;
  static const pageSize = 10;

  Future<void> sendComment() async {
    final text = controller.text.trim();
    if (text.isEmpty || sending) return;
    setState(() => sending = true);
    try {
      await widget.comments.add({
        'uid': widget.user.uid,
        'name': widget.user.displayName ?? widget.user.email ?? 'Member',
        'text': text,
        'createdAt': FieldValue.serverTimestamp(),
      });
      controller.clear();
    } catch (e) {
      if (mounted) showMessage(context, 'Could not post comment: $e');
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> replyTo(String commentId) async {
    // The dialog owns its controller and disposes it only after its route is removed.
    // This avoids disposing a TextEditingController while the dialog TextField is
    // still attached during the pop animation.
    final text = await showDialog<String>(
      context: context,
      builder: (_) => const _ReplyComposerDialog(),
    );
    if (!mounted || text == null || text.isEmpty) return;
    try {
      await widget.comments.doc(commentId).collection('replies').add({
        'uid': widget.user.uid,
        'name': widget.user.displayName ?? widget.user.email ?? 'Member',
        'text': text,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      if (mounted) showMessage(context, 'Could not send reply: $e');
    }
  }

  Future<void> loadMore(List<QueryDocumentSnapshot<Map<String, dynamic>>> live) async {
    if (loadingMore || !hasMore) return;
    final after = olderComments.isNotEmpty ? olderComments.last : (live.isNotEmpty ? live.last : null);
    if (after == null) return;
    setState(() => loadingMore = true);
    try {
      final page = await widget.comments.orderBy('createdAt', descending: true).startAfterDocument(after).limit(pageSize).get();
      if (!mounted) return;
      setState(() {
        olderComments.addAll(page.docs);
        hasMore = page.docs.length == pageSize;
      });
    } catch (e) {
      if (mounted) showMessage(context, 'Could not load older comments: $e');
    } finally {
      if (mounted) setState(() => loadingMore = false);
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.only(left: 16, right: 16, top: 16, bottom: MediaQuery.of(context).viewInsets.bottom + 16),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * .78,
        child: Column(
          children: [
            const Text('Meal discussion', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: widget.comments.orderBy('createdAt', descending: true).limit(pageSize).snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) return Center(child: Text('Comments error: ${snapshot.error}'));
                  if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                  final live = snapshot.data!.docs;
                  final ids = live.map((d) => d.id).toSet();
                  final all = [...live, ...olderComments.where((d) => !ids.contains(d.id))];
                  if (all.isEmpty) return const Center(child: Text('No comments yet. Start the discussion!'));
                  return ListView(
                    children: [
                      ...all.map((doc) {
                        final data = doc.data();
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${data['name'] ?? 'Member'}',
                                        style: const TextStyle(fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    Text(
                                      _socialTimeLabel(data['createdAt']),
                                      style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text('${data['text'] ?? ''}'),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton.icon(
                                    onPressed: () => replyTo(doc.id),
                                    icon: const Icon(Icons.reply, size: 18),
                                    label: const Text('Reply'),
                                  ),
                                ),
                                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                                  stream: widget.comments.doc(doc.id).collection('replies').orderBy('createdAt', descending: true).limit(10).snapshots(),
                                  builder: (context, replySnapshot) {
                                    if (!replySnapshot.hasData || replySnapshot.data!.docs.isEmpty) return const SizedBox.shrink();
                                    return Container(
                                      margin: const EdgeInsets.only(left: 14),
                                      padding: const EdgeInsets.only(left: 10),
                                      decoration: const BoxDecoration(border: Border(left: BorderSide(color: Colors.green, width: 2))),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: replySnapshot.data!.docs.map((reply) {
                                          final replyData = reply.data();
                                          return Padding(
                                            padding: const EdgeInsets.symmetric(vertical: 6),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        '${replyData['name'] ?? 'Member'}',
                                                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                                      ),
                                                    ),
                                                    Text(
                                                      _socialTimeLabel(replyData['createdAt']),
                                                      style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 2),
                                                Text('${replyData['text'] ?? ''}'),
                                              ],
                                            ),
                                          );
                                        }).toList(),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                      if (hasMore && live.length == pageSize)
                        Center(child: TextButton(onPressed: loadingMore ? null : () => loadMore(live), child: Text(loadingMore ? 'Loading...' : 'Load older comments'))),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: TextField(controller: controller, minLines: 1, maxLines: 3, decoration: const InputDecoration(hintText: 'Write a comment...'))),
                const SizedBox(width: 8),
                IconButton.filled(onPressed: sending ? null : sendComment, icon: sending ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.send)),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _MealAssistantCard extends StatefulWidget {
  final String messId;
  final User user;
  const _MealAssistantCard({required this.messId, required this.user});

  @override
  State<_MealAssistantCard> createState() => _MealAssistantCardState();
}

class _MealAssistantCardState extends State<_MealAssistantCard> {
  final promptController = TextEditingController();
  String? answer;
  bool loading = false;
  bool addingSuggestedItems = false;

  CollectionReference<Map<String, dynamic>> get shoppingItems => FirebaseFirestore
      .instance
      .collection('messes')
      .doc(widget.messId)
      .collection('shoppingItems');

  List<Map<String, String>> get suggestedItems {
    final text = answer;
    if (text == null) return [];
    final marker = 'SHOPPING_LIST:';
    final markerIndex = text.indexOf(marker);
    if (markerIndex < 0) return [];
    final section = text.substring(markerIndex + marker.length);
    final items = <Map<String, String>>[];
    for (final rawLine in section.split('\n')) {
      final line = rawLine.trim().replaceFirst(RegExp(r'^[•*\-]+\s*'), '');
      if (line.isEmpty) continue;
      final parts = line.split('|');
      final name = parts.first.trim();
      final quantity = parts.length > 1 ? parts.sublist(1).join('|').trim() : '';
      if (name.isNotEmpty) items.add({'name': name, 'quantity': quantity});
    }
    return items;
  }

  Future<void> askAssistant() async {
    final prompt = promptController.text.trim();
    if (prompt.isEmpty || loading) {
      if (prompt.isEmpty) showMessage(context, 'তোমার বাজেট, সদস্যসংখ্যা বা খাবারের পছন্দ লিখো।');
      return;
    }
    setState(() {
      loading = true;
      answer = null;
    });
    try {
      final model = FirebaseAI.googleAI().generativeModel(
        model: 'gemini-4-hydrogen',
      );
      final response = await model.generateContent([
        Content.text(
          'You are MessMate, a helpful and budget-conscious Bangla meal-planning assistant. '
          'Reply in natural Bangla. Give a practical meal plan, approximate quantities and useful cooking tips. '
          'At the very end, write a separate section with the exact heading SHOPPING_LIST: '
          'and then one item per line in this exact format: - item name | quantity. '
          'Do not put headings or explanations after the shopping list. '
          'Do not invent a member count if it is not supplied. User request: $prompt',
        ),
      ]);
      if (!mounted) return;
      setState(() => answer = response.text ?? 'কোনো পরামর্শ পাওয়া যায়নি। আবার চেষ্টা করো।');
    } catch (e) {
      if (mounted) showMessage(context, 'AI suggestion পাওয়া যায়নি: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> addSuggestedItems() async {
    final items = suggestedItems;
    if (items.isEmpty || addingSuggestedItems) return;
    setState(() => addingSuggestedItems = true);
    try {
      final batch = FirebaseFirestore.instance.batch();
      for (final item in items) {
        final ref = shoppingItems.doc();
        batch.set(ref, {
          'name': item['name'],
          'quantity': item['quantity'] ?? '',
          'checked': false,
          'createdBy': widget.user.uid,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
      if (mounted) showMessage(context, '${items.length}টি বাজারের আইটেম Shopping List-এ যোগ হয়েছে।');
    } catch (e) {
      if (mounted) showMessage(context, 'Shopping List-এ যোগ করা যায়নি: $e');
    } finally {
      if (mounted) setState(() => addingSuggestedItems = false);
    }
  }

  @override
  void dispose() {
    promptController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Card(
    elevation: 1,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(children: [
            Icon(Icons.auto_awesome, color: Colors.deepPurple),
            SizedBox(width: 8),
            Expanded(child: Text('AI Meal Assistant', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
          ]),
          const SizedBox(height: 8),
          const Text('তোমার বাজেট, সদস্যসংখ্যা, পছন্দ বা বাসায় থাকা উপকরণ লিখে খাবারের পরিকল্পনা ও বাজারের তালিকা তৈরি করো।'),
          const SizedBox(height: 12),
          TextField(
            controller: promptController,
            minLines: 2,
            maxLines: 4,
            decoration: inputDecoration('যেমন: ৫ জন, কম বাজেট, ৭ দিনের মেনু', Icons.restaurant_menu),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: loading ? null : askAssistant,
            icon: loading
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.auto_awesome),
            label: Text(loading ? 'পরিকল্পনা তৈরি হচ্ছে...' : 'পরামর্শ তৈরি করো'),
          ),
          if (answer != null) ...[
            const Divider(height: 24),
            SelectableText(answer!, style: const TextStyle(height: 1.5)),
            if (suggestedItems.isNotEmpty) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: addingSuggestedItems ? null : addSuggestedItems,
                icon: addingSuggestedItems
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.add_shopping_cart),
                label: Text(addingSuggestedItems ? 'যোগ হচ্ছে...' : 'Shopping List-এ আইটেম যোগ করো (${suggestedItems.length})'),
              ),
            ],
          ],
        ],
      ),
    ),
  );
}

class _ShoppingListCard extends StatefulWidget {
  final String messId;
  final User user;
  const _ShoppingListCard({required this.messId, required this.user});

  @override
  State<_ShoppingListCard> createState() => _ShoppingListCardState();
}

class _ShoppingListCardState extends State<_ShoppingListCard> {
  final nameController = TextEditingController();
  final quantityController = TextEditingController();
  bool adding = false;

  CollectionReference<Map<String, dynamic>> get items => FirebaseFirestore.instance
      .collection('messes')
      .doc(widget.messId)
      .collection('shoppingItems');

  Future<void> addItem() async {
    final name = nameController.text.trim();
    final quantity = quantityController.text.trim();
    if (name.isEmpty || adding) return;
    setState(() => adding = true);
    try {
      await items.add({
        'name': name,
        'quantity': quantity,
        'checked': false,
        'createdBy': widget.user.uid,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      nameController.clear();
      quantityController.clear();
    } catch (e) {
      if (mounted) showMessage(context, 'আইটেম যোগ করা যায়নি: $e');
    } finally {
      if (mounted) setState(() => adding = false);
    }
  }

  Future<void> toggleItem(DocumentSnapshot<Map<String, dynamic>> doc, bool checked) async {
    try {
      await doc.reference.update({'checked': checked, 'updatedAt': FieldValue.serverTimestamp()});
    } catch (e) {
      if (mounted) showMessage(context, 'আইটেম আপডেট করা যায়নি: $e');
    }
  }

  Future<void> deleteItem(DocumentSnapshot<Map<String, dynamic>> doc) async {
    try {
      await doc.reference.delete();
    } catch (e) {
      if (mounted) showMessage(context, 'আইটেম মুছতে পারিনি: $e');
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    quantityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(children: [
            Icon(Icons.shopping_cart_outlined, color: Colors.green),
            SizedBox(width: 8),
            Expanded(child: Text('Mess Shopping List', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
          ]),
          const SizedBox(height: 6),
          const Text('সব সদস্যের জন্য বাজারের তালিকা। কেনা হয়ে গেলে টিক চিহ্ন দাও।'),
          const SizedBox(height: 12),
          TextField(controller: nameController, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'পণ্যের নাম', hintText: 'যেমন: চাল')),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: TextField(controller: quantityController, decoration: const InputDecoration(labelText: 'পরিমাণ', hintText: 'যেমন: ৫ কেজি'))),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: adding ? null : addItem,
              child: adding ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.add),
            ),
          ]),
          const Divider(height: 24),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: items.orderBy('createdAt', descending: false).snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) return Text('Shopping List error: ${snapshot.error}');
              if (!snapshot.hasData) return const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator()));
              final docs = snapshot.data!.docs;
              if (docs.isEmpty) return const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Text('এখনো কোনো বাজারের আইটেম যোগ করা হয়নি।'));
              final completed = docs.where((d) => d.data()['checked'] == true).length;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$completed / ${docs.length}টি কেনা হয়েছে', style: TextStyle(color: Colors.grey.shade700, fontSize: 12)),
                  const SizedBox(height: 6),
                  ...docs.map((doc) {
                    final data = doc.data();
                    final checked = data['checked'] == true;
                    final quantity = (data['quantity'] ?? '').toString();
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Checkbox(value: checked, onChanged: (value) => toggleItem(doc, value ?? false)),
                      title: Text(
                        (data['name'] ?? 'Item').toString(),
                        style: TextStyle(decoration: checked ? TextDecoration.lineThrough : null, color: checked ? Colors.grey : null),
                      ),
                      subtitle: quantity.isEmpty ? null : Text(quantity),
                      trailing: IconButton(tooltip: 'Delete item', icon: const Icon(Icons.delete_outline), onPressed: () => deleteItem(doc)),
                    );
                  }),
                ],
              );
            },
          ),
        ],
      ),
    ),
  );
}

// =====================================================
// RATING
// =====================================================

class MealRatingScreen extends StatefulWidget {
  final String messId;
  final User user;
  const MealRatingScreen({super.key, required this.messId, required this.user});

  @override
  State<MealRatingScreen> createState() => _MealRatingScreenState();
}

class _MealRatingScreenState extends State<MealRatingScreen> {
  int stars = 5;
  final feedback = TextEditingController();
  bool saving = false;

  CollectionReference<Map<String, dynamic>> get ratings => FirebaseFirestore
      .instance
      .collection('messes')
      .doc(widget.messId)
      .collection('ratings');

  Future<void> submit() async {
    setState(() => saving = true);
    try {
      await ratings.doc(widget.user.uid).set({
        'uid': widget.user.uid,
        'stars': stars,
        'feedback': feedback.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) showMessage(context, 'Rating saved!');
    } catch (e) {
      if (mounted) showMessage(context, 'Could not save rating: $e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  void dispose() {
    feedback.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Meal Rating')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const Text(
                  'How was the meal?',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (i) {
                    final value = i + 1;
                    return IconButton(
                      iconSize: 36,
                      onPressed: () => setState(() => stars = value),
                      icon: Icon(
                        value <= stars ? Icons.star : Icons.star_border,
                        color: Colors.amber,
                      ),
                    );
                  }),
                ),
                Text('$stars / 5 stars'),
                const SizedBox(height: 10),
                TextField(
                  controller: feedback,
                  maxLines: 3,
                  decoration: inputDecoration(
                    'Feedback (optional)',
                    Icons.comment,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: saving ? null : submit,
                    child: Text(saving ? 'Saving...' : 'Submit Rating'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Member Feedback',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: ratings.orderBy('updatedAt', descending: true).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError)
              return Text('Rating error: ${snapshot.error}');
            if (!snapshot.hasData)
              return const Center(child: CircularProgressIndicator());
            if (snapshot.data!.docs.isEmpty)
              return const Text('No ratings yet.');
            return Column(
              children: snapshot.data!.docs.map((doc) {
                final data = doc.data();
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.star, color: Colors.amber),
                    title: Text('${data['stars'] ?? 0} / 5 stars'),
                    subtitle: Text('${data['feedback'] ?? ''}'),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    ),
  );
}


// =====================================================
// TENSORFLOW LITE - MEAL RECOMMENDATION
// =====================================================

class MealRecommendationScreen extends StatefulWidget {
  const MealRecommendationScreen({super.key});

  @override
  State<MealRecommendationScreen> createState() =>
      _MealRecommendationScreenState();
}

class _MealRecommendationScreenState extends State<MealRecommendationScreen> {
  final budgetController = TextEditingController(text: '1000');
  final membersController = TextEditingController(text: '4');

  Interpreter? interpreter;
  bool modelLoading = true;
  String? modelError;
  String diet = 'Non-vegetarian';
  String priority = 'Balanced';
  int? predictedClass;
  double? estimatedPerPersonBudget;
  List<double>? predictionScores;
  bool predicting = false;

  @override
  void initState() {
    super.initState();
    _loadModel();
  }

  Future<void> _loadModel() async {
    try {
      interpreter = await Interpreter.fromAsset(
        'assets/models/meal_recommender.tflite',
      );
    } catch (e) {
      modelError = e.toString();
    } finally {
      if (mounted) setState(() => modelLoading = false);
    }
  }

  void _runRecommendation() {
    final totalBudget = double.tryParse(budgetController.text.trim());
    final memberCount = int.tryParse(membersController.text.trim());

    if (totalBudget == null ||
        totalBudget <= 0 ||
        memberCount == null ||
        memberCount <= 0) {
      showMessage(context, 'Enter a valid budget and member count.');
      return;
    }
    if (interpreter == null) {
      showMessage(
        context,
        'Meal model is not ready. Check the model asset and restart the app.',
      );
      return;
    }

    setState(() => predicting = true);
    try {
      final perPersonBudget = totalBudget / memberCount;
      final budgetFeature = (perPersonBudget / 500.0).clamp(0.0, 1.0);
      final dietFeature = diet == 'Vegetarian' ? 0.0 : 1.0;
      final priorityFeature = switch (priority) {
        'Budget-friendly' => 0.0,
        'Balanced' => 0.5,
        _ => 1.0,
      };

      final input = [
        [budgetFeature, dietFeature, priorityFeature],
      ];
      final output = [
        List<double>.filled(3, 0.0),
      ];

      interpreter!.run(input, output);
      final scores = output.first;
      var bestIndex = 0;
      for (var i = 1; i < scores.length; i++) {
        if (scores[i] > scores[bestIndex]) bestIndex = i;
      }

      setState(() {
        predictedClass = bestIndex;
        estimatedPerPersonBudget = perPersonBudget;
        predictionScores = scores;
      });
    } catch (e) {
      showMessage(context, 'Recommendation failed: $e');
    } finally {
      if (mounted) setState(() => predicting = false);
    }
  }

  String get recommendationTitle {
    switch (predictedClass) {
      case 0:
        return 'Budget-friendly meal plan';
      case 1:
        return 'Balanced meal plan';
      case 2:
        return 'Protein-focused meal plan';
      default:
        return '';
    }
  }

  List<String> get mealSuggestions {
    final vegetarian = diet == 'Vegetarian';
    switch (predictedClass) {
      case 0:
        return vegetarian
            ? [
                'Rice with lentil dal',
                'Seasonal vegetable curry',
                'Chickpea or soybean curry',
                'Homemade khichuri',
              ]
            : [
                'Rice with lentil dal',
                'Egg curry',
                'Seasonal vegetable curry',
                'Homemade khichuri',
              ];
      case 1:
        return vegetarian
            ? [
                'Rice, dal and mixed vegetables',
                'Chickpea curry',
                'Seasonal fruit or yogurt',
                'Vegetable khichuri',
              ]
            : [
                'Rice, dal and seasonal vegetables',
                'Fish or egg curry',
                'Chicken curry (occasionally)',
                'Seasonal fruit',
              ];
      case 2:
        return vegetarian
            ? [
                'Soybean or chickpea curry',
                'Lentil dal',
                'Peanuts or roasted chana',
                'Rice with mixed vegetables',
              ]
            : [
                'Egg curry',
                'Fish or chicken curry',
                'Lentil dal',
                'Rice with vegetables',
              ];
      default:
        return [];
    }
  }

  @override
  void dispose() {
    budgetController.dispose();
    membersController.dispose();
    interpreter?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('TFLite Meal Recommendation')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.model_training, color: Colors.teal),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'On-device ML recommendation',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Enter the total meal budget and number of members. '
                      'The TensorFlow Lite model runs locally on this device.',
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: budgetController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: inputDecoration(
                        'Total budget (BDT)',
                        Icons.account_balance_wallet_outlined,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: membersController,
                      keyboardType: TextInputType.number,
                      decoration: inputDecoration(
                        'Number of members',
                        Icons.groups_outlined,
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: diet,
                      decoration: inputDecoration(
                        'Food preference',
                        Icons.restaurant_menu,
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'Vegetarian',
                          child: Text('Vegetarian'),
                        ),
                        DropdownMenuItem(
                          value: 'Non-vegetarian',
                          child: Text('Non-vegetarian'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            diet = value;
                            predictedClass = null;
                            predictionScores = null;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: priority,
                      decoration: inputDecoration(
                        'Meal priority',
                        Icons.tune,
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'Budget-friendly',
                          child: Text('Budget-friendly'),
                        ),
                        DropdownMenuItem(
                          value: 'Balanced',
                          child: Text('Balanced'),
                        ),
                        DropdownMenuItem(
                          value: 'High protein',
                          child: Text('High protein'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            priority = value;
                            predictedClass = null;
                            predictionScores = null;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 14),
                    if (modelLoading)
                      const Center(child: CircularProgressIndicator())
                    else if (modelError != null)
                      Text(
                        'Model loading error: $modelError\n'
                        'Generate assets/models/meal_recommender.tflite '
                        'using tools/create_meal_model.py, then restart.',
                        style: const TextStyle(color: Colors.red),
                      )
                    else
                      FilledButton.icon(
                        onPressed: predicting ? null : _runRecommendation,
                        icon: predicting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.auto_awesome),
                        label: Text(
                          predicting
                              ? 'Analysing...'
                              : 'Get meal recommendation',
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (predictedClass != null) ...[
              const SizedBox(height: 14),
              Card(
                color: Theme.of(context).colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'TFLite prediction',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        recommendationTitle,
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Estimated budget per member: BDT '
                        '${(estimatedPerPersonBudget ?? 0).toStringAsFixed(2)}',
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Suggested meal ideas',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      ...mealSuggestions.map(
                        (meal) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.check_circle_outline,
                                size: 18,
                                color: Colors.green,
                              ),
                              const SizedBox(width: 8),
                              Expanded(child: Text(meal)),
                            ],
                          ),
                        ),
                      ),
                      if (predictionScores != null) ...[
                        const Divider(height: 24),
                        const Text(
                          'Model output scores',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        ...List.generate(3, (index) {
                          const labels = [
                            'Budget-friendly',
                            'Balanced',
                            'Protein-focused',
                          ];
                          final score = predictionScores![index]
                              .clamp(0.0, 1.0)
                              .toDouble();
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${labels[index]} · ${(score * 100).toStringAsFixed(1)}%',
                                ),
                                LinearProgressIndicator(value: score),
                              ],
                            ),
                          );
                        }),
                      ],
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            const Text(
              'Prototype note: this demonstration model is trained on a '
              'small synthetic example dataset. It demonstrates on-device '
              'TensorFlow Lite inference and is not a nutrition or medical tool.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      );
}

// =====================================================
// EXPENSE MANAGEMENT + PROFESSIONAL PDF REPORTS
// =====================================================

class ExpenseReportScreen extends StatefulWidget {
  final String messId;
  final User user;

  const ExpenseReportScreen({
    super.key,
    required this.messId,
    required this.user,
  });

  @override
  State<ExpenseReportScreen> createState() => _ExpenseReportScreenState();
}

class _ExpenseReportScreenState extends State<ExpenseReportScreen> {
  final titleController = TextEditingController();
  final amountController = TextEditingController();

  static const categories = [
    'Bazar',
    'Gas',
    'Electricity',
    'Water',
    'Internet',
    'Other',
  ];

  String selectedCategory = 'Bazar';
  DateTime expenseDate = DateUtils.dateOnly(DateTime.now());
  DateTime selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  bool saving = false;
  bool generatingReport = false;

  CollectionReference<Map<String, dynamic>> get expenses =>
      FirebaseFirestore.instance
          .collection('messes')
          .doc(widget.messId)
          .collection('expenses');

  CollectionReference<Map<String, dynamic>> get mealPlans =>
      FirebaseFirestore.instance
          .collection('messes')
          .doc(widget.messId)
          .collection('mealPlans');

  CollectionReference<Map<String, dynamic>> get ratings =>
      FirebaseFirestore.instance
          .collection('messes')
          .doc(widget.messId)
          .collection('ratings');

  String _monthLabel(DateTime value) {
    const names = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${names[value.month - 1]} ${value.year}';
  }

  String _dateLabel(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/'
      '${value.month.toString().padLeft(2, '0')}/${value.year}';

  DateTime? _asDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  bool _isInSelectedMonth(dynamic value) {
    final date = _asDate(value);
    return date != null &&
        date.year == selectedMonth.year &&
        date.month == selectedMonth.month;
  }

  Future<void> _pickExpenseDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: expenseDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => expenseDate = DateUtils.dateOnly(picked));
    }
  }

  Future<void> _pickMonth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedMonth,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Choose any date in the report month',
    );
    if (picked != null && mounted) {
      setState(() => selectedMonth = DateTime(picked.year, picked.month));
    }
  }

  Future<void> _addExpense() async {
    final title = titleController.text.trim();
    final amount = double.tryParse(amountController.text.trim());

    if (title.isEmpty || amount == null || amount <= 0) {
      showMessage(context, 'Enter an expense name and a valid amount.');
      return;
    }

    setState(() => saving = true);
    try {
      await expenses.add({
        'title': title,
        'amount': amount,
        'category': selectedCategory,
        'expenseDate': Timestamp.fromDate(expenseDate),
        'createdBy': widget.user.uid,
        'createdByName':
            widget.user.displayName ?? widget.user.email ?? 'Member',
        'createdAt': FieldValue.serverTimestamp(),
      });
      titleController.clear();
      amountController.clear();
      if (mounted) showMessage(context, 'Expense added successfully.');
    } catch (e) {
      if (mounted) showMessage(context, 'Could not add expense: $e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<Uint8List> _buildPdf({
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> expenseDocs,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> planDocs,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> ratingDocs,
    required double total,
    required Map<String, double> categoryTotals,
  }) async {
    final regularFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSansBengali-Regular.ttf'),
    );
    final boldFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSansBengali-Bold.ttf'),
    );

    final averageRating = ratingDocs.isEmpty
        ? 0.0
        : ratingDocs.fold<double>(
              0,
              (sum, doc) =>
                  sum + ((doc.data()['stars'] as num?)?.toDouble() ?? 0),
            ) /
            ratingDocs.length;

    pw.Widget makeTable(List<String> headers, List<List<String>> rows) {
      pw.Widget cell(
        String text, {
        bool header = false,
      }) =>
          pw.Padding(
            padding: const pw.EdgeInsets.all(6),
            child: pw.Text(
              text,
              style: pw.TextStyle(
                font: header ? boldFont : regularFont,
                fontSize: 9,
              ),
            ),
          );

      return pw.Table(
        border: pw.TableBorder.all(color: pdfcore.PdfColors.grey300),
        children: [
          pw.TableRow(
            decoration: const pw.BoxDecoration(
              color: pdfcore.PdfColors.green100,
            ),
            children: headers.map((value) => cell(value, header: true)).toList(),
          ),
          ...rows.map(
            (row) => pw.TableRow(
              children: row.map((value) => cell(value)).toList(),
            ),
          ),
        ],
      );
    }

    final expenseRows = expenseDocs.map((doc) {
      final data = doc.data();
      final date = _asDate(data['expenseDate']);
      final amount = (data['amount'] as num?)?.toDouble() ?? 0;
      return [
        date == null ? '-' : _dateLabel(date),
        (data['title'] ?? '').toString(),
        (data['category'] ?? 'Other').toString(),
        'BDT ${amount.toStringAsFixed(2)}',
      ];
    }).toList();

    final planRows = planDocs.map((doc) {
      final data = doc.data();
      final date = _asDate(data['date']);
      return [
        date == null ? '-' : _dateLabel(date),
        (data['title'] ?? 'Meal').toString(),
      ];
    }).toList();

    final categoryRows = categoryTotals.entries
        .map(
          (entry) => [
            entry.key,
            'BDT ${entry.value.toStringAsFixed(2)}',
          ],
        )
        .toList();

    final pdf = pw.Document();
    pdf.addPage(
      pw.MultiPage(
        pageFormat: pdfcore.PdfPageFormat.a4,
        theme: pw.ThemeData.withFont(base: regularFont, bold: boldFont),
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text(
              'MessMate - Monthly Management Report',
              style: pw.TextStyle(font: boldFont, fontSize: 19),
            ),
          ),
          pw.Text('Reporting period: ${_monthLabel(selectedMonth)}'),
          pw.SizedBox(height: 14),
          pw.Text(
            'Executive Summary',
            style: pw.TextStyle(font: boldFont, fontSize: 14),
          ),
          pw.SizedBox(height: 6),
          makeTable(
            ['Metric', 'Value'],
            [
              ['Total expenses', 'BDT ${total.toStringAsFixed(2)}'],
              ['Expense entries', '${expenseDocs.length}'],
              ['Meal plans', '${planDocs.length}'],
              ['Ratings received', '${ratingDocs.length}'],
              ['Average rating', '${averageRating.toStringAsFixed(2)} / 5'],
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Expense Breakdown',
            style: pw.TextStyle(font: boldFont, fontSize: 14),
          ),
          pw.SizedBox(height: 6),
          makeTable(
            ['Category', 'Total'],
            categoryRows.isEmpty ? [['No expenses', 'BDT 0.00']] : categoryRows,
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Expense Details',
            style: pw.TextStyle(font: boldFont, fontSize: 14),
          ),
          pw.SizedBox(height: 6),
          makeTable(
            ['Date', 'Description', 'Category', 'Amount'],
            expenseRows.isEmpty
                ? [['-', 'No expense entries', '-', 'BDT 0.00']]
                : expenseRows,
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Meal Plan Summary',
            style: pw.TextStyle(font: boldFont, fontSize: 14),
          ),
          pw.SizedBox(height: 6),
          makeTable(
            ['Date', 'Meal'],
            planRows.isEmpty ? [['-', 'No meal plans']] : planRows,
          ),
          pw.SizedBox(height: 18),
          pw.Text(
            'Generated by MessMate · ${_dateLabel(DateTime.now())}',
            style: pw.TextStyle(
              font: regularFont,
              fontSize: 8,
              color: pdfcore.PdfColors.grey700,
            ),
          ),
        ],
      ),
    );

    return pdf.save();
  }

  Future<void> _sharePdf({
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> expenseDocs,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> planDocs,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> ratingDocs,
    required double total,
    required Map<String, double> categoryTotals,
  }) async {
    setState(() => generatingReport = true);
    try {
      final bytes = await _buildPdf(
        expenseDocs: expenseDocs,
        planDocs: planDocs,
        ratingDocs: ratingDocs,
        total: total,
        categoryTotals: categoryTotals,
      );
      await Printing.sharePdf(
        bytes: bytes,
        filename:
            'messmate_report_${selectedMonth.year}_${selectedMonth.month.toString().padLeft(2, '0')}.pdf',
      );
    } catch (e) {
      if (mounted) showMessage(context, 'Could not create PDF report: $e');
    } finally {
      if (mounted) setState(() => generatingReport = false);
    }
  }

  Future<void> _printPdf({
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> expenseDocs,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> planDocs,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> ratingDocs,
    required double total,
    required Map<String, double> categoryTotals,
  }) async {
    setState(() => generatingReport = true);
    try {
      final bytes = await _buildPdf(
        expenseDocs: expenseDocs,
        planDocs: planDocs,
        ratingDocs: ratingDocs,
        total: total,
        categoryTotals: categoryTotals,
      );
      await Printing.layoutPdf(onLayout: (_) async => bytes);
    } catch (e) {
      if (mounted) showMessage(context, 'Could not open print preview: $e');
    } finally {
      if (mounted) setState(() => generatingReport = false);
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Expenses & Reports')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Add Mess Expense',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: titleController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: inputDecoration(
                        'Expense description',
                        Icons.shopping_bag_outlined,
                        hint: 'e.g. Rice, vegetables, gas bill',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: amountController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: inputDecoration(
                        'Amount (BDT)',
                        Icons.payments_outlined,
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: selectedCategory,
                      decoration: inputDecoration(
                        'Category',
                        Icons.category_outlined,
                      ),
                      items: categories
                          .map(
                            (category) => DropdownMenuItem(
                              value: category,
                              child: Text(category),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => selectedCategory = value);
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _pickExpenseDate,
                      icon: const Icon(Icons.calendar_month),
                      label: Text('Expense date: ${_dateLabel(expenseDate)}'),
                    ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      onPressed: saving ? null : _addExpense,
                      icon: saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.add),
                      label: Text(saving ? 'Saving...' : 'Add Expense'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: ListTile(
                leading: const Icon(Icons.calendar_month, color: Colors.indigo),
                title: const Text('Report month'),
                subtitle: Text(_monthLabel(selectedMonth)),
                trailing: const Icon(Icons.edit_calendar),
                onTap: _pickMonth,
              ),
            ),
            const SizedBox(height: 8),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: expenses
                  .orderBy('expenseDate', descending: true)
                  .snapshots(),
              builder: (context, expenseSnapshot) {
                if (expenseSnapshot.hasError) {
                  return Text('Expense error: ${expenseSnapshot.error}');
                }
                if (!expenseSnapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final allExpenses = expenseSnapshot.data!.docs;
                final monthExpenses = allExpenses
                    .where((doc) =>
                        _isInSelectedMonth(doc.data()['expenseDate']))
                    .toList();
                final total = monthExpenses.fold<double>(
                  0,
                  (sum, doc) =>
                      sum + ((doc.data()['amount'] as num?)?.toDouble() ?? 0),
                );
                final categoryTotals = <String, double>{};
                for (final doc in monthExpenses) {
                  final data = doc.data();
                  final category = (data['category'] ?? 'Other').toString();
                  categoryTotals[category] =
                      (categoryTotals[category] ?? 0) +
                          ((data['amount'] as num?)?.toDouble() ?? 0);
                }

                return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: mealPlans
                      .orderBy('date', descending: true)
                      .limit(500)
                      .snapshots(),
                  builder: (context, planSnapshot) {
                    if (planSnapshot.hasError) {
                      return Text('Meal plan report error: ${planSnapshot.error}');
                    }
                    if (!planSnapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final monthPlans = planSnapshot.data!.docs
                        .where((doc) =>
                            _isInSelectedMonth(doc.data()['date']))
                        .toList();

                    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: ratings.snapshots(),
                      builder: (context, ratingSnapshot) {
                        if (ratingSnapshot.hasError) {
                          return Text('Rating report error: ${ratingSnapshot.error}');
                        }
                        if (!ratingSnapshot.hasData) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        final ratingDocs = ratingSnapshot.data!.docs;
                        final averageRating = ratingDocs.isEmpty
                            ? 0.0
                            : ratingDocs.fold<double>(
                                  0,
                                  (sum, doc) =>
                                      sum +
                                      ((doc.data()['stars'] as num?)
                                              ?.toDouble() ??
                                          0),
                                ) /
                                ratingDocs.length;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            GridView.count(
                              crossAxisCount: 2,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              childAspectRatio: 1.65,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                              children: [
                                _ReportMetricCard(
                                  title: 'Total expenses',
                                  value: '৳${total.toStringAsFixed(0)}',
                                  icon: Icons.payments,
                                  color: Colors.deepOrange,
                                ),
                                _ReportMetricCard(
                                  title: 'Expense entries',
                                  value: '${monthExpenses.length}',
                                  icon: Icons.receipt_long,
                                  color: Colors.indigo,
                                ),
                                _ReportMetricCard(
                                  title: 'Meal plans',
                                  value: '${monthPlans.length}',
                                  icon: Icons.restaurant_menu,
                                  color: Colors.green,
                                ),
                                _ReportMetricCard(
                                  title: 'Average rating',
                                  value: '${averageRating.toStringAsFixed(1)} / 5',
                                  icon: Icons.star,
                                  color: Colors.orange,
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Category breakdown',
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    if (categoryTotals.isEmpty)
                                      const Text('No expenses for this month.')
                                    else
                                      ...categoryTotals.entries.map(
                                        (entry) => ListTile(
                                          dense: true,
                                          contentPadding: EdgeInsets.zero,
                                          title: Text(entry.key),
                                          trailing: Text(
                                            '৳${entry.value.toStringAsFixed(2)}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed: generatingReport
                                        ? null
                                        : () => _sharePdf(
                                              expenseDocs: monthExpenses,
                                              planDocs: monthPlans,
                                              ratingDocs: ratingDocs,
                                              total: total,
                                              categoryTotals: categoryTotals,
                                            ),
                                    icon: const Icon(Icons.share),
                                    label: const Text('Share PDF'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: generatingReport
                                        ? null
                                        : () => _printPdf(
                                              expenseDocs: monthExpenses,
                                              planDocs: monthPlans,
                                              ratingDocs: ratingDocs,
                                              total: total,
                                              categoryTotals: categoryTotals,
                                            ),
                                    icon: const Icon(Icons.print),
                                    label: const Text('Print / Preview'),
                                  ),
                                ),
                              ],
                            ),
                            if (generatingReport)
                              const Padding(
                                padding: EdgeInsets.all(8),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              ),
                            const SizedBox(height: 14),
                            const Text(
                              'Expense history',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (monthExpenses.isEmpty)
                              const Card(
                                child: Padding(
                                  padding: EdgeInsets.all(16),
                                  child: Text(
                                    'No expense records for this month yet.',
                                  ),
                                ),
                              )
                            else
                              ...monthExpenses.map((doc) {
                                final data = doc.data();
                                final date = _asDate(data['expenseDate']);
                                final amount =
                                    (data['amount'] as num?)?.toDouble() ?? 0;
                                return Card(
                                  child: ListTile(
                                    leading: const CircleAvatar(
                                      child: Icon(Icons.receipt_long),
                                    ),
                                    title: Text(
                                      (data['title'] ?? 'Expense').toString(),
                                    ),
                                    subtitle: Text(
                                      '${data['category'] ?? 'Other'}'
                                      ' · ${date == null ? '-' : _dateLabel(date)}'
                                      '\nAdded by ${data['createdByName'] ?? 'Member'}',
                                    ),
                                    isThreeLine: true,
                                    trailing: SizedBox(
                                      width: 104,
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: [
                                          Flexible(
                                            child: Text(
                                              '৳${amount.toStringAsFixed(0)}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          IconButton(
                                            tooltip: 'Delete expense',
                                            onPressed: () async {
                                              try {
                                                await doc.reference.delete();
                                              } catch (e) {
                                                if (mounted) {
                                                  showMessage(
                                                    context,
                                                    'Could not delete expense: $e',
                                                  );
                                                }
                                              }
                                            },
                                            icon: const Icon(
                                              Icons.delete_outline,
                                              color: Colors.red,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }),
                          ],
                        );
                      },
                    );
                  },
                );
              },
            ),
          ],
        ),
      );
}

class _ReportMetricCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _ReportMetricCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color),
              const SizedBox(height: 5),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      );
}


// =====================================================
// OPENSTREETMAP
// =====================================================

class MessMapScreen extends StatefulWidget {
  final String messId;
  final bool isManager;
  const MessMapScreen({
    super.key,
    required this.messId,
    required this.isManager,
  });

  @override
  State<MessMapScreen> createState() => _MessMapScreenState();
}

class _MessMapScreenState extends State<MessMapScreen> {
  static const LatLng defaultCenter = LatLng(22.460, 91.780);
  bool saving = false;

  DocumentReference<Map<String, dynamic>> get messRef =>
      FirebaseFirestore.instance.collection('messes').doc(widget.messId);

  Future<void> pinLocation(LatLng point) async {
    if (!widget.isManager) return;
    setState(() => saving = true);
    try {
      await messRef.update({
        'locationLat': point.latitude,
        'locationLng': point.longitude,
        'locationUpdatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) showMessage(context, 'Mess location saved!');
    } catch (e) {
      if (mounted) showMessage(context, 'Could not save location: $e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Mess Location')),
    body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: messRef.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('${snapshot.error}'));
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const Center(child: CircularProgressIndicator());
        }
        final data = snapshot.data!.data()!;
        final lat = data['locationLat'];
        final lng = data['locationLng'];
        final saved = lat is num && lng is num
            ? LatLng(lat.toDouble(), lng.toDouble())
            : null;
        final center = saved ?? defaultCenter;
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(10),
              child: Text(
                widget.isManager
                    ? 'Manager: tap the map to save your actual Mess location.'
                    : 'Map location saved by the Manager.',
              ),
            ),
            Expanded(
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: center,
                  initialZoom: 15,
                  onTap: (tapPosition, point) => pinLocation(point),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.messmate.app',
                  ),
                  if (saved != null)
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: saved,
                          width: 50,
                          height: 50,
                          child: const Icon(
                            Icons.location_pin,
                            color: Colors.red,
                            size: 48,
                          ),
                        ),
                      ],
                    ),
                  const RichAttributionWidget(
                    attributions: [
                      TextSourceAttribution('© OpenStreetMap contributors'),
                    ],
                  ),
                ],
              ),
            ),
            if (saving) const LinearProgressIndicator(),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Text(
                saved == null
                    ? 'No location saved. Map starts near Chattogram as a guide only.'
                    : 'Saved coordinates: ${saved.latitude.toStringAsFixed(5)}, '
                          '${saved.longitude.toStringAsFixed(5)}',
              ),
            ),
          ],
        );
      },
    ),
  );
}

// =====================================================
// EMBEDDED VIDEO
// =====================================================

class VideoTutorialScreen extends StatefulWidget {
  const VideoTutorialScreen({super.key});
  @override
  State<VideoTutorialScreen> createState() => _VideoTutorialScreenState();
}

class _VideoTutorialScreenState extends State<VideoTutorialScreen> {
  late final VideoPlayerController controller;
  late final Future<void> initialized;

  @override
  void initState() {
    super.initState();
    controller = VideoPlayerController.networkUrl(
      Uri.parse(
        'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
      ),
    );
    initialized = controller.initialize();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Embedded Video')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Video plays inside MessMate',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        FutureBuilder<void>(
          future: initialized,
          builder: (context, snapshot) {
            if (snapshot.hasError)
              return Text('Video error: ${snapshot.error}');
            if (snapshot.connectionState != ConnectionState.done) {
              return const SizedBox(
                height: 220,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            return Column(
              children: [
                AspectRatio(
                  aspectRatio: controller.value.aspectRatio,
                  child: VideoPlayer(controller),
                ),
                VideoProgressIndicator(controller, allowScrubbing: true),
                IconButton(
                  iconSize: 42,
                  icon: Icon(
                    controller.value.isPlaying
                        ? Icons.pause_circle
                        : Icons.play_circle,
                  ),
                  onPressed: () => setState(() {
                    controller.value.isPlaying
                        ? controller.pause()
                        : controller.play();
                  }),
                ),
              ],
            );
          },
        ),
        const Text(
          'Sample tutorial video. A MessMate-specific video URL can be added later.',
        ),
      ],
    ),
  );
}

// =====================================================
// GRAPHQL DEMO + TAILWIND / SASS / tRPC EXAMPLES
// =====================================================

class TechnologyLabScreen extends StatefulWidget {
  const TechnologyLabScreen({super.key});
  @override
  State<TechnologyLabScreen> createState() => _TechnologyLabScreenState();
}

class _TechnologyLabScreenState extends State<TechnologyLabScreen> {
  late Future<List<Map<String, dynamic>>> countries;

  @override
  void initState() {
    super.initState();
    countries = fetchCountries();
  }

  Future<List<Map<String, dynamic>>> fetchCountries() async {
    final client = GraphQLClient(
      link: HttpLink('https://countries.trevorblades.com/'),
      cache: GraphQLCache(store: InMemoryStore()),
    );
    final result = await client.query(
      QueryOptions(
        document: gql(r'''
        query GetCountries {
          countries { code name emoji }
        }
      '''),
        fetchPolicy: FetchPolicy.networkOnly,
      ),
    );
    if (result.hasException) throw Exception(result.exception.toString());
    final list = result.data?['countries'] as List<dynamic>? ?? [];
    return list
        .take(25)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Technology Lab')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'GraphQL — Live API request',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const Text(
          'This queries a public Countries GraphQL API. MessMate continues to use Firebase.',
        ),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: countries,
          builder: (context, snapshot) {
            if (snapshot.hasError)
              return Text('GraphQL error: ${snapshot.error}');
            if (!snapshot.hasData)
              return const Center(child: CircularProgressIndicator());
            return Column(
              children: snapshot.data!
                  .map(
                    (c) => Card(
                      child: ListTile(
                        leading: Text(
                          '${c['emoji'] ?? '🌍'}',
                          style: const TextStyle(fontSize: 24),
                        ),
                        title: Text('${c['name']}'),
                        trailing: Text('${c['code']}'),
                      ),
                    ),
                  )
                  .toList(),
            );
          },
        ),
        OutlinedButton.icon(
          onPressed: () => setState(() => countries = fetchCountries()),
          icon: const Icon(Icons.refresh),
          label: const Text('Retry GraphQL query'),
        ),
        const SizedBox(height: 14),
        _CodeInfoCard(
          title: 'Tailwind CSS (Web only)',
          description: 'Flutter does not compile Tailwind. This is a web styling example; Flutter uses ThemeData and widgets.',
          code: '<div class="rounded-xl bg-green-600 p-4 text-white shadow-lg">MessMate</div>',
        ),
        _CodeInfoCard(
          title: 'Sass / SCSS (Web only)',
          description: 'Sass is a CSS preprocessor. This SCSS example is for a web project, not native Flutter styling.',
          code: r'''
$brand-green: #2e7d32;
.mess-card {
  border-radius: 16px;
  padding: 16px;
  background: lighten($brand-green, 48%);
  .title { color: $brand-green; font-weight: 700; }
}''',
        ),
        _CodeInfoCard(
          title: 'tRPC (TypeScript server required)',
          description: 'tRPC needs a TypeScript backend. We demonstrate the pattern; the live API demo above uses GraphQL.',
          code: '''
const appRouter = router({
  hello: publicProcedure
    .input(z.object({ name: z.string() }))
    .query(({ input }) => ({
      greeting: `Hello \${input.name}`
    }))
});''',
        ),
      ],
    ),
  );
}

class _CodeInfoCard extends StatelessWidget {
  final String title;
  final String description;
  final String code;
  const _CodeInfoCard({
    required this.title,
    required this.description,
    required this.code,
  });

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(top: 12),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(description),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(10),
            ),
            child: SelectableText(
              code,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ),
        ],
      ),
    ),
  );
}

// =====================================================
// REUSABLE WIDGETS
// =====================================================

InputDecoration inputDecoration(
  String label,
  IconData icon, {
  String? hint,
  Widget? suffix,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: Icon(icon),
    suffixIcon: suffix,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  );
}

Widget profileRow(IconData icon, String label, String value) {
  return ListTile(
    leading: Icon(icon, color: Colors.green),
    title: Text(label, style: const TextStyle(color: Colors.grey)),
    subtitle: Text(
      value,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
    ),
  );
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
  );
}
