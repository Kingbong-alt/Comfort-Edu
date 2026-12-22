-- Birinchi administrator (parolni ishga tushurgandan keyin o'zgartiring)
insert into auth.users (id, instance_id, email, encrypted_password, email_confirmed_at, raw_user_meta_data, created_at, updated_at)
values ('00000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000000', 'admin@comfortedu.uz', crypt('Admin123!', gen_salt('bf')), now(), '{"role":"admin","first_name":"Administrator"}', now(), now())
on conflict (id) do nothing;
insert into public.administrators (user_id, title) values ('00000000-0000-0000-0000-000000000001', 'Bosh administrator') on conflict do nothing;
insert into public.subjects (name) values ('Matematika'),('O\'zbek tili'),('Ingliz tili'),('Fizika'),('Informatika') on conflict do nothing;
