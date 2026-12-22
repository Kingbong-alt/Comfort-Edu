-- COMFORT EDU — boshlang'ich sxema, RLS va triggerlar
create extension if not exists pgcrypto;
create extension if not exists btree_gist;

create type public.user_role as enum ('student','teacher','admin');
create type public.lesson_status as enum ('planned','completed','cancelled');
create type public.attendance_status as enum ('present','absent','late');
create type public.audience_type as enum ('all','students','teachers','group','user');
create type public.conversation_type as enum ('direct','group','admin_channel','teacher_general');
create type public.request_status as enum ('pending','approved','rejected');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  role public.user_role not null default 'student',
  first_name text not null default '',
  last_name text not null default '',
  phone text,
  parent_phone text,
  avatar_url text,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.student_profiles (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  parent_phone text,
  parent_phone_verified_at timestamptz,
  birth_date date,
  note text,
  teacher_can_view_parent_phone boolean not null default false
);

create table public.teacher_profiles (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  specialization text,
  bio text
);

create table public.administrators (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  title text
);

create table public.parent_contacts (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  phone text not null,
  verified_at timestamptz,
  created_at timestamptz not null default now()
);

create table public.subjects (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  description text
);

create table public.classrooms (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  room_number text not null unique,
  capacity int not null default 30 check (capacity > 0),
  is_active boolean not null default true
);

create table public.groups (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  description text,
  capacity int not null default 30 check (capacity > 0),
  teacher_id uuid references public.profiles(id),
  classroom_id uuid references public.classrooms(id),
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.group_students (
  group_id uuid not null references public.groups(id) on delete cascade,
  student_id uuid not null references public.profiles(id) on delete cascade,
  joined_at timestamptz not null default now(),
  primary key (group_id, student_id)
);

create table public.lessons (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.groups(id) on delete cascade,
  subject_id uuid not null references public.subjects(id),
  teacher_id uuid not null references public.profiles(id),
  classroom_id uuid not null references public.classrooms(id),
  day_of_week smallint not null check (day_of_week between 1 and 7),
  start_time time not null,
  end_time time not null,
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  status public.lesson_status not null default 'planned',
  completed_at timestamptz,
  completed_by uuid references public.profiles(id),
  version int not null default 1,
  created_at timestamptz not null default now(),
  constraint valid_time check (end_time > start_time),
  constraint valid_range check (ends_at > starts_at),
  constraint teacher_no_overlap exclude using gist (teacher_id with =, tstzrange(starts_at, ends_at, '[)') with &&),
  constraint room_no_overlap exclude using gist (classroom_id with =, tstzrange(starts_at, ends_at, '[)') with &&)
);

create table public.attendance (
  id uuid primary key default gen_random_uuid(),
  lesson_id uuid not null references public.lessons(id) on delete cascade,
  student_id uuid not null references public.profiles(id) on delete cascade,
  status public.attendance_status not null,
  marked_by uuid not null references public.profiles(id),
  marked_at timestamptz not null default now(),
  note text,
  unique (lesson_id, student_id)
);

create table public.homework (
  id uuid primary key default gen_random_uuid(),
  lesson_id uuid unique references public.lessons(id) on delete cascade,
  group_id uuid not null references public.groups(id) on delete cascade,
  teacher_id uuid not null references public.profiles(id),
  description text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.homework_attachments (
  id uuid primary key default gen_random_uuid(),
  homework_id uuid not null references public.homework(id) on delete cascade,
  file_url text not null,
  file_name text not null
);

create table public.announcements (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  body text not null,
  audience public.audience_type not null default 'all',
  target_group_id uuid references public.groups(id),
  target_user_id uuid references public.profiles(id),
  created_by uuid not null references public.profiles(id),
  created_at timestamptz not null default now()
);

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  type text not null,
  title text not null,
  body text not null,
  data jsonb not null default '{}'::jsonb,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

create table public.conversations (
  id uuid primary key default gen_random_uuid(),
  type public.conversation_type not null,
  title text,
  group_id uuid references public.groups(id) on delete cascade,
  created_by uuid not null references public.profiles(id),
  created_at timestamptz not null default now()
);

create table public.conversation_members (
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  role text not null default 'member',
  joined_at timestamptz not null default now(),
  primary key (conversation_id, user_id)
);

create table public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  sender_id uuid not null references public.profiles(id),
  body text,
  attachment_url text,
  created_at timestamptz not null default now(),
  edited_at timestamptz
);

create table public.message_reads (
  message_id uuid not null references public.messages(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  read_at timestamptz not null default now(),
  primary key (message_id, user_id)
);

create table public.call_sessions (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  room_name text not null,
  type text not null check (type in ('audio','video')),
  started_by uuid not null references public.profiles(id),
  status text not null default 'active',
  started_at timestamptz not null default now(),
  ended_at timestamptz
);

create table public.absence_requests (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  lesson_id uuid references public.lessons(id) on delete set null,
  reason text not null,
  status public.request_status not null default 'pending',
  reviewed_by uuid references public.profiles(id),
  created_at timestamptz not null default now()
);

create table public.device_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  token text not null unique,
  platform text not null check (platform in ('android','ios','web')),
  updated_at timestamptz not null default now()
);

create table public.phone_verifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  phone text not null,
  purpose text not null check (purpose in ('own_phone','parent_phone')),
  code_hash text not null,
  expires_at timestamptz not null,
  verified_at timestamptz,
  created_at timestamptz not null default now()
);

create index idx_lessons_teacher_starts on public.lessons(teacher_id, starts_at);
create index idx_lessons_group_starts on public.lessons(group_id, starts_at);
create index idx_lessons_room_starts on public.lessons(classroom_id, starts_at);
create index idx_messages_conversation_created on public.messages(conversation_id, created_at desc);
create index idx_notifications_user_unread on public.notifications(user_id, is_read, created_at desc);
create index idx_group_students_student on public.group_students(student_id);
create index idx_attendance_student_lesson on public.attendance(student_id, lesson_id);
