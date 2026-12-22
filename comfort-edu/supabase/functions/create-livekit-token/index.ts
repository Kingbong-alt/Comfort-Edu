// Edge Function: create-livekit-token (faqat autentifikatsiyalangan va conversation a'zosi)
import { AccessToken } from 'https://esm.sh/livekit-server-sdk@2';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
Deno.serve(async (req) => {
  const { conversation_id, type } = await req.json();
  const token = (req.headers.get('Authorization') ?? '').replace('Bearer ', '');
  const supabase = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);
  const user = await supabase.auth.getUser(token);
  if (user.error || !user.data.user) return new Response('Unauthorized', { status: 401 });
  const { data: member } = await supabase.from('conversation_members').select('user_id').eq('conversation_id', conversation_id).eq('user_id', user.data.user.id).maybeSingle();
  if (!member) return new Response('Forbidden', { status: 403 });
  const at = new AccessToken(Deno.env.get('LIVEKIT_API_KEY')!, Deno.env.get('LIVEKIT_API_SECRET')!, { identity: user.data.user.id, name: user.data.user.id });
  at.addGrant({ room: conversation_id, roomJoin: true, canPublish: true, canSubscribe: true, canPublishData: true });
  await supabase.from('call_sessions').insert({ conversation_id, room_name: conversation_id, type: type ?? 'video', started_by: user.data.user.id });
  return new Response(JSON.stringify({ token: await at.toJwt(), url: Deno.env.get('LIVEKIT_URL') }), { headers: { 'Content-Type': 'application/json' } });
});
