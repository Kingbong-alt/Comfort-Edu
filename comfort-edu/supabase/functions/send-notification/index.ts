// Supabase Edge Function: send-notification
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
Deno.serve(async (req) => {
  if (req.method !== 'POST') return new Response('Method not allowed', { status: 405 });
  const payload = await req.json();
  const supabase = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);
  const token = (req.headers.get('Authorization') ?? '').replace('Bearer ', '');
  const caller = await supabase.auth.getUser(token);
  if (caller.error || !caller.data.user) return new Response('Unauthorized', { status: 401 });
  const { data: profile } = await supabase.from('profiles').select('role').eq('id', caller.data.user.id).single();
  if (profile?.role !== 'admin' && payload.type !== 'system') return new Response('Forbidden', { status: 403 });
  const rows = (payload.user_ids ?? []).map((id: string) => ({
    user_id: id, type: payload.type ?? 'general', title: payload.title, body: payload.body, data: payload.data ?? {}
  }));
  const { error } = await supabase.from('notifications').insert(rows);
  if (error) return new Response(error.message, { status: 400 });
  const { data: tokens } = await supabase.from('device_tokens').select('token').in('user_id', payload.user_ids ?? []);
  const fcmKey = Deno.env.get('FCM_SERVER_KEY');
  if (fcmKey) {
    await fetch('https://fcm.googleapis.com/fcm/send', {
      method: 'POST', headers: { 'Content-Type': 'application/json', Authorization: `key=${fcmKey}` },
      body: JSON.stringify({ registration_ids: tokens?.map((t) => t.token) ?? [], notification: { title: payload.title, body: payload.body }, data: payload.data ?? {} })
    });
  }
  return new Response(JSON.stringify({ ok: true, sent: rows.length }), { headers: { 'Content-Type': 'application/json' } });
});
