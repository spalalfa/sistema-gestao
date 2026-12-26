-- Ajusta a verba utilizada para aceitar identificadores textuais e códigos alfanuméricos.
alter table public.pedidos_compra alter column verba_utilizada type text using verba_utilizada::text;

-- Catálogo de produtos utilizado pelos pedidos de compra
create table if not exists public.produtos_compra (
 id uuid primary key default gen_random_uuid(),
 codigo text,
 nome text not null,
 categoria text,
 unidade text not null default 'UN',
 valor_referencia numeric(14,2),
 descricao text,
 ativo boolean not null default true,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create index if not exists idx_produtos_compra_nome on public.produtos_compra(nome);
create index if not exists idx_produtos_compra_codigo on public.produtos_compra(codigo);
alter table public.produtos_compra enable row level security;
drop policy if exists produtos_compra_select_authenticated on public.produtos_compra;
drop policy if exists produtos_compra_insert_authenticated on public.produtos_compra;
drop policy if exists produtos_compra_update_authenticated on public.produtos_compra;
drop policy if exists produtos_compra_delete_authenticated on public.produtos_compra;
create policy produtos_compra_select_authenticated on public.produtos_compra for select to authenticated using (true);
create policy produtos_compra_insert_authenticated on public.produtos_compra for insert to authenticated with check (true);
create policy produtos_compra_update_authenticated on public.produtos_compra for update to authenticated using (true) with check (true);
create policy produtos_compra_delete_authenticated on public.produtos_compra for delete to authenticated using (true);
grant select,insert,update,delete on public.produtos_compra to authenticated;
notify pgrst, 'reload schema';
