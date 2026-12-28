-- Execute no Supabase SQL Editor antes de publicar a versão atualizada.
-- Migração aditiva: não apaga nem altera lançamentos antigos.

-- Dados bancários dos fornecedores.
alter table public.fornecedores add column if not exists banco text;
alter table public.fornecedores add column if not exists agencia text;
alter table public.fornecedores add column if not exists conta text;
alter table public.fornecedores add column if not exists tipo_conta text;
alter table public.fornecedores add column if not exists chave_pix text;

-- Mão de obra da manutenção de máquinas/equipamentos.
alter table public.equipamentos_manutencoes add column if not exists mao_de_obra numeric(14,2);

-- Informações adicionais do catálogo de produtos.
alter table public.produtos_compra add column if not exists fabricante text;
alter table public.produtos_compra add column if not exists tipo text;
alter table public.produtos_compra add column if not exists embalagem text;
alter table public.produtos_compra add column if not exists qtde_por_embalagem numeric(14,3);

-- Cadastro atual de verbas. Os valores anteriores ficam preservados no histórico.
create table if not exists public.verbas (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  updated_at timestamptz,
  verba text not null,
  numero_medicao text not null,
  valor numeric(14,2) not null default 0,
  observacao text
);
create table if not exists public.historico_verbas (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  verba_id uuid references public.verbas(id) on delete set null,
  verba text not null,
  numero_medicao text,
  valor_anterior numeric(14,2) not null,
  valor_novo numeric(14,2) not null,
  aumento numeric(14,2) not null,
  vigencia_inicio date not null,
  observacao text
);
create index if not exists idx_historico_verbas_vigencia on public.historico_verbas(verba_id, vigencia_inicio desc);

-- Histórico de reajustes salariais por função. Cada hora extra já lançada mantém
-- seu salário_base/valor_hora_extra/valor_total originais, sem recálculo retroativo.
create table if not exists public.historico_salarios_funcao (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  funcao text not null,
  salario_anterior numeric(14,2) not null,
  salario_novo numeric(14,2) not null,
  aumento numeric(14,2) not null,
  vigencia_inicio date not null
);
create index if not exists idx_historico_salarios_funcao_vigencia on public.historico_salarios_funcao(funcao, vigencia_inicio desc);

-- Acesso aos novos cadastros para usuários autenticados, seguindo o padrão do sistema.
do $$ declare t text; begin
  foreach t in array array['verbas','historico_verbas','historico_salarios_funcao'] loop
    execute format('alter table public.%I enable row level security',t);
    execute format('drop policy if exists %I on public.%I',t||'_select_authenticated',t);
    execute format('drop policy if exists %I on public.%I',t||'_insert_authenticated',t);
    execute format('drop policy if exists %I on public.%I',t||'_update_authenticated',t);
    execute format('drop policy if exists %I on public.%I',t||'_delete_authenticated',t);
    execute format('create policy %I on public.%I for select to authenticated using (true)',t||'_select_authenticated',t);
    execute format('create policy %I on public.%I for insert to authenticated with check (true)',t||'_insert_authenticated',t);
    execute format('create policy %I on public.%I for update to authenticated using (true) with check (true)',t||'_update_authenticated',t);
    execute format('create policy %I on public.%I for delete to authenticated using (true)',t||'_delete_authenticated',t);
    execute format('grant select,insert,update,delete on public.%I to authenticated',t);
  end loop;
end $$;

notify pgrst, 'reload schema';
