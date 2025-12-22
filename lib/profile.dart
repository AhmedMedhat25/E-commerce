import 'package:flutter/material.dart';
import 'package:ecommerce/auth_service.dart';
import 'package:ecommerce/auth_storage.dart';
import 'package:ecommerce/auth_screen.dart';
import 'package:ecommerce/orders_screen.dart'; // Ensure this path is correct
import 'main.dart';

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

      setState(() {
        name = localName ?? 'User';
        phone = localPhone ?? '';
        address = localAddress ?? 'No address provided';
      });

      // 2. Fresh Data from API
      final user = await _authService.getProfile();
      final apiAddress = await _authService.getShippingAddress();

      setState(() {
        name = user.name ?? '';
        phone = user.phone ?? '';
        email = user.email ?? '';
        address = apiAddress;

        _nameCtrl.text = name;
        _phoneCtrl.text = phone;
        _addressCtrl.text = address;
        _isLoading = false;
      });

      // 3. Update Cache
      await AuthStorage.saveName(name);
      await AuthStorage.savePhone(phone);
      await AuthStorage.saveAddress(address);

    } catch (e) {
      _snack("Sync failed: ${e.toString()}");
      setState(() => _isLoading = false);
    }
  }

  void _editProfile() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
        ),
        padding: EdgeInsets.only(
          left: 20, right: 20, top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10))),
            const SizedBox(height: 20),
            const Text('Edit Information', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Name', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: _phoneCtrl, decoration: const InputDecoration(labelText: 'Phone', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: _addressCtrl, decoration: const InputDecoration(labelText: 'Address', border: OutlineInputBorder())),
            const SizedBox(height: 20),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              onPressed: () async {
                if (_nameCtrl.text.isEmpty || _phoneCtrl.text.isEmpty) {
                  _snack("Name and Phone are required");
                  return;
                }
                Navigator.pop(context);
                setState(() => _isLoading = true);
                try {
                  await _authService.updateProfile(name: _nameCtrl.text, phone: _phoneCtrl.text);
                  await _authService.addAddress(details: _addressCtrl.text, phone: _phoneCtrl.text, city: "Cairo");
                  await _initializeProfile();
                  _snack('Profile Updated!');
                } catch (e) {
                  _snack(e.toString());
                  setState(() => _isLoading = false);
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
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL')),
          TextButton(
              onPressed: () async {
                await AuthStorage.clearUserData();
                if (!mounted) return;
                Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const AuthScreen()), (_) => false);
              },
              child: const Text('LOGOUT', style: TextStyle(color: Colors.red))
          ),
        ],
      ),
    );
  }

  void _snack(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.indigoAccent,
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
            const SizedBox(height: 30),
            _buildSectionTitle("Account Details"),
            _buildInfoCard(),
            const SizedBox(height: 20),
            _buildSectionTitle("My Orders"),
            _buildOrdersCard(), // Navigation to Order History
            const SizedBox(height: 20),
            _buildSectionTitle("App Settings"),
            _buildSettingsCard(),
            const SizedBox(height: 40),
            _buildLogoutButton(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        CircleAvatar(
          radius: 55,
          backgroundColor: Colors.blue.shade100,
          child: const Icon(Icons.person, size: 65, color: Colors.blue),
        ),
        const SizedBox(height: 15),
        Text(name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        Text(email, style: const TextStyle(color: Colors.grey)),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.blueGrey)),
    );
  }

  Widget _buildInfoCard() {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: BorderSide(color: Colors.grey.shade200)),
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.location_on_outlined, color: Colors.redAccent),
            title: const Text("Shipping Address"),
            subtitle: Text(address),
            trailing: const Icon(Icons.edit_outlined, size: 20),
            onTap: _editProfile,
          ),
        ],
      ),
    );
  }

  Widget _buildOrdersCard() {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: BorderSide(color: Colors.grey.shade200)),
      child: ListTile(
        leading: const Icon(Icons.shopping_bag_outlined, color: Colors.indigo),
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
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: BorderSide(color: Colors.grey.shade200)),
      child: Column(
        children: [
          ValueListenableBuilder<ThemeMode>(
            valueListenable: themeNotifier,
            builder: (_, mode, __) => SwitchListTile(
              secondary: const Icon(Icons.dark_mode_outlined, color: Colors.orange),
              title: const Text('Dark Mode'),
              value: mode == ThemeMode.dark,
              onChanged: (val) => themeNotifier.value = val ? ThemeMode.dark : ThemeMode.light,
            ),
          ),
          const Divider(height: 1, indent: 50),
          ListTile(
            leading: const Icon(Icons.lock_open_outlined, color: Colors.green),
            title: const Text('Security & Password'),
            onTap: _showPasswordDialog,
          ),
        ],
      ),
    );
  }

  Widget _buildLogoutButton() {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red.shade50,
          foregroundColor: Colors.red,
          elevation: 0,
          minimumSize: const Size(double.infinity, 55),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))
      ),
      onPressed: _confirmLogout,
      icon: const Icon(Icons.logout_rounded),
      label: const Text("Logout", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
    );
  }

  void _showPasswordDialog() {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Update Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: currentCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Current Password')),
            TextField(controller: newCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'New Password')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL')),
          ElevatedButton(
            onPressed: () async {
              try {
                await _authService.changePassword(currentPass: currentCtrl.text, newPass: newCtrl.text);
                Navigator.pop(context);
                _snack('Password Updated');
              } catch (e) {
                _snack(e.toString());
              }
            },
            child: const Text('UPDATE'),
          )
        ],
      ),
    );
  }
}