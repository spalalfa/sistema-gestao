-- Cria armazenamento separado para os orçamentos de Equipamentos.
-- A estrutura é equivalente à de pedidos_compra e não altera os pedidos existentes.
create table if not exists public.orcamentos_equipamentos (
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
 tipo_verba text,
 verba_utilizada text,
 numero_medicao text,
 observacao text
);
create index if not exists idx_orcamentos_equipamentos_status_data
 on public.orcamentos_equipamentos(status,data_pedido desc);
create index if not exists idx_orcamentos_equipamentos_fornecedor
 on public.orcamentos_equipamentos(fornecedor_id);
alter table public.orcamentos_equipamentos enable row level security;
drop policy if exists orcamentos_equipamentos_select_authenticated on public.orcamentos_equipamentos;
drop policy if exists orcamentos_equipamentos_insert_authenticated on public.orcamentos_equipamentos;
drop policy if exists orcamentos_equipamentos_update_authenticated on public.orcamentos_equipamentos;
drop policy if exists orcamentos_equipamentos_delete_authenticated on public.orcamentos_equipamentos;
create policy orcamentos_equipamentos_select_authenticated on public.orcamentos_equipamentos for select to authenticated using (true);
create policy orcamentos_equipamentos_insert_authenticated on public.orcamentos_equipamentos for insert to authenticated with check (true);
create policy orcamentos_equipamentos_update_authenticated on public.orcamentos_equipamentos for update to authenticated using (true) with check (true);
create policy orcamentos_equipamentos_delete_authenticated on public.orcamentos_equipamentos for delete to authenticated using (true);
grant select,insert,update,delete on public.orcamentos_equipamentos to authenticated;
notify pgrst, 'reload schema';
