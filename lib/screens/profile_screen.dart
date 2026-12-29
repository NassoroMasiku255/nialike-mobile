import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../main.dart';
import '../services/api_client.dart';
import '../widgets/ui_kit.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();

  final _curPassCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _confPassCtrl = TextEditingController();

  bool _savingProfile = false;
  bool _savingPass = false;

  @override
  void initState() {
    super.initState();
    _syncFromUser();
  }

  void _syncFromUser() {
    final u = ApiClient.instance.currentUser ?? {};
    _nameCtrl.text = (u['name'] ?? '').toString();
    _phoneCtrl.text = (u['phone_number'] ?? '').toString();
    _emailCtrl.text = (u['email'] ?? '').toString();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _curPassCtrl.dispose();
    _newPassCtrl.dispose();
    _confPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    final ok = await confirmDialog(
      context,
      title: 'Update Profile',
      message: 'Save changes to your profile details?',
      confirmLabel: 'Save',
    );
    if (!ok) return;
    setState(() => _savingProfile = true);
    try {
      await ApiClient.instance.updateProfile(
        name: _nameCtrl.text,
        phoneNumber: _phoneCtrl.text,
        email: _emailCtrl.text,
      );
      if (mounted) {
        _syncFromUser();
        showSnack(context, 'Profile updated.');
      }
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _savingProfile = false);
    }
  }

  Future<void> _changePassword() async {
    setState(() => _savingPass = true);
    try {
      await ApiClient.instance.updatePassword(
        currentPassword: _curPassCtrl.text,
        password: _newPassCtrl.text,
        passwordConfirmation: _confPassCtrl.text,
      );
      _curPassCtrl.clear();
      _newPassCtrl.clear();
      _confPassCtrl.clear();
      if (mounted) showSnack(context, 'Password updated successfully.');
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _savingPass = false);
    }
  }

  Future<void> _signOutOthers() async {
    final ctrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign Out Other Devices'),
        content: TextField(
          controller: ctrl,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Current Password'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(110, 42)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Revoke'),
          ),
        ],
      ),
    );
    if (confirmed != true || ctrl.text.isEmpty) return;
    try {
      final res = await ApiClient.instance.logoutOtherDevices(ctrl.text);
      if (mounted) showSnack(context, (res['message'] ?? 'Done').toString());
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    }
  }

  Future<void> _logout() async {
    final ok = await confirmDialog(
      context,
      title: 'Sign Out',
      message: 'Sign out of NiaLike on this device?',
      confirmLabel: 'Sign Out',
      destructive: true,
    );
    if (!ok) return;
    await ApiClient.instance.logout();
    if (mounted) navigateToLogin(context);
  }

  Future<void> _deleteAccount() async {
    final confirmed = await confirmDialog(
      context,
      title: 'Delete NiaLike account?',
      message:
          'This permanently deletes your account, events you own, their guest and invitation records, message history and uploaded event files. Shared events owned by someone else are not deleted. This cannot be undone.',
      confirmLabel: 'Continue',
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    final passwordController = TextEditingController();
    final passwordConfirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Verify your identity'),
        content: TextField(
          controller: passwordController,
          obscureText: true,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Current password'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete account'),
          ),
        ],
      ),
    );
    if (passwordConfirmed != true || passwordController.text.isEmpty) {
      passwordController.dispose();
      return;
    }

    try {
      await ApiClient.instance.deleteAccount(passwordController.text);
      await ApiClient.instance.clearSession();
      passwordController.dispose();
      if (mounted) {
        navigateToLogin(context,
            message: 'Your account and owned event data have been deleted.');
      }
    } catch (e) {
      passwordController.dispose();
      if (mounted) showSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Account Details',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  TextField(
                      controller: _nameCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Full Name')),
                  const SizedBox(height: 12),
                  TextField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration:
                          const InputDecoration(labelText: 'Phone Number')),
                  const SizedBox(height: 12),
                  TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration:
                          const InputDecoration(labelText: 'Email (Optional)')),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: _savingProfile ? null : _saveProfile,
                    child: Text(_savingProfile ? 'Saving...' : 'Save Profile'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Change Password',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  TextField(
                      controller: _curPassCtrl,
                      obscureText: true,
                      decoration:
                          const InputDecoration(labelText: 'Current Password')),
                  const SizedBox(height: 12),
                  TextField(
                      controller: _newPassCtrl,
                      obscureText: true,
                      decoration:
                          const InputDecoration(labelText: 'New Password')),
                  const SizedBox(height: 12),
                  TextField(
                      controller: _confPassCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                          labelText: 'Confirm New Password')),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: _savingPass ? null : _changePassword,
                    child:
                        Text(_savingPass ? 'Updating...' : 'Update Password'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.devices_other),
                  title: const Text('Sign out other devices'),
                  subtitle: const Text('Revoke all other mobile sessions'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _signOutOthers,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.logout, color: Colors.red.shade600),
                  title: Text('Sign Out',
                      style: TextStyle(
                          color: Colors.red.shade600,
                          fontWeight: FontWeight.w600)),
                  onTap: _logout,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.policy_outlined),
                  title: const Text('Terms of Service'),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => launchUrl(
                    Uri.parse('https://nialike.co.tz/terms'),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('Privacy Policy'),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => launchUrl(
                    Uri.parse('https://nialike.co.tz/privacy-policy'),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.delete_forever_outlined,
                      color: Colors.red.shade700),
                  title: Text('Delete account',
                      style: TextStyle(
                          color: Colors.red.shade700,
                          fontWeight: FontWeight.w700)),
                  subtitle: const Text('Permanently remove your account data'),
                  onTap: _deleteAccount,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
