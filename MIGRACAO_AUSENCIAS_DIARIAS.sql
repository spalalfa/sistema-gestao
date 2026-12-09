-- MIGRAÇÃO: AUSÊNCIAS DIÁRIAS
-- Execute no Supabase SQL Editor antes de publicar a versão atualizada.
create table if not exists public.ausencias_diarias (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  data_ausencia date not null default current_date,
  funcionario text not null,
  matricula text not null,
  funcao text not null,
  observacao text
);
alter table public.ausencias_diarias enable row level security;
drop policy if exists "authenticated select" on public.ausencias_diarias;
drop policy if exists "authenticated insert" on public.ausencias_diarias;
drop policy if exists "authenticated update" on public.ausencias_diarias;
drop policy if exists "authenticated delete" on public.ausencias_diarias;
create policy "authenticated select" on public.ausencias_diarias for select to authenticated using (true);
create policy "authenticated insert" on public.ausencias_diarias for insert to authenticated with check (true);
create policy "authenticated update" on public.ausencias_diarias for update to authenticated using (true) with check (true);
create policy "authenticated delete" on public.ausencias_diarias for delete to authenticated using (true);
grant select, insert, update, delete on public.ausencias_diarias to authenticated;
notify pgrst, 'reload schema';
