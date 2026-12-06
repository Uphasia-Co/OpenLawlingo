import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/brand.dart';
import '../providers/app_provider.dart';
import '../services/ai/gemma_service.dart';
import '../game/outfits.dart';
import '../widgets/monkey.dart';
import '../widgets/wardrobe.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final u = app.currentUser;
    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false, title: const Text('โปรไฟล์')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Row(children: [
                LawlingMonkey(outfit: app.outfit, size: 96),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(u?.name.isNotEmpty == true ? u!.name : 'ผู้เล่น',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Brand.ink)),
                    Text(app.isGuest ? 'โหมดทดลอง · เก็บความคืบหน้าในเครื่องนี้เท่านั้น' : (u?.email ?? ''),
                        style: const TextStyle(fontSize: 13, color: Brand.muted)),
                    const SizedBox(height: 4),
                    Text('${app.rank.name} · ${app.xp} XP · ${outfitById(app.outfit).name}',
                        style: const TextStyle(fontSize: 14, color: Brand.brass, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      key: const Key('profile-wardrobe'),
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40), textStyle: const TextStyle(fontFamily: 'Sarabun', fontSize: 15, fontWeight: FontWeight.w700)),
                      onPressed: () => showWardrobe(context),
                      child: const Text('แต่งตัวให้ลอว์ลิง'),
                    ),
                  ]),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.notifications_active_rounded, color: Brand.gold),
              title: const Text('เวลาที่โค้ชเตือนทุกวัน'),
              subtitle: Text('${app.progress.reminderHour.toString().padLeft(2, '0')}:00 น. · โค้ชเลือกมาตราที่ต้องทบทวนให้เอง'),
              trailing: DropdownButton<int>(
                value: app.progress.reminderHour,
                items: [for (final h in [7, 8, 12, 18, 19, 20, 21, 22]) DropdownMenuItem(value: h, child: Text('$h:00'))],
                onChanged: (h) {
                  if (h != null) app.setReminderHour(h);
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(children: [
              SwitchListTile(
                key: const Key('nudges'),
                value: app.progress.nudges,
                onChanged: (v) => app.setNudges(v),
                secondary: const Icon(Icons.pets_rounded, color: Brand.brass),
                title: const Text('ให้ลอว์ลิงทักเมื่อหายไปนาน'),
                subtitle: const Text('ไม่เข้าเรียนหลายวัน ลอว์ลิงจะส่งข้อความกวน ๆ มาตาม วันละครั้ง'),
              ),
              const Divider(height: 1),
              SwitchListTile(
                key: const Key('daily-card'),
                value: app.progress.dailyCard,
                onChanged: (v) => app.setDailyCard(v),
                secondary: const Icon(Icons.style_rounded, color: Brand.brass),
                title: const Text('การ์ดมาตราบนหน้าล็อก'),
                subtitle: const Text('วันละใบ 12:15 น. · หน้าล็อกเห็นแค่เลขมาตรา กดค้างที่การแจ้งเตือนเพื่อดูตัวบท'),
              ),
              const Divider(height: 1),
              ListTile(
                key: const Key('test-push'),
                leading: const Icon(Icons.notifications_rounded, color: Brand.ink),
                title: const Text('ทดลองแจ้งเตือนตอนนี้'),
                subtitle: const Text('กดแล้วล็อกจอ: การ์ดมาตราและข้อความจากลอว์ลิงจะเด้งในไม่กี่วินาที'),
                onTap: () async {
                  await app.sendTestPushes();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ส่งแล้ว ล็อกจอแล้วรอสักครู่')));
                  }
                },
              ),
            ]),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.flag_rounded, color: Brand.blueDeep),
              title: const Text('เป้าหมาย XP ต่อวัน'),
              subtitle: const Text('สบาย ๆ 10 · ปกติ 20 · จริงจัง 30 · เข้มข้น 50'),
              trailing: DropdownButton<int>(
                value: app.dailyGoal,
                items: [for (final g in [10, 20, 30, 50]) DropdownMenuItem(value: g, child: Text('$g XP'))],
                onChanged: (g) {
                  if (g != null) app.setDailyGoal(g);
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('AI ในแอปนี้', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Brand.ink)),
                  const SizedBox(height: 8),
                  Text('1. Gemma 4 E2B (Google) บนเครื่อง: ${switch (app.gemma.state) {
                    GemmaState.ready => 'พร้อม',
                    GemmaState.loading => 'กำลังโหลด',
                    GemmaState.failed => 'โหลดไม่ได้',
                    GemmaState.off => 'ไม่มีในรุ่นนี้',
                  }} · ตรวจคำตอบ สร้างการ์ด ฿0'),
                  const Text('2. Claude (Anthropic) บนคลาวด์: ใช้เมื่อเครื่องทำไม่ได้ คำอธิบายเก็บแคชใช้ร่วมกัน'),
                  const Text('3. กฎตรวจคำ: สำรองเมื่อออฟไลน์'),
                  const SizedBox(height: 8),
                  const Text('ส่งออกนอกเครื่อง: เลขมาตราและคำตอบที่พิมพ์ (เฉพาะตอนใช้ Claude) ไม่ส่งชื่อหรืออีเมล',
                      style: TextStyle(fontSize: 13, color: Brand.muted)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton(
            key: const Key('sign-out'),
            onPressed: () async {
              await app.signOut();
              if (context.mounted) context.go('/');
            },
            child: const Text('ออกจากระบบ'),
          ),
          const SizedBox(height: 12),
          TextButton(
            key: const Key('delete-account'),
            style: TextButton.styleFrom(foregroundColor: Brand.danger),
            onPressed: () async {
              final yes = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('ลบบัญชีถาวร'),
                  content: const Text('ลบบัญชี ความคืบหน้า และประวัติการตอบทั้งหมด กู้คืนไม่ได้'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('ยกเลิก')),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: Brand.danger),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('ลบ'),
                    ),
                  ],
                ),
              );
              if (yes != true) return;
              final ok = await app.deleteAccount();
              if (!context.mounted) return;
              if (ok) {
                context.go('/');
              } else {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ลบไม่สำเร็จ ลองใหม่อีกครั้ง')));
              }
            },
            child: const Text('ลบบัญชี'),
          ),
        ],
      ),
    );
  }
}
