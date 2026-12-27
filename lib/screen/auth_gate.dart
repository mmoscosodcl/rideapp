import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:rideapp/screen/auth_screen.dart';
import 'package:rideapp/screen/home.dart';
import 'package:rideapp/services/auth_service.dart';

/// Listens to Firebase Authentication state and routes between [AuthScreen]
/// and [MyHomePage].
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();

    return StreamBuilder<User?>(
      stream: authService.authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData) {
          return const MyHomePage(title: 'Rideapp');
        }

        return const AuthScreen();
      },
    );
  }
}
