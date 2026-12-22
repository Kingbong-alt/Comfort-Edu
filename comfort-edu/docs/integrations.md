# COMFORT EDU — Tashqi integratsiyalar va sozlash

| Xizmat | Maqsad | Kalitlar (faqat server/.env) |
|---|---|---|
| Supabase | DB, Auth, Storage, Realtime, Edge Functions | SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, SUPABASE_ANON_KEY |
| Firebase Cloud Messaging | Push bildirishnomalar | FCM service account JSON (Edge Function), google-services.json, GoogleService-Info.plist |
| SMS provayder | Telefon tasdiqlash | Eskiz.uz: SMS_API_TOKEN yoki Twilio/PlayMobile |
| LiveKit | Audio/video qo'ng'iroqlar | LIVEKIT_URL, LIVEKIT_API_KEY, LIVEKIT_API_SECRET (Edge Function) |
| Email (ixtiyoriy) | Admin taklifnomalari | SMTP yoki Resend |

## Sozlash tartibi
1. Supabase loyiha yaratish → `supabase db push` (migrations).
2. Auth: Phone + Email enabled; SMS provayder ulash (`auth-sms-hook`).
3. Storage bucket yaratish: avatars, homework-files, chat-media (migrations ichida).
4. Edge Functions deploy: create-livekit-token, send-notification, send-sms-otp, verify-sms-otp, lesson-reminder-cron.
5. Firebase loyiha → Android/iOS ilovaga qo'shish → FCM token `device_tokens` ga yoziladi.
6. LiveKit server/Cloud → token faqat Edge Function orqali.
7. Flutter: `flutter pub get`, `--dart-define` bilan ishga tushurish.
8. Admin web: Flutter Web build → hosting.

## Maxfiylik
- Service role key, FCM server key, LiveKit secret hech qachon klientga kirmaydi.
- Klientda faqat SUPABASE_ANON_KEY, LIVEKIT_URL (public), FCM dastlabki konfiguratsiya.
