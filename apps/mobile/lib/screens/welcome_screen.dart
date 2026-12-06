import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../config/supabase_config.dart';
import '../core/brand.dart';
import '../providers/app_provider.dart';

/// First screen. Layout follows Speech Elephant's welcome screen: brand,
/// one line on what this is, then sign up / sign in. Adds "try without an
/// account" so a judge can play in ten seconds.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: Seal(size: 96)),
                  const SizedBox(height: 16),
                  const Text('ลอว์ลิง',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 40, fontWeight: FontWeight.w700, color: Brand.ink, letterSpacing: 0.5)),
                  const SizedBox(height: 2),
                  const Text('ท่องมาตรา วันละ 5 นาที',
                      textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Brand.brass)),
                  const SizedBox(height: 16),
                  const Divider(color: Brand.ink, thickness: 1.2, indent: 40, endIndent: 40),
                  const SizedBox(height: 12),
                  const Text('AI บนมือถือช่วยตรวจคำตอบ\nและวางแผนทบทวนมาตราที่ยังจำไม่แม่น',
                      textAlign: TextAlign.center, style: TextStyle(fontSize: 17, color: Brand.text, height: 1.5)),
                  const SizedBox(height: 8),
                  Text('ประมวลกฎหมายแพ่งและพาณิชย์ · ${app.pack?.allCards.length ?? 0} มาตรา\nเนื้อหาจาก law.uphasia.com',
                      textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: Brand.muted, height: 1.5)),
                  const SizedBox(height: 32),
                  if (SupabaseConfig.isConfigured) ...[
                    FilledButton(
                      key: const Key('welcome-register'),
                      onPressed: () => context.go('/auth?tab=register'),
                      child: const Text('เริ่มเลย สมัครฟรี'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      key: const Key('welcome-login'),
                      onPressed: () => context.go('/auth?tab=login'),
                      child: const Text('มีบัญชีแล้ว เข้าสู่ระบบ'),
                    ),
                    const SizedBox(height: 8),
                  ],
                  TextButton(
                    key: const Key('welcome-guest'),
                    onPressed: () async {
                      await context.read<AppProvider>().startGuest();
                      if (context.mounted) context.go('/home');
                    },
                    child: const Text('ลองเล่นโดยไม่สมัคร'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
