-- GRUPO AQUINO | Controle de acesso por usuário. Execute no SQL Editor do Supabase.
create table if not exists public.perfis_acesso (
 user_id uuid primary key references auth.users(id) on delete cascade,
 email text not null,
 nome text,
 papel text not null default 'consulta' check (papel in ('consulta','operador','admin')),
 unidade text default 'Marília',
 ativo boolean not null default true,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
alter table public.perfis_acesso enable row level security;
create or replace function public.meu_papel() returns text language sql stable security definer set search_path=public as $$
 select case when lower(coalesce(auth.jwt()->>'email',''))='claudio.aquino@gmail.com' then 'admin'
 else coalesce((select papel from public.perfis_acesso where user_id=auth.uid() and ativo=true),'consulta') end
$$;
create or replace function public.acesso_ativo() returns boolean language sql stable security definer set search_path=public as $$
 select lower(coalesce(auth.jwt()->>'email',''))='claudio.aquino@gmail.com' or exists(select 1 from public.perfis_acesso where user_id=auth.uid() and ativo=true)
$$;
drop policy if exists perfil_ver on public.perfis_acesso;
create policy perfil_ver on public.perfis_acesso for select to authenticated using (user_id=auth.uid() or public.meu_papel()='admin');
drop policy if exists perfil_admin on public.perfis_acesso;
create policy perfil_admin on public.perfis_acesso for all to authenticated using (public.meu_papel()='admin') with check (public.meu_papel()='admin');
-- O e-mail do administrador principal é reconhecido pelo JWT; o restante recebe consulta até ser cadastrado.
insert into public.perfis_acesso(user_id,email,nome,papel,unidade,ativo)
select id,email,'Claudio Aquino','admin','Administração',true from auth.users where lower(email)='claudio.aquino@gmail.com'
on conflict(user_id) do update set papel='admin',ativo=true,email=excluded.email,updated_at=now();
insert into public.perfis_acesso(user_id,email,nome,papel,unidade,ativo)
select id,email,coalesce(raw_user_meta_data->>'nome',''),'consulta','Marília',true from auth.users where lower(email)<>'claudio.aquino@gmail.com'
on conflict(user_id) do nothing;
-- Regras aplicadas a todas as tabelas de dados públicas, inclusive módulos auxiliares e tabelas criadas em migrações.
do $$ declare t record; p record; begin
 for t in select tablename from pg_tables where schemaname='public' and tablename<>'perfis_acesso' loop
  execute format('alter table public.%I enable row level security',t.tablename);
  for p in select policyname from pg_policies where schemaname='public' and tablename=t.tablename loop
   execute format('drop policy %I on public.%I',p.policyname,t.tablename);
  end loop;
  execute format('create policy ga_select on public.%I for select to authenticated using (public.acesso_ativo())',t.tablename);
  execute format('create policy ga_insert on public.%I for insert to authenticated with check (public.meu_papel() in (''operador'',''admin''))',t.tablename);
  execute format('create policy ga_update on public.%I for update to authenticated using (public.meu_papel() in (''operador'',''admin'')) with check (public.meu_papel() in (''operador'',''admin''))',t.tablename);
  execute format('create policy ga_delete on public.%I for delete to authenticated using (public.meu_papel()=''admin'')',t.tablename);
 end loop;
end $$;
notify pgrst,'reload schema';
