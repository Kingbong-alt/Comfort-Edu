# COMFORT EDU — Tizim arxitekturasi

## 1. Umumiy ko'rinish
- **Mobil (Android/iOS):** Flutter (bitta kod bazasi), Riverpod (holat), go_router (navigatsiya), supabase_flutter, firebase_messaging, livekit_client.
- **Admin web:** Flutter Web (bir xil kod bazasi, `kIsWeb` va rolga qarab admin panel marshrutlari). Bu bitta Flutter loyihasi ichida 3 ta tajriba: talaba, o'qituvchi, administrator.
- **Backend:** Supabase (PostgreSQL + Auth + Storage + Realtime + Edge Functions + RLS).
- **Push bildirishnoma:** Firebase Cloud Messaging (FCM) + Supabase Edge Function (`send-notification`) orqali jo'natish; qurilma tokenlari `device_tokens` jadvalida.
- **SMS tasdiqlash:** Eskiz.uz (O'zbekiston) yoki PlayMobile SMS API. Edge Function `send-sms-otp` va `verify-sms-otp` (Supabase Auth phone OTP ham ishlatilishi mumkin; default: Supabase Phone Auth + SMS provayder).
- **Audio/Video qo'ng'iroq:** LiveKit (self-hosted yoki LiveKit Cloud). Tokenlarni `create-livekit-token` Edge Function beradi. Xona nomi `conversation_id` ga bog'lanadi.

## 2. Qatlamlar
- `lib/core/` — konfiguratsiya, mavzu, util, konstanta, i18n (faqat uz).
- `lib/data/` — Supabase repositorylar, modellar (Freezed/JSON), DTO.
- `lib/features/auth/` — kirish, ro'yxatdan o'tish (admin yaratadi), SMS tasdiqlash, sessiya.
- `lib/features/student/` — Asosiy, Darslar, Administrator, Chatlar, Bildirishnomalar, Profil.
- `lib/features/teacher/` — Asosiy, Darslar/guruhlar, Davomat, Uy vazifasi, Chatlar, Bildirishnomalar, Profil.
- `lib/features/admin/` — Dashboard, O'quvchilar, O'qituvchilar, Guruhlar, Xonalar, Jadval, Davomat, Uy vazifasi, Xabarlar, Yangiliklar, Bildirishnoma markazi.
- `lib/features/chat/` — realtime xabarlar, guruh/1-1, o'qilgan holati.
- `lib/features/calls/` — LiveKit xona, audio/video.
- `lib/features/notifications/` — FCM token ro'yxati, lokal rejalashtirish (1 soat oldin) + server-side cron.

## 3. Xavfsizlik
- Supabase Auth (email/telefon + parol). Rol `profiles.role` da (`student|teacher|admin`), JWT claimga ko'chiriladi (auth hook).
- RLS barcha jadvallarda majburiy. `auth.uid()` va `role()` funksiyasi.
- Shaxsiy/ota-ona telefoni: faqat o'z egasi va admin; o'qituvchi faqat `teacher_can_view_parent_phone=true` bo'lgan tayinlangan guruh o'quvchisi uchun (RLS orqali).
- Storage bucket: `avatars` (public read, owner write), `homework-files` (guruh a'zolari read, teacher/admin write), `chat-media` (conversation member read/write).
- Hech qachon service_role kaliti klientda emas. Faqat anon key.

## 4. Realtime
- Supabase Realtime: `messages`, `notifications`, `announcements`, `lessons`, `homework`, `attendance` jadvallariga obuna.
- Chat: `messages` INSERT obunasi conversation bo'yicha.

## 5. Dars oldi bildirishnoma (1 soat)
- `pg_cron` + `pg_net` (yoki Supabase Scheduled Edge Function) har 5 daqiqada: keyingi 55-65 daqiqadagi darslarni topib, `notifications` yozadi va `send-notification` Edge Function chaqiradi.
- Mobil tomonda ham `flutter_local_notifications` bilan zaxira rejalashtirish (ilova ochilganda sinxronlanadi).

## 6. Konfliktlarni oldini olish
- DB constraint/trigger: bir o'qituvchi bir vaqtda 2 darsga biriktirilmaydi; bir xona bir vaqtda band qilinmaydi; guruh sig'imi oshirilmaydi.
- `lessons` uchun exclusion constraint (tstzrange).

## 7. Muhit o'zgaruvchilari (klient)
- `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `LIVEKIT_URL`, `FCM_VAPID` (web). Barchasi `.env`/dart-define orqali; sirlar commit qilinmaydi.
