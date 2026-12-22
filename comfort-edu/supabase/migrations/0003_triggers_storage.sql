-- Triggerlar: guruh sig'imi, davomat a'zoligi, yakunlash qoidalari, profil yaratish
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, role, first_name, last_name, phone)
  values (new.id, coalesce((new.raw_user_meta_data->>'role')::public.user_role, 'student'),
          coalesce(new.raw_user_meta_data->>'first_name',''), coalesce(new.raw_user_meta_data->>'last_name',''),
          new.phone)
  on conflict (id) do nothing;
  return new;
end; $$;
create trigger on_auth_user_created after insert on auth.users for each row execute function public.handle_new_user();

create or replace function public.enforce_group_capacity() returns trigger
language plpgsql as $$
declare cap int; cnt int;
begin
  select capacity into cap from public.groups where id = new.group_id;
  select count(*) into cnt from public.group_students where group_id = new.group_id;
  if cnt >= cap then raise exception 'Guruh sig'imi to'lgan'; end if;
  return new;
end; $$;
create trigger trg_group_capacity before insert on public.group_students for each row execute function public.enforce_group_capacity();

create or replace function public.enforce_attendance_member() returns trigger
language plpgsql as $$
declare gid uuid;
begin
  select group_id into gid from public.lessons where id = new.lesson_id;
  if not exists(select 1 from public.group_students where group_id=gid and student_id=new.student_id) then
    raise exception 'Talaba bu guruhga tegishli emas';
  end if;
  return new;
end; $$;
create trigger trg_attendance_member before insert on public.attendance for each row execute function public.enforce_attendance_member();

create or replace function public.enforce_lesson_completion() returns trigger
language plpgsql as $$
begin
  if new.status = 'completed' and old.status <> 'completed' then
    if now() < new.ends_at and not public.is_admin() then
      raise exception 'Dars tugash vaqtidan oldin yakunlanmaydi';
    end if;
    if not public.is_admin() and new.completed_by is distinct from auth.uid() then
      raise exception 'Faqat tayinlangan o''qituvchi yakunlaydi';
    end if;
    new.completed_at := now();
  end if;
  if old.status = 'completed' and new.status = 'completed' and not public.is_admin() then
    raise exception 'Dars allaqachon yakunlangan';
  end if;
  return new;
end; $$;
create trigger trg_lesson_completion before update on public.lessons for each row execute function public.enforce_lesson_completion();

-- Storage bucketlar
insert into storage.buckets (id, name, public) values
  ('avatars','avatars',true),
  ('homework-files','homework-files',false),
  ('chat-media','chat-media',false)
on conflict (id) do nothing;

create policy "avatars_read" on storage.objects for select using (bucket_id='avatars');
create policy "avatars_write" on storage.objects for insert to authenticated with check (bucket_id='avatars' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "avatars_update" on storage.objects for update to authenticated using (bucket_id='avatars' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "hw_read" on storage.objects for select to authenticated using (bucket_id='homework-files' and public.is_admin());
create policy "hw_write" on storage.objects for insert to authenticated with check (bucket_id='homework-files' and public.role() in ('teacher','admin'));
create policy "chat_read" on storage.objects for select to authenticated using (bucket_id='chat-media' and public.is_admin());
create policy "chat_write" on storage.objects for insert to authenticated with check (bucket_id='chat-media' and public.is_admin() or (bucket_id='chat-media' and public.role() in ('student','teacher')));

-- Realtime
alter publication supabase_realtime add table public.messages;
alter publication supabase_realtime add table public.notifications;
alter publication supabase_realtime add table public.lessons;
alter publication supabase_realtime add table public.announcements;
alter publication supabase_realtime add table public.homework;
alter publication supabase_realtime add table public.attendance;
-- Guruh talabalari: faqat ruxsatli ochiq ma'lumotlar
create or replace function public.get_group_students(p_group uuid) returns table (
  id uuid, first_name text, last_name text, avatar_url text
) language plpgsql security definer set search_path = public as $$
begin
  if not (public.is_admin() or exists(select 1 from public.groups where id=p_group and teacher_id=auth.uid())) then
    raise exception 'Ruxsat yo''q';
  end if;
  return query
    select p.id, p.first_name, p.last_name, p.avatar_url
    from public.group_students gs join public.profiles p on p.id=gs.student_id
    where gs.group_id=p_group;
end; $$;
grant execute on function public.get_group_students(uuid) to authenticated;
