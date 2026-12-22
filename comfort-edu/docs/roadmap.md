# COMFORT EDU — Ishlab chiqish yo'l xaritasi

Bosqichlar (tartib bilan):
1. Arxitektura + DB sxemasi + Supabase migratsiyalari + RLS.
2. Autentifikatsiya + rollar (student/teacher/admin) + profillar + SMS tasdiqlash.
3. Talaba ilovasi: Asosiy/Darslar/Administrator/Chatlar/Bildirishnomalar/Profil.
4. O'qituvchi ilovasi: Asosiy/Darslar/guruhlar/davomat/Darsni yakunlash/Chatlar/Bildirishnomalar.
5. Administrator paneli: dashboard + boshqaruv sahifalari.
6. Dars jadvali, guruhlar, davomat (konflikt oldini olish bilan).
7. Uy vazifasi + bildirishnomalar (1 soat oldin, FCM).
8. Realtime chat + ovoz/video (LiveKit), o'qilgan holati.
9. Xavfsizlik testi + deploy (Android/iOS build, web hosting, Edge Functions, monitoring).

Har bosqich tugagach: `flutter analyze`, `flutter test`, Supabase migratsiyasini staging'da sinash.
