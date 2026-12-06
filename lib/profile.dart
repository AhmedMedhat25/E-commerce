import 'package:flutter/material.dart';
import 'package:ecommerce/auth_service.dart';
import 'package:ecommerce/auth_storage.dart';
import 'package:ecommerce/auth_screen.dart';
import 'package:ecommerce/orders_screen.dart';
import 'package:ecommerce/main.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService();

  String name = '';
  String phone = '';
  String email = '';
  String address = '';

  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializeProfile();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _initializeProfile() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      // 1. Instant UI from Cache
      final localName = await AuthStorage.getName();
      final localPhone = await AuthStorage.getPhone();
      final localAddress = await AuthStorage.getAddress();

      if (mounted) {
        setState(() {
          name = localName ?? 'User';
          phone = localPhone ?? '';
          address = (localAddress != null && localAddress.isNotEmpty)
              ? localAddress
              : '';
        });
      }

      // 2. Fresh Data from API
      final user = await _authService.getProfile();
      final apiAddress = await _authService.getShippingAddress();

      if (!mounted) return;
      setState(() {
        name = user.name;
        phone = user.phone ?? '';
        email = user.email;
        address = apiAddress ?? '';

        _nameCtrl.text = name;
        _phoneCtrl.text = phone;
        _addressCtrl.text = address;
        _isLoading = false;
      });

      // 3. Update Cache (only persist real address, never placeholder text)
      await AuthStorage.saveName(name);
      await AuthStorage.savePhone(phone);
      if (apiAddress != null && apiAddress.isNotEmpty) {
        await AuthStorage.saveAddress(apiAddress);
      }
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().replaceAll('Exception: ', '');
      _snack("Sync failed: $msg");
      setState(() => _isLoading = false);

      if (msg.contains('Session expired')) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const AuthScreen()),
          (_) => false,
        );
      }
    }
  }

  void _editProfile() {
    final theme = Theme.of(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Edit Information',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _addressCtrl,
              decoration: const InputDecoration(
                labelText: 'Address',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
              ),
              onPressed: () async {
                if (_nameCtrl.text.trim().isEmpty ||
                    _phoneCtrl.text.trim().isEmpty) {
                  _snack("Name and Phone are required");
                  return;
                }
                Navigator.pop(sheetContext);
                setState(() => _isLoading = true);
                try {
                  await _authService.updateProfile(
                    name: _nameCtrl.text.trim(),
                    phone: _phoneCtrl.text.trim(),
                  );
                  if (_addressCtrl.text.trim().isNotEmpty) {
                    await _authService.addAddress(
                      details: _addressCtrl.text.trim(),
                      phone: _phoneCtrl.text.trim(),
                      city: "Cairo",
                    );
                  }
                  await _initializeProfile();
                  if (mounted) _snack('Profile Updated!');
                } catch (e) {
                  if (mounted) {
                    _snack(e.toString().replaceAll('Exception: ', ''));
                    setState(() => _isLoading = false);
                  }
                }
              },
              child: const Text('SAVE CHANGES'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              await AuthStorage.clearUserData();
              if (!mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const AuthScreen()),
                (_) => false,
              );
            },
            child: const Text('LOGOUT', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _initializeProfile,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  const SizedBox(height: 20),
                  _buildHeader(),
                  const SizedBox(height: 28),
                  _buildSectionTitle("Account Details"),
                  _buildInfoCard(),
                  const SizedBox(height: 20),
                  _buildSectionTitle("My Orders"),
                  _buildOrdersCard(),
                  const SizedBox(height: 20),
                  _buildSectionTitle("App Settings"),
                  _buildSettingsCard(),
                  const SizedBox(height: 36),
                  _buildLogoutButton(),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  Widget _buildHeader() {
    final theme = Theme.of(context);
    return Column(
      children: [
        CircleAvatar(
          radius: 50,
          backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.15),
          child: Icon(
            Icons.person,
            size: 56,
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          name,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          email,
          style: TextStyle(color: theme.hintColor),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          ListTile(
            leading:
                const Icon(Icons.location_on_outlined, color: Colors.redAccent),
            title: const Text("Shipping Address"),
            subtitle:
                Text(address.isNotEmpty ? address : 'No address provided'),
            trailing: const Icon(Icons.edit_outlined, size: 20),
            onTap: _editProfile,
          ),
          if (phone.isNotEmpty) ...[
            const Divider(height: 1, indent: 56),
            ListTile(
              leading: const Icon(Icons.phone_outlined, color: Colors.green),
              title: const Text("Phone"),
              subtitle: Text(phone),
              trailing: const Icon(Icons.edit_outlined, size: 20),
              onTap: _editProfile,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildOrdersCard() {
    final theme = Theme.of(context);
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Icon(
          Icons.shopping_bag_outlined,
          color: theme.colorScheme.primary,
        ),
        title: const Text("Order History"),
        subtitle: const Text("View and track your previous orders"),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const OrdersScreen()),
          );
        },
      ),
    );
  }

  Widget _buildSettingsCard() {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          ValueListenableBuilder<ThemeMode>(
            valueListenable: themeNotifier,
            builder: (_, mode, __) => SwitchListTile(
              secondary:
                  const Icon(Icons.dark_mode_outlined, color: Colors.orange),
              title: const Text('Dark Mode'),
              value: mode == ThemeMode.dark,
              onChanged: (val) {
                themeNotifier.value = val ? ThemeMode.dark : ThemeMode.light;
                AuthStorage.saveThemeMode(val);
              },
            ),
          ),
          const Divider(height: 1, indent: 56),
          ListTile(
            leading: const Icon(Icons.lock_outline, color: Colors.blue),
            title: const Text('Security & Password'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: _showPasswordDialog,
          ),
        ],
      ),
    );
  }

  Widget _buildLogoutButton() {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.red.withValues(alpha: 0.1),
        foregroundColor: Colors.red,
        elevation: 0,
        minimumSize: const Size(double.infinity, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: _confirmLogout,
      icon: const Icon(Icons.logout),
      label: const Text(
        "Logout",
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }

  void _showPasswordDialog() {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Update Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: currentCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Current Password',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: newCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'New Password',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (currentCtrl.text.isEmpty || newCtrl.text.isEmpty) {
                _snack('Please fill in both passwords');
                return;
              }
              try {
                await _authService.changePassword(
                  currentPass: currentCtrl.text,
                  newPass: newCtrl.text,
                );
                if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                if (mounted) _snack('Password updated successfully');
              } catch (e) {
                if (mounted) {
                  _snack(e.toString().replaceAll('Exception: ', ''));
                }
              }
            },
            child: const Text('UPDATE'),
          ),
        ],
      ),
    );
  }
}
