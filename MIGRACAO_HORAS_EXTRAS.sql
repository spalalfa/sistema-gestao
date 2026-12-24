-- Módulo Horas Extras: executar no SQL Editor do Supabase.
create table if not exists public.funcoes_salarios (
  id uuid primary key default gen_random_uuid(),
  funcao text not null unique,
  salario numeric(12,2) not null check (salario > 0),
  jornada_mensal_horas integer not null default 220 check (jornada_mensal_horas > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.horas_extras (
  id uuid primary key default gen_random_uuid(),
  matricula text not null,
  funcionario text not null,
  funcao text,
  data_extra date not null,
  entrada time not null,
  saida_almoco time not null,
  entrada_almoco time not null,
  saida time not null,
  total_minutos integer not null check (total_minutos > 0),
  total_horas text not null,
  adicional_percentual integer not null check (adicional_percentual in (50,100)),
  salario_base numeric(12,2) not null default 0,
  jornada_mensal_horas integer not null default 220,
  valor_hora_extra numeric(12,4) not null default 0,
  valor_total numeric(12,2) not null default 0,
  observacao text,
  created_at timestamptz not null default now()
);

alter table public.funcoes_salarios enable row level security;
alter table public.horas_extras enable row level security;

drop policy if exists funcoes_salarios_select_authenticated on public.funcoes_salarios;
create policy funcoes_salarios_select_authenticated on public.funcoes_salarios for select to authenticated using (true);
drop policy if exists funcoes_salarios_insert_authenticated on public.funcoes_salarios;
create policy funcoes_salarios_insert_authenticated on public.funcoes_salarios for insert to authenticated with check (true);
drop policy if exists funcoes_salarios_update_authenticated on public.funcoes_salarios;
create policy funcoes_salarios_update_authenticated on public.funcoes_salarios for update to authenticated using (true) with check (true);
drop policy if exists funcoes_salarios_delete_authenticated on public.funcoes_salarios;
create policy funcoes_salarios_delete_authenticated on public.funcoes_salarios for delete to authenticated using (true);

drop policy if exists horas_extras_select_authenticated on public.horas_extras;
create policy horas_extras_select_authenticated on public.horas_extras for select to authenticated using (true);
drop policy if exists horas_extras_insert_authenticated on public.horas_extras;
create policy horas_extras_insert_authenticated on public.horas_extras for insert to authenticated with check (true);
drop policy if exists horas_extras_update_authenticated on public.horas_extras;
create policy horas_extras_update_authenticated on public.horas_extras for update to authenticated using (true) with check (true);
drop policy if exists horas_extras_delete_authenticated on public.horas_extras;
create policy horas_extras_delete_authenticated on public.horas_extras for delete to authenticated using (true);

-- Permite lançamento aos sábados sem intervalo de almoço.
alter table public.horas_extras
  alter column saida_almoco drop not null,
  alter column entrada_almoco drop not null;
