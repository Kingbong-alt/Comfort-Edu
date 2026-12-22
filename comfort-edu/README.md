# COMFORT EDU

To'liq ta'lim boshqaruv platformasi: Flutter (Android/iOS/Web) + Supabase + FCM + LiveKit.
Barcha interfeys o'zbek tilida (O'zbek lotin yozuvi).

## Tuzilma
- `docs/` — arxitektura, DB sxema, sahifalar, yo'l xaritasi, integratsiyalar.
- `supabase/migrations/` — to'liq PostgreSQL sxemasi, RLS, triggerlar, storage, realtime.
- `supabase/functions/` — Edge Functions (bildirishnoma, LiveKit token, dars eslatmasi, SMS OTP).
- `app/` — Flutter ilovasi (talaba, o'qituvchi, administrator; mobil + web).

## 1. Supabase
```bash
cd supabase
supabase init
supabase link --project-ref <PROJECT_REF>
supabase db push
supabase functions deploy send-notification
supabase functions deploy create-livekit-token
supabase functions deploy lesson-reminder-cron
supabase functions deploy sms-otp
```
`supabase/seed.sql` orqali birinchi administrator va sinov fanlarini yaratish mumkin (admin yaratganda parolni o'zgartiring).

## 2. Muhit o'zgaruvchilari
`.env.example` ni ko'chirib, to'ldiring. **Hech qachon** service_role kalitini Flutter ilovasiga kiritmang.

## 3. Flutter
```bash
cd app
flutter pub get
flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=... --dart-define=LIVEKIT_URL=...
flutter build apk --release
flutter build ios --release
flutter build web --release
```
Android uchun `google-services.json` ni `android/app/`, iOS uchun `GoogleService-Info.plist` ni `ios/Runner/` ga qo'ying.

## 4. Test va tekshiruv
```bash
flutter analyze
flutter test
```

## 5. Eslatmalar
- Dars oldi bildirishnomasi: server cron (`lesson-reminder-cron`) + lokal rejalashtirish.
- Telefon/o'ta-ona raqami o'zgarishi SMS OTP orqali tasdiqlanadi.
- RLS shaxsiy ma'lumotlarni himoya qiladi; o'qituvchi faqat ruxsat berilganda ota-ona raqamini ko'radi.
