# Web version

The web version is the same Flutter app as `apps/mobile`, built for the browser:

```sh
cd apps/mobile
flutter build web --release --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=... --dart-define=LAW_BASE=...
```

The output in `apps/mobile/build/web/` is a static site. On the web the on-device model is off, so typed answers are graded by the cloud model or by rules.
