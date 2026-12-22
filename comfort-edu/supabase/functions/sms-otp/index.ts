// Edge Function: sms-otp — WhatsApp/SMS orqali tasdiqlash kodi (Eskiz.uz misoli)
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
const hash = async (code: string) => {
  const bytes = new TextEncoder().encode(code + Deno.env.get('OTP_SALT'));
  const digest = await crypto.subtle.digest('SHA-256', bytes);
  return Array.from(new Uint8Array(digest)).map(b => b.toString(16).padStart(2, '0')).join('');
};
Deno.serve(async (req) => {
  const { action, phone, code, purpose } = await req.json();
  const token = (req.headers.get('Authorization') ?? '').replace('Bearer ', '');
  const supabase = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);
  const user = await supabase.auth.getUser(token);
  if (user.error || !user.data.user) return new Response('Unauthorized', { status: 401 });
  const uid = user.data.user.id;
  if (action === 'send') {
    const code = String(Math.floor(100000 + Math.random() * 900000));
    const expires = new Date(Date.now() + 5 * 60000).toISOString();
    await supabase.from('phone_verifications').insert({ user_id: uid, phone, purpose: purpose ?? 'own_phone', code_hash: await hash(code), expires_at: expires });
    const sms = await fetch('https://api.eskiz.uz/api/message/sms/send', {
      method: 'POST', headers: { Authorization: `Bearer ${Deno.env.get('SMS_API_TOKEN')}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({ mobile_phone: phone.replace('+', ''), message: `COMFORT EDU tasdiqlash kodi: ${code}`, from: '4546' })
    });
    if (!sms.ok) return new Response('SMS yuborilmadi', { status: 502 });
    return new Response(JSON.stringify({ ok: true }), { headers: { 'Content-Type': 'application/json' } });
  }
  if (action === 'verify') {
    const { data: rows } = await supabase.from('phone_verifications').select('id, code_hash, expires_at').eq('user_id', uid).eq('phone', phone).eq('purpose', purpose ?? 'own_phone').is('verified_at', null).order('created_at', { ascending: false }).limit(1);
    const row = rows?.[0];
    if (!row || new Date(row.expires_at) < new Date() || row.code_hash !== await hash(code ?? '')) return new Response('Kod noto''g''ri yoki muddati tugagan', { status: 400 });
    await supabase.from('phone_verifications').update({ verified_at: new Date().toISOString() }).eq('id', row.id);
    const column = (purpose ?? 'own_phone') === 'parent_phone' ? 'parent_phone' : 'phone';
    await supabase.from('profiles').update({ [column]: phone }).eq('id', uid);
    return new Response(JSON.stringify({ ok: true }), { headers: { 'Content-Type': 'application/json' } });
  }
  return new Response('Bad action', { status: 400 });
});
