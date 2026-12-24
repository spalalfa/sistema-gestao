-- Execute no Supabase SQL Editor antes de publicar esta atualização.
-- Migração aditiva: preserva os registros já cadastrados.

alter table public.fornecedores add column if not exists nome_fantasia text;
alter table public.fornecedores add column if not exists complemento text;
alter table public.fornecedores add column if not exists celular text;
alter table public.fornecedores add column if not exists contato text;
alter table public.fornecedores add column if not exists observacao text;
update public.fornecedores set celular = cel where celular is null and cel is not null;

alter table public.ajustes_pontos_abono add column if not exists motivo text;
update public.ajustes_pontos_abono set motivo = sistema where motivo is null and sistema is not null;

-- Pedido permanece ABERTO até o usuário concluir o fechamento.
create table if not exists public.pedidos_compra (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  updated_at timestamptz,
  status text not null default 'ABERTO' check (status in ('ABERTO','FECHADO')),
  fornecedor_id uuid references public.fornecedores(id) on delete set null,
  fornecedor text not null,
  nome_fantasia text,
  cnpj text,
  data_pedido date not null default current_date,
  numero_pedido text,
  itens jsonb not null default '[]'::jsonb,
  valor_total numeric(14,2) not null default 0,
  data_compra date,
  nota_fiscal text,
  tipo_pagamento text,
  data_vencimento date,
  ordem_pagamento text,
  data_op date,
  usuario_cadastro text,
  observacao text
);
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
