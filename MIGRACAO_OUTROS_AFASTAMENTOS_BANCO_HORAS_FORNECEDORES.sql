-- MIGRAÇÃO: OUTROS AFASTAMENTOS, BANCO DE HORAS E FORNECEDORES
-- Execute no Supabase > SQL Editor antes de publicar esta versão.
-- A migração é aditiva: não remove nem altera registros existentes.

create extension if not exists pgcrypto;

create table if not exists public.outros_afastamentos (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  updated_at timestamptz,
  data_inclusao date not null default current_date,
  funcionario text not null,
  matricula text not null,
  funcao text,
  data_admissao date,
  tempo_servico text,
  sistema text,
  data_afastamento date,
  data_desligamento_retorno date,
  observacao text
);

create index if not exists idx_outros_afastamentos_matricula_data
  on public.outros_afastamentos (matricula, data_afastamento desc);

create table if not exists public.banco_horas (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  updated_at timestamptz,
  data_inclusao date not null default current_date,
  funcionario text not null,
  matricula text not null,
  funcao text,
  data_admissao date,
  tempo_servico text,
  saldo_horas text,
  data_abonada date,
  horas_feitas text,
  horas_atualizada text,
  observacao text
);

create index if not exists idx_banco_horas_matricula_data
  on public.banco_horas (matricula, data_inclusao desc);

create table if not exists public.fornecedores (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  updated_at timestamptz,
  fornecedor text not null,
  cep text,
  endereco text,
  numero text,
  bairro text,
  cidade text,
  uf text,
  fone text,
  cel text,
  email text,
  cnpj text,
  ie text
);

create index if not exists idx_fornecedores_nome
  on public.fornecedores (fornecedor);

do $$
declare t text;
begin
  foreach t in array array['outros_afastamentos','banco_horas','fornecedores'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists %I on public.%I', t || '_select_authenticated', t);
    execute format('drop policy if exists %I on public.%I', t || '_insert_authenticated', t);
    execute format('drop policy if exists %I on public.%I', t || '_update_authenticated', t);
    execute format('drop policy if exists %I on public.%I', t || '_delete_authenticated', t);
    execute format('create policy %I on public.%I for select to authenticated using (true)', t || '_select_authenticated', t);
    execute format('create policy %I on public.%I for insert to authenticated with check (true)', t || '_insert_authenticated', t);
    execute format('create policy %I on public.%I for update to authenticated using (true) with check (true)', t || '_update_authenticated', t);
    execute format('create policy %I on public.%I for delete to authenticated using (true)', t || '_delete_authenticated', t);
    execute format('grant select, insert, update, delete on public.%I to authenticated', t);
  end loop;
end $$;

notify pgrst, 'reload schema';

-- Campos adicionais solicitados para os lançamentos do banco de horas.
alter table public.banco_horas
  add column if not exists saida text,
  add column if not exists motivo text;
