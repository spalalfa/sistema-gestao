-- Execute no Supabase SQL Editor antes de publicar o módulo Compras.
-- A migração é aditiva e pode ser executada mais de uma vez.
create table if not exists public.pedidos_compra (
 id uuid primary key default gen_random_uuid(),
 created_at timestamptz not null default now(),
 updated_at timestamptz,
 status text not null default 'ABERTO' check (status in ('ABERTO','FECHADO')),
 fornecedor_id uuid references public.fornecedores(id) on delete set null,
 fornecedor text not null, nome_fantasia text, cnpj text,
 data_pedido date not null default current_date, numero_pedido text,
 itens jsonb not null default '[]'::jsonb, valor_total numeric(14,2) not null default 0,
 data_compra date, nota_fiscal text, tipo_pagamento text, data_vencimento date,
 ordem_pagamento text, data_op date, usuario_cadastro text, observacao text
);
alter table public.pedidos_compra add column if not exists updated_at timestamptz;
alter table public.pedidos_compra add column if not exists status text not null default 'ABERTO';
alter table public.pedidos_compra add column if not exists fornecedor_id uuid references public.fornecedores(id) on delete set null;
alter table public.pedidos_compra add column if not exists fornecedor text;
alter table public.pedidos_compra add column if not exists nome_fantasia text;
alter table public.pedidos_compra add column if not exists cnpj text;
alter table public.pedidos_compra add column if not exists data_pedido date not null default current_date;
alter table public.pedidos_compra add column if not exists numero_pedido text;
alter table public.pedidos_compra add column if not exists itens jsonb not null default '[]'::jsonb;
alter table public.pedidos_compra add column if not exists valor_total numeric(14,2) not null default 0;
alter table public.pedidos_compra add column if not exists data_compra date;
alter table public.pedidos_compra add column if not exists nota_fiscal text;
alter table public.pedidos_compra add column if not exists tipo_pagamento text;
alter table public.pedidos_compra add column if not exists data_vencimento date;
alter table public.pedidos_compra add column if not exists ordem_pagamento text;
alter table public.pedidos_compra add column if not exists data_op date;
alter table public.pedidos_compra add column if not exists usuario_cadastro text;
alter table public.pedidos_compra add column if not exists observacao text;
create index if not exists idx_pedidos_compra_status_data on public.pedidos_compra(status,data_pedido desc);
create index if not exists idx_pedidos_compra_fornecedor on public.pedidos_compra(fornecedor_id);
alter table public.pedidos_compra enable row level security;
drop policy if exists pedidos_compra_select_authenticated on public.pedidos_compra;
drop policy if exists pedidos_compra_insert_authenticated on public.pedidos_compra;
drop policy if exists pedidos_compra_update_authenticated on public.pedidos_compra;
drop policy if exists pedidos_compra_delete_authenticated on public.pedidos_compra;
create policy pedidos_compra_select_authenticated on public.pedidos_compra for select to authenticated using (true);
create policy pedidos_compra_insert_authenticated on public.pedidos_compra for insert to authenticated with check (true);
create policy pedidos_compra_update_authenticated on public.pedidos_compra for update to authenticated using (true) with check (true);
create policy pedidos_compra_delete_authenticated on public.pedidos_compra for delete to authenticated using (true);
grant select,insert,update,delete on public.pedidos_compra to authenticated;
notify pgrst, 'reload schema';
