import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'
const cors = { 'Access-Control-Allow-Origin': '*', 'Access-Control-Allow-Headers': 'authorization, apikey, content-type, x-client-info', 'Access-Control-Allow-Methods': 'POST, OPTIONS' }
const json = (body: unknown, status = 200) => new Response(JSON.stringify(body), { status, headers: { ...cors, 'Content-Type': 'application/json' } })
Deno.serve(async (req) => {
 if (req.method === 'OPTIONS') return new Response('ok', { headers: cors })
 if (req.method !== 'POST') return json({ error: 'Method not allowed' }, 405)
 const url = Deno.env.get('SUPABASE_URL')!, anon = Deno.env.get('SUPABASE_ANON_KEY')!, service = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
 const auth = req.headers.get('Authorization') || ''
 const caller = createClient(url, anon, { global: { headers: { Authorization: auth } } })
 const { data: { user } } = await caller.auth.getUser()
 if (!user || user.email?.toLowerCase() !== 'claudio.aquino@gmail.com') return json({ error: 'Apenas o administrador principal pode criar usuários.' }, 403)
 const body = await req.json(); const email = String(body.email || '').trim().toLowerCase(), password = String(body.password || '')
 if (!email || password.length < 8 || !['consulta','operador'].includes(body.papel)) return json({ error: 'Informe e-mail, senha com ao menos 8 caracteres e permissão válida.' }, 400)
 const admin = createClient(url, service)
 const { data, error } = await admin.auth.admin.createUser({ email, password, email_confirm: true, user_metadata: { nome: body.nome || '' } })
 if (error) return json({ error: error.message }, 400)
 const { error: profileError } = await admin.from('perfis_acesso').upsert({ user_id: data.user.id, email, nome: body.nome || '', papel: body.papel, unidade: body.unidade || 'Marília', ativo: true })
 if (profileError) { await admin.auth.admin.deleteUser(data.user.id); return json({ error: profileError.message }, 400) }
 return json({ ok: true, email })
})
