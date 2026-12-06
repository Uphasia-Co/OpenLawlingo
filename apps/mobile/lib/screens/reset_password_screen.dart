import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/brand.dart';
import '../providers/app_provider.dart';

/// Reached from the password-reset email: set a new password for the
/// recovery session Supabase opened, then carry on into the app.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _password = TextEditingController();
  bool _show = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_password.text.length < 6) {
      setState(() => _error = 'รหัสผ่านต้องมีอย่างน้อย 6 ตัว');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final app = context.read<AppProvider>();
    final ok = await app.updatePassword(_password.text);
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ตั้งรหัสผ่านใหม่แล้ว')));
      context.go('/home');
    } else {
      setState(() {
        _busy = false;
        _error = app.lastAuthError ?? 'ตั้งรหัสผ่านไม่สำเร็จ ลองขอลิงก์ใหม่อีกครั้ง';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ตั้งรหัสผ่านใหม่')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('ใส่รหัสผ่านใหม่ที่จำได้ง่าย อย่างน้อย 6 ตัว', style: TextStyle(fontSize: 18, color: Brand.muted)),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _password,
                    obscureText: !_show,
                    style: const TextStyle(fontSize: 20),
                    decoration: InputDecoration(
                      hintText: 'รหัสผ่านใหม่',
                      prefixIcon: const Icon(Icons.lock_rounded),
                      suffixIcon: IconButton(
                        tooltip: _show ? 'ซ่อนรหัสผ่าน' : 'แสดงรหัสผ่าน',
                        icon: Icon(_show ? Icons.visibility_off_rounded : Icons.visibility_rounded),
                        onPressed: () => setState(() => _show = !_show),
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(_error!, style: const TextStyle(fontSize: 17, color: Brand.danger)),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(onPressed: _busy ? null : _save, child: const Text('บันทึกรหัสผ่านใหม่')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
