import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/brand.dart';
import '../providers/app_provider.dart';

/// Sign up and sign in. Copied from Speech Elephant's auth screen; the
/// patient-record and SLP steps are removed.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _showPassword = false;
  bool _busy = false;
  String? _message;
  bool _messageIsError = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tab = GoRouterState.of(context).uri.queryParameters['tab'];
    _register = tab == 'register';
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    final app = context.read<AppProvider>();
    bool ok;
    if (_register) {
      ok = await app.signUp(
        email: _email.text.trim(),
        password: _password.text,
        name: _name.text.trim(),
      );
    } else {
      ok = await app.login(email: _email.text.trim(), password: _password.text);
    }
    if (!mounted) return;
    if (ok) {
      context.go('/home');
      return;
    }
    setState(() {
      _busy = false;
      if (_register && app.needsEmailConfirmation) {
        _messageIsError = false;
        _message = 'สร้างบัญชีแล้ว เราส่งอีเมลยืนยันไปที่ ${_email.text.trim()} กดลิงก์ในอีเมล แล้วกลับมาเข้าสู่ระบบ';
        _register = false;
      } else {
        _messageIsError = true;
        _message = app.lastAuthError ?? (_register ? 'สมัครไม่สำเร็จ ลองอีกครั้ง' : 'อีเมลหรือรหัสผ่านไม่ถูกต้อง');
      }
    });
  }

  Future<void> _forgotPassword() async {
    final controller = TextEditingController(text: _email.text.trim());
    final email = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ลืมรหัสผ่าน'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('ใส่อีเมลที่ใช้สมัคร เราจะส่งลิงก์ตั้งรหัสผ่านใหม่ให้', style: TextStyle(fontSize: 17)),
            const SizedBox(height: 12),
            TextField(controller: controller, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(hintText: 'อีเมล')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('ยกเลิก')),
          FilledButton(onPressed: () => Navigator.pop(ctx, controller.text), child: const Text('ส่งลิงก์')),
        ],
      ),
    );
    if (email == null || email.trim().isEmpty || !mounted) return;
    final app = context.read<AppProvider>();
    final ok = await app.sendPasswordReset(email);
    if (!mounted) return;
    setState(() {
      _messageIsError = !ok;
      _message = ok ? 'ส่งลิงก์ไปที่ ${email.trim()} แล้ว เปิดอีเมลเพื่อตั้งรหัสผ่านใหม่' : (app.lastAuthError ?? 'ส่งไม่สำเร็จ ลองอีกครั้ง');
    });
  }

  @override
  Widget build(BuildContext context) {
    // With the keyboard up there is room for the fields and the button only.
    final bool keyboardUp = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(tooltip: 'กลับ', icon: const Icon(Icons.arrow_back_rounded), onPressed: () => context.go('/')),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!keyboardUp) ...[
                      const Center(child: Seal(size: 72)),
                      const SizedBox(height: 12),
                    ],
                    Text(
                      _register ? 'สมัครใช้งาน' : 'เข้าสู่ระบบ',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: Brand.ink),
                    ),
                    if (!keyboardUp) ...[
                      const SizedBox(height: 4),
                      Text(
                        _register ? 'ใช้เวลาไม่ถึงหนึ่งนาที' : 'ยินดีต้อนรับกลับมา',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 18, color: Brand.muted),
                      ),
                    ],
                    SizedBox(height: keyboardUp ? 12 : 24),
                    if (_register) ...[
                      _label('ชื่อที่อยากให้เรียก'),
                      TextFormField(
                        key: const Key('auth-name'),
                        controller: _name,
                        textInputAction: TextInputAction.next,
                        style: const TextStyle(fontSize: 20),
                        decoration: const InputDecoration(hintText: 'เช่น ต้น', prefixIcon: Icon(Icons.person_rounded)),
                        validator: (v) => (v ?? '').trim().isEmpty ? 'กรุณาใส่ชื่อ' : null,
                      ),
                      const SizedBox(height: 16),
                    ],
                    _label('อีเมล'),
                    TextFormField(
                      key: const Key('auth-email'),
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      style: const TextStyle(fontSize: 20),
                      decoration: const InputDecoration(hintText: 'name@example.com', prefixIcon: Icon(Icons.mail_rounded)),
                      validator: (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((v ?? '').trim()) ? null : 'กรุณาใส่อีเมลให้ถูกต้อง',
                    ),
                    const SizedBox(height: 16),
                    _label('รหัสผ่าน'),
                    TextFormField(
                      key: const Key('auth-password'),
                      controller: _password,
                      obscureText: !_showPassword,
                      textInputAction: TextInputAction.done,
                      autofillHints: [_register ? AutofillHints.newPassword : AutofillHints.password],
                      style: const TextStyle(fontSize: 20),
                      onFieldSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        hintText: _register ? 'อย่างน้อย 6 ตัว' : 'รหัสผ่าน',
                        prefixIcon: const Icon(Icons.lock_rounded),
                        suffixIcon: IconButton(
                          tooltip: _showPassword ? 'ซ่อนรหัสผ่าน' : 'แสดงรหัสผ่าน',
                          icon: Icon(_showPassword ? Icons.visibility_off_rounded : Icons.visibility_rounded),
                          onPressed: () => setState(() => _showPassword = !_showPassword),
                        ),
                      ),
                      validator: (v) => (v ?? '').length < 6 ? 'รหัสผ่านต้องมีอย่างน้อย 6 ตัว' : null,
                    ),
                    if (!_register)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(onPressed: _forgotPassword, child: const Text('ลืมรหัสผ่าน')),
                      ),
                    if (_message != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _messageIsError ? Brand.dangerSoft : Brand.greenSoft,
                          borderRadius: BorderRadius.circular(Brand.radiusSmall),
                        ),
                        child: Text(
                          _message!,
                          style: TextStyle(fontSize: 17, color: _messageIsError ? Brand.danger : Brand.greenDeep),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      key: const Key('auth-submit'),
                      onPressed: _busy ? null : _submit,
                      child: _busy
                          ? const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white))
                          : Text(_register ? 'สมัครใช้งาน' : 'เข้าสู่ระบบ'),
                    ),
                    const SizedBox(height: 18),
                    // Wrap, not Row: with large system text this line no
                    // longer fits on one row and must break instead of clip.
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(_register ? 'มีบัญชีแล้ว' : 'ยังไม่มีบัญชี', style: const TextStyle(fontSize: 17, color: Brand.muted)),
                        TextButton(
                          key: const Key('auth-switch'),
                          onPressed: () => setState(() {
                            _register = !_register;
                            _message = null;
                          }),
                          child: Text(_register ? 'เข้าสู่ระบบ' : 'สมัครใช้งาน'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6, left: 4),
        child: Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Brand.ink)),
      );
}
