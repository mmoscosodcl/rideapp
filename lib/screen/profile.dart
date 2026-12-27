import 'package:flutter/material.dart';
import 'package:rideapp/services/auth_service.dart';
import 'package:rideapp/services/firestore_service.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _authService = AuthService();
  final _firestoreService = FirestoreService();

  Future<void> _showEditDialog(UserProfile profile) async {
    final nameCtrl = TextEditingController(text: profile.displayName);
    final locationCtrl = TextEditingController(text: profile.location ?? '');
    final phoneCtrl = TextEditingController(text: profile.phone ?? '');
    final ageCtrl = TextEditingController(
      text: profile.age?.toString() ?? '',
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Profile'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Display Name'),
              ),
              TextField(
                controller: ageCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Age'),
              ),
              TextField(
                controller: locationCtrl,
                decoration: const InputDecoration(labelText: 'Location'),
              ),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true && mounted) {
      final parsedAge = int.tryParse(ageCtrl.text.trim());
      final updated = UserProfile(
        uid: profile.uid,
        displayName: nameCtrl.text.trim().isEmpty
            ? profile.displayName
            : nameCtrl.text.trim(),
        email: profile.email,
        age: parsedAge,
        location: locationCtrl.text.trim().isEmpty
            ? null
            : locationCtrl.text.trim(),
        phone:
            phoneCtrl.text.trim().isEmpty ? null : phoneCtrl.text.trim(),
      );
      try {
        await _firestoreService.updateUserProfile(updated);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Profile updated in Firestore.')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to update profile: $e')),
          );
        }
      }
    }

    nameCtrl.dispose();
    locationCtrl.dispose();
    phoneCtrl.dispose();
    ageCtrl.dispose();
  }

  Future<void> _signOut() async {
    await _authService.signOut();
    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
          title: const Text('User Profile'),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Sign Out',
              onPressed: _signOut,
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.person), text: 'Profile'),
              Tab(icon: Icon(Icons.settings), text: 'Settings'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            if (user == null)
              const Center(child: Text('Not signed in'))
            else
              StreamBuilder<UserProfile?>(
                stream: _firestoreService.watchUserProfile(user.uid),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final profile = snapshot.data;
                  final displayName = profile?.displayName ??
                      user.displayName ??
                      (user.isAnonymous ? 'Guest Rider' : 'Rider');
                  final email = profile?.email ??
                      user.email ??
                      'Anonymous session';
                  final initial = displayName.isNotEmpty
                      ? displayName[0].toUpperCase()
                      : 'R';

                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: 48,
                          backgroundColor:
                              Theme.of(context).colorScheme.primaryContainer,
                          child: Text(
                            initial,
                            style: Theme.of(context)
                                .textTheme
                                .headlineLarge
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onPrimaryContainer,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          displayName,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          email,
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Chip(
                          avatar: Icon(
                            profile != null
                                ? Icons.cloud_done
                                : Icons.person_outline,
                            size: 18,
                          ),
                          label: Text(
                            profile != null
                                ? 'Synced with Cloud Firestore'
                                : 'Firebase Auth session',
                          ),
                        ),
                        const SizedBox(height: 16),
                        Card(
                          child: Column(
                            children: [
                              ListTile(
                                leading: const Icon(Icons.cake_outlined),
                                title: const Text('Age'),
                                subtitle: Text(
                                  profile?.age?.toString() ?? 'Not set',
                                ),
                              ),
                              const Divider(height: 1),
                              ListTile(
                                leading: const Icon(Icons.location_on_outlined),
                                title: const Text('Location'),
                                subtitle: Text(
                                  profile?.location ?? 'Not set',
                                ),
                              ),
                              const Divider(height: 1),
                              ListTile(
                                leading: const Icon(Icons.phone_outlined),
                                title: const Text('Phone'),
                                subtitle: Text(
                                  profile?.phone ?? 'Not set',
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (profile != null) ...[
                              FilledButton.icon(
                                onPressed: () => _showEditDialog(profile),
                                icon: const Icon(Icons.edit),
                                label: const Text('Edit'),
                              ),
                              const SizedBox(width: 12),
                            ],
                            OutlinedButton.icon(
                              onPressed: _signOut,
                              icon: const Icon(Icons.logout),
                              label: const Text('Sign Out'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ListView(
              children: const [
                ListTile(
                  leading: Icon(Icons.account_circle),
                  title: Text('Account Membership'),
                  subtitle: Text('Manage your account membership details'),
                ),
                ListTile(
                  leading: Icon(Icons.privacy_tip),
                  title: Text('Privacy Preferences'),
                  subtitle: Text('Adjust your privacy settings'),
                ),
                ListTile(
                  leading: Icon(Icons.format_paint),
                  title: Text('Format Preferences'),
                  subtitle: Text('Customize the format of the app'),
                ),
                ListTile(
                  leading: Icon(Icons.color_lens),
                  title: Text('Appearance Preferences'),
                  subtitle: Text('Change the look and feel of the app'),
                ),
                ListTile(
                  leading: Icon(Icons.people),
                  title: Text('Community Preferences'),
                  subtitle: Text('Manage your community settings'),
                ),
                ListTile(
                  leading: Icon(Icons.share),
                  title: Text('Social Network Preferences'),
                  subtitle: Text('Connect your social media accounts'),
                ),
                ListTile(
                  leading: Icon(Icons.notifications),
                  title: Text('Notification Preferences'),
                  subtitle: Text('Control your notification settings'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
