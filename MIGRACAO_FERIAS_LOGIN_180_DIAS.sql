-- TERMO DE FÉRIAS, ALERTA 180 DIAS E PRESENÇA DOS USUÁRIOS
-- Execute no SQL Editor do Supabase antes de publicar a versão atualizada.

alter table public.lancamentos_ferias
  add column if not exists antecipacao_decimo_terceiro text default 'NÃO',
  add column if not exists abono_pecuniario text default 'NÃO';

alter table public.perfis_acesso
  add column if not exists last_login_at timestamptz,
  add column if not exists last_seen_at timestamptz,
  add column if not exists is_online boolean not null default false;

-- Cada usuário pode atualizar somente sua própria linha (heartbeat/login/logout).
drop policy if exists perfil_presenca_propria on public.perfis_acesso;
create policy perfil_presenca_propria on public.perfis_acesso
  for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

grant update (last_login_at, last_seen_at, is_online) on public.perfis_acesso to authenticated;
notify pgrst, 'reload schema';
