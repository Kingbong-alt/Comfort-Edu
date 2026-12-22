-- RLS: barcha jadvallarda yoqiladi
alter table public.profiles enable row level security;
alter table public.student_profiles enable row level security;
alter table public.teacher_profiles enable row level security;
alter table public.administrators enable row level security;
alter table public.parent_contacts enable row level security;
alter table public.subjects enable row level security;
alter table public.classrooms enable row level security;
alter table public.groups enable row level security;
alter table public.group_students enable row level security;
alter table public.lessons enable row level security;
alter table public.attendance enable row level security;
alter table public.homework enable row level security;
alter table public.homework_attachments enable row level security;
alter table public.announcements enable row level security;
alter table public.notifications enable row level security;
alter table public.conversations enable row level security;
alter table public.conversation_members enable row level security;
alter table public.messages enable row level security;
alter table public.message_reads enable row level security;
alter table public.call_sessions enable row level security;
alter table public.absence_requests enable row level security;
alter table public.device_tokens enable row level security;
alter table public.phone_verifications enable row level security;

create or replace function public.role() returns public.user_role
language sql stable security definer set search_path = public as $$
  select role from public.profiles where id = auth.uid();
$$;

create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists(select 1 from public.profiles where id = auth.uid() and role = 'admin' and is_active);
$$;

create or replace function public.in_group(p_group uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists(
    select 1 from public.group_students gs where gs.group_id = p_group and gs.student_id = auth.uid()
    union all
    select 1 from public.groups g where g.id = p_group and g.teacher_id = auth.uid()
  );
$$;

create or replace function public.is_member(p_conversation uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists(select 1 from public.conversation_members where conversation_id = p_conversation and user_id = auth.uid());
$$;

-- profiles
create policy "profiles_read" on public.profiles for select using (
  id = auth.uid() or public.is_admin()
);

-- Boshqa foydalanuvchilar uchun faqat ochiq ma'lumotlar (telefonlar yo'q)
create or replace view public.profiles_public_view as
select p.id, p.first_name, p.last_name, p.avatar_url, p.role
from public.profiles p
where p.is_active and (
  public.is_admin() or p.id = auth.uid()
  or exists (
    select 1 from public.group_students gs join public.groups g on g.id = gs.group_id
    where gs.student_id = p.id and (g.teacher_id = auth.uid() or gs.group_id in (
      select group_id from public.group_students where student_id = auth.uid()))
  )
  or exists (
    select 1 from public.conversation_members m1 join public.conversation_members m2 on m1.conversation_id = m2.conversation_id
    where m1.user_id = auth.uid() and m2.user_id = p.id
  )
);
grant select on public.profiles_public_view to authenticated;
create policy "profiles_self_update" on public.profiles for update using (id = auth.uid()) with check (id = auth.uid());
create policy "profiles_admin_all" on public.profiles for all using (public.is_admin()) with check (public.is_admin());

-- student/teacher/admin private tables
create policy "student_profiles_owner_admin" on public.student_profiles for all using (
  user_id = auth.uid() or public.is_admin()
) with check (user_id = auth.uid() or public.is_admin());
create policy "teacher_profiles_owner_admin" on public.teacher_profiles for all using (
  user_id = auth.uid() or public.is_admin()
) with check (user_id = auth.uid() or public.is_admin());
create policy "admins_self_admin" on public.administrators for all using (user_id = auth.uid() or public.is_admin()) with check (public.is_admin());
create policy "parent_contacts_owner_admin" on public.parent_contacts for all using (
  student_id = auth.uid() or public.is_admin()
) with check (student_id = auth.uid() or public.is_admin());

-- view: o'qituvchi uchun ruxsatli talaba ma'lumotlari (telefon faqat ruxsat bilan)
create or replace view public.student_authorized_view as
select p.id, p.first_name, p.last_name, p.avatar_url, p.role, p.is_active,
  case when public.is_admin() or sp.teacher_can_view_parent_phone then sp.parent_phone else null end as parent_phone
from public.profiles p join public.student_profiles sp on sp.user_id = p.id
where public.is_admin() or p.id = auth.uid() or exists (
  select 1 from public.group_students gs join public.groups g on g.id = gs.group_id
  where gs.student_id = p.id and g.teacher_id = auth.uid()
);
grant select on public.student_authorized_view to authenticated;

-- subjects/classrooms/groups
create policy "subjects_read" on public.subjects for select to authenticated using (true);
create policy "subjects_admin_write" on public.subjects for all using (public.is_admin()) with check (public.is_admin());
create policy "classrooms_read" on public.classrooms for select using (public.is_admin() or public.role() in ('teacher','student'));
create policy "classrooms_admin_write" on public.classrooms for all using (public.is_admin()) with check (public.is_admin());
create policy "groups_read" on public.groups for select using (
  public.is_admin() or teacher_id = auth.uid() or exists (
    select 1 from public.group_students gs where gs.group_id = groups.id and gs.student_id = auth.uid()
  )
);
create policy "groups_admin_write" on public.groups for all using (public.is_admin()) with check (public.is_admin());
create policy "group_students_read" on public.group_students for select using (
  public.is_admin() or public.in_group(group_id)
);
create policy "group_students_admin_write" on public.group_students for all using (public.is_admin()) with check (public.is_admin());

-- lessons
create policy "lessons_read" on public.lessons for select using (
  public.is_admin() or teacher_id = auth.uid() or public.in_group(group_id)
);
create policy "lessons_teacher_write" on public.lessons for all using (
  public.is_admin() or (public.role() = 'teacher' and teacher_id = auth.uid())
) with check (public.is_admin() or (public.role() = 'teacher' and teacher_id = auth.uid()));

-- attendance
create policy "attendance_read" on public.attendance for select using (
  public.is_admin() or student_id = auth.uid() or exists (
    select 1 from public.lessons l where l.id = attendance.lesson_id and l.teacher_id = auth.uid()
  )
);
create policy "attendance_write" on public.attendance for all using (
  public.is_admin() or exists (
    select 1 from public.lessons l where l.id = attendance.lesson_id and l.teacher_id = auth.uid()
  )
) with check (
  public.is_admin() or exists (
    select 1 from public.lessons l where l.id = attendance.lesson_id and l.teacher_id = auth.uid()
  )
);

-- homework
create policy "homework_read" on public.homework for select using (public.is_admin() or public.in_group(group_id));
create policy "homework_write" on public.homework for all using (
  public.is_admin() or (public.role()='teacher' and teacher_id = auth.uid())
) with check (public.is_admin() or (public.role()='teacher' and teacher_id = auth.uid()));
create policy "homework_att_read" on public.homework_attachments for select using (
  exists(select 1 from public.homework h where h.id = homework_attachments.homework_id and public.in_group(h.group_id))
);
create policy "homework_att_write" on public.homework_attachments for all using (public.is_admin() or public.role()='teacher') with check (public.is_admin() or public.role()='teacher');

-- announcements
create policy "announcements_read" on public.announcements for select using (
  public.is_admin() or audience = 'all'
  or (audience='students' and public.role()='student')
  or (audience='teachers' and public.role()='teacher')
  or (audience='group' and public.in_group(target_group_id))
  or (audience='user' and target_user_id = auth.uid())
);
create policy "announcements_write" on public.announcements for all using (public.is_admin()) with check (public.is_admin());

-- notifications
create policy "notifications_owner" on public.notifications for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "notifications_admin_insert" on public.notifications for insert to authenticated with check (public.is_admin());

-- conversations & messages
create policy "conversations_read" on public.conversations for select using (public.is_admin() or public.is_member(id));
create policy "conversations_write" on public.conversations for all using (public.is_admin() or created_by = auth.uid()) with check (public.is_admin() or created_by = auth.uid());
create policy "members_read" on public.conversation_members for select using (public.is_admin() or public.is_member(conversation_id) or user_id = auth.uid());
create policy "members_write" on public.conversation_members for all using (public.is_admin()) with check (public.is_admin());
create policy "messages_read" on public.messages for select using (public.is_admin() or public.is_member(conversation_id));
create policy "messages_insert" on public.messages for insert to authenticated with check (public.is_member(conversation_id) and sender_id = auth.uid());
create policy "messages_update" on public.messages for update using (sender_id = auth.uid()) with check (sender_id = auth.uid());
create policy "reads_all" on public.message_reads for all using (user_id = auth.uid() or public.is_admin()) with check (user_id = auth.uid());
create policy "calls_read" on public.call_sessions for select using (public.is_admin() or public.is_member(conversation_id));
create policy "calls_write" on public.call_sessions for all using (public.is_member(conversation_id)) with check (public.is_member(conversation_id));

-- absence requests
create policy "absence_read" on public.absence_requests for select using (public.is_admin() or student_id = auth.uid());
create policy "absence_insert" on public.absence_requests for insert to authenticated with check (student_id = auth.uid());
create policy "absence_admin_write" on public.absence_requests for update using (public.is_admin()) with check (public.is_admin());

-- device tokens / otp
create policy "tokens_owner" on public.device_tokens for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "otp_owner" on public.phone_verifications for all using (user_id = auth.uid()) with check (user_id = auth.uid());
