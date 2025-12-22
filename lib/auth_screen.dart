// auth_screen.dart

import 'package:ecommerce/auth_service.dart';
import 'package:ecommerce/auth_storage.dart';
import 'package:ecommerce/products_screen.dart';
import 'package:flutter/material.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _authService = AuthService();

  // Controllers
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();
  final TextEditingController _confirmPasswordCtrl = TextEditingController();

  // Form values
  String _name = '';
  String _email = '';
  String _password = '';
  String _rePassword = '';
  String _phone = '';

  bool _isLogin = true;
  bool _isLoading = false;

  bool _passwordVisible = false;
  bool _confirmPasswordVisible = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitAuth() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    setState(() => _isLoading = true);

    try {
      final user = _isLogin
          ? await _authService.login(
        email: _email,
        password: _password,
      )
          : await _authService.register(
        name: _name,
        email: _email,
        password: _password,
        rePassword: _rePassword,
        phone: _phone,
      );

      await AuthStorage.saveToken(user.token);

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const ProductsScreen()),
            (_) => false,
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Widget _buildEmailField() {
    return TextFormField(
      controller: _emailCtrl,
      keyboardType: TextInputType.emailAddress,
      decoration: const InputDecoration(labelText: 'Email'),
      validator: (v) =>
      v == null || !v.contains('@') ? 'Invalid email' : null,
      onSaved: (v) => _email = v!,
    );
  }

  Widget _buildPasswordField() {
    return TextFormField(
      controller: _passwordCtrl,
      obscureText: !_passwordVisible,
      decoration: InputDecoration(
        labelText: 'Password',
        suffixIcon: IconButton(
          icon: Icon(
            _passwordVisible ? Icons.visibility : Icons.visibility_off,
          ),
          onPressed: () {
            setState(() => _passwordVisible = !_passwordVisible);
          },
        ),
      ),
      validator: (v) =>
      v == null || v.length < 6 ? 'Min 6 characters' : null,
      onSaved: (v) => _password = v!,
    );
  }

  Widget _buildRegisterFields() {
    return Column(
      children: [
        TextFormField(
          decoration: const InputDecoration(labelText: 'Full Name'),
          validator: (v) => v == null || v.isEmpty ? 'Required' : null,
          onSaved: (v) => _name = v!,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _confirmPasswordCtrl,
          obscureText: !_confirmPasswordVisible,
          decoration: InputDecoration(
            labelText: 'Confirm Password',
            suffixIcon: IconButton(
              icon: Icon(
                _confirmPasswordVisible
                    ? Icons.visibility
                    : Icons.visibility_off,
              ),
              onPressed: () {
                setState(() =>
                _confirmPasswordVisible = !_confirmPasswordVisible);
              },
            ),
          ),
          validator: (v) =>
          v != _passwordCtrl.text ? 'Passwords do not match' : null,
          onSaved: (v) => _rePassword = v!,
        ),
        const SizedBox(height: 12),
        TextFormField(
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(labelText: 'Phone'),
          validator: (v) =>
          v == null || v.length != 11 ? 'Invalid phone' : null,
          onSaved: (v) => _phone = v!,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
          backgroundColor: Colors.blueGrey ,
          title: Text(_isLogin ? 'Login' : 'Register', style: TextStyle(fontWeight: FontWeight.bold,fontSize: 24),)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildEmailField(),
              const SizedBox(height: 12),
              _buildPasswordField(),
              if (!_isLogin) ...[
                const SizedBox(height: 12),
                _buildRegisterFields(),
              ],
              const SizedBox(height: 24),
              _isLoading
                  ? const CircularProgressIndicator()
                  : ElevatedButton(
                onPressed: _submitAuth,
                child: Text(_isLogin ? 'LOGIN' : 'REGISTER'),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _isLogin = !_isLogin;
                    _formKey.currentState?.reset();
                    _emailCtrl.clear();
                    _passwordCtrl.clear();
                    _confirmPasswordCtrl.clear();
                  });
                },
                child: Text(_isLogin
                    ? 'Don\'t have account ? Create account'
                    : 'Already have an account'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
