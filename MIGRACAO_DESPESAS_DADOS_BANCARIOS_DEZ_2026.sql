-- Execute no Supabase SQL Editor antes de publicar a atualização.
-- Migração aditiva: não remove nem altera os dados existentes.

-- Dados bancários dos fornecedores
alter table public.fornecedores add column if not exists banco text;
alter table public.fornecedores add column if not exists agencia text;
alter table public.fornecedores add column if not exists conta text;
alter table public.fornecedores add column if not exists tipo_conta text;
alter table public.fornecedores add column if not exists chave_pix text;

-- Garante que os campos utilizados pelo formulário de pedido existam.
alter table public.pedidos_compra add column if not exists verba_utilizada text;
alter table public.pedidos_compra alter column verba_utilizada type text using verba_utilizada::text;
alter table public.pedidos_compra add column if not exists numero_medicao text;
alter table public.pedidos_compra add column if not exists usuario_cadastro text;

-- Despesas vinculadas ao módulo Compras
create table if not exists public.despesas_compra (
 id uuid primary key default gen_random_uuid(),
 created_at timestamptz not null default now(),
 updated_at timestamptz,
 data_inclusao date not null default current_date,
 fornecedor_id uuid references public.fornecedores(id) on delete set null,
 fornecedor text not null,
 nf_cupom text,
 tipo_pagamento text,
 data_vencimento date,
 verba_utilizada text,
 numero_medicao text,
 ordem_pagamento text,
 data_op date,
 usuario_cadastro text,
 observacao text
);

create index if not exists idx_despesas_compra_vencimento
 on public.despesas_compra(data_vencimento);
create index if not exists idx_despesas_compra_fornecedor
 on public.despesas_compra(fornecedor_id);

alter table public.despesas_compra enable row level security;
drop policy if exists despesas_compra_select_authenticated on public.despesas_compra;
drop policy if exists despesas_compra_insert_authenticated on public.despesas_compra;
drop policy if exists despesas_compra_update_authenticated on public.despesas_compra;
drop policy if exists despesas_compra_delete_authenticated on public.despesas_compra;
create policy despesas_compra_select_authenticated on public.despesas_compra
 for select to authenticated using (true);
create policy despesas_compra_insert_authenticated on public.despesas_compra
 for insert to authenticated with check (true);
create policy despesas_compra_update_authenticated on public.despesas_compra
 for update to authenticated using (true) with check (true);
create policy despesas_compra_delete_authenticated on public.despesas_compra
 for delete to authenticated using (true);

grant select,insert,update,delete on public.despesas_compra to authenticated;
notify pgrst, 'reload schema';
