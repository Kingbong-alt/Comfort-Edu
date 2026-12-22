# COMFORT EDU — Ma'lumotlar bazasi sxemasi (PostgreSQL/Supabase)

## Asosiy jadvallar
- `profiles` (id uuid PK = auth.users.id, role, first_name, last_name, phone, avatar_url, is_active, created_at)
- `student_profiles` (user_id PK/FK profiles, parent_phone, birth_date, note)
- `teacher_profiles` (user_id PK/FK profiles, bio, specialization)
- `administrators` (user_id PK/FK profiles, title)
- `parent_contacts` (id, student_id FK, phone, verified_at) — alohida tarix/tekshiruv uchun; asosiy ko'rinish `student_profiles.parent_phone`
- `groups` (id, name, description, capacity, teacher_id FK profiles, is_active)
- `group_students` (group_id FK, student_id FK, joined_at, PK(group_id,student_id))
- `classrooms` (id, name, room_number, capacity, is_active)
- `subjects` (id, name, description)
- `lessons` (id, group_id, subject_id, teacher_id, classroom_id, day_of_week smallint, start_time time, end_time time, starts_at timestamptz, ends_at timestamptz, status planned|completed|cancelled, completed_at, completed_by)
- `attendance` (id, lesson_id, student_id, status present|absent|late, marked_by, marked_at, note, UNIQUE(lesson_id,student_id))
- `homework` (id, lesson_id UNIQUE, group_id, teacher_id, description, created_at, updated_at)
- `homework_attachments` (id, homework_id, file_url, file_name)
- `announcements` (id, title, body, audience all|students|teachers|group|user, target_group_id, target_user_id, created_by, created_at)
- `notifications` (id, user_id, type, title, body, data jsonb, is_read, created_at)
- `conversations` (id, type direct|group|admin_channel|teacher_general, title, group_id nullable, created_by, created_at)
- `conversation_members` (conversation_id, user_id, role member|admin, joined_at, PK(conversation_id,user_id))
- `messages` (id, conversation_id, sender_id, body, attachment_url, created_at, edited_at)
- `message_reads` (message_id, user_id, read_at, PK(message_id,user_id))
- `call_sessions` (id, conversation_id, room_name, type audio|video, started_by, status, started_at, ended_at)
- `absence_requests` (id, student_id, lesson_id nullable, reason, status pending|approved|rejected, reviewed_by, created_at)
- `device_tokens` (id, user_id, token, platform android|ios|web, updated_at, UNIQUE(token))
- `phone_verifications` (id, user_id, phone, purpose own_phone|parent_phone, code_hash, expires_at, verified_at)

## Muhim cheklovlar
- `lessons`: `CHECK (end_time > start_time)`, `CHECK (starts_at < ends_at)`.
- O'qituvchi konfliktini oldini olish: bir xil `teacher_id` + kesishuvchi vaqt oralig'i taqiqlanadi (trigger/exclusion).
- Xona konflikti: bir xil `classroom_id` + kesishuvchi vaqt oralig'i taqiqlanadi.
- `group_students` soni `groups.capacity` dan oshmasin (trigger).
- `attendance` faqat guruh a'zosi uchun (trigger).
- `lessons.status='completed'` qayta yakunlash faqat admin (RLS + trigger).

## RLS tamoyillari
- `profiles`: o'z profilini ko'rish/yangilash; admin hammasini; o'qituvchi o'z guruhidagi talabalarni ko'radi (cheklangan ustunlar view orqali).
- `student_profiles`: egasi va admin; `parent_phone` faqat egasi/admin va ruxsatli tayinlangan o'qituvchi (`SECURITY DEFINER` view `student_public_profiles` vs `student_private_profiles`).
- `messages/conversations`: faqat `conversation_members` a'zosi.
- `attendance/homework/lessons`: tegishli guruh o'qituvchisi yozadi; talaba o'z guruhinikini o'qiydi; admin to'liq.
- `notifications`: faqat egasi o'qiydi/yangilaydi.

## Indekslar
- `messages(conversation_id, created_at desc)`
- `notifications(user_id, is_read, created_at desc)`
- `lessons(teacher_id, starts_at)`, `lessons(group_id, starts_at)`, `lessons(classroom_id, starts_at)`
- `group_students(student_id)`, `attendance(student_id, lesson_id)`
