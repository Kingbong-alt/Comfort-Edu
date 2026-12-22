// Edge Function: lesson-reminder-cron — dars boshlanishidan 1 soat oldin bildirishnoma
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
Deno.serve(async () => {
  const supabase = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);
  const now = new Date();
  const from = new Date(now.getTime() + 55 * 60000).toISOString();
  const to = new Date(now.getTime() + 65 * 60000).toISOString();
  const { data: lessons } = await supabase.from('lessons').select('id, group_id, starts_at, classroom_id, teacher_id, subject_id, status, groups(name), subjects(name), classrooms(room_number), teacher:profiles!lessons_teacher_id_fkey(first_name,last_name)').gte('starts_at', from).lte('starts_at', to).eq('status', 'planned');
  const notifications: any[] = [];
  for (const l of lessons ?? []) {
    const { data: students } = await supabase.from('group_students').select('student_id').eq('group_id', l.group_id);
    const body = `${l.subjects?.name} • ${l.teacher?.first_name} ${l.teacher?.last_name} • Xona ${l.classrooms?.room_number} • ${new Date(l.starts_at).toLocaleTimeString('uz-UZ', { hour: '2-digit', minute: '2-digit' })}`;
    for (const s of students ?? []) {
      notifications.push({ user_id: s.student_id, type: 'lesson_reminder', title: '1 soatdan keyin dars', body, data: { lesson_id: l.id, subject: l.subjects?.name, classroom: l.classrooms?.room_number, start_time: l.starts_at } });
    }
    notifications.push({ user_id: l.teacher_id, type: 'lesson_reminder', title: '1 soatdan keyin darsingiz bor', body, data: { lesson_id: l.id } });
  }
  if (notifications.length) await supabase.from('notifications').insert(notifications);
  return new Response(JSON.stringify({ created: notifications.length }), { headers: { 'Content-Type': 'application/json' } });
});
