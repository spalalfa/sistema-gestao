-- Classificação funcional adicional dos funcionários
-- Execute no SQL Editor do Supabase antes de cadastrar RH/Supervisão.
alter table public.funcionarios
  add column if not exists rh boolean not null default false,
  add column if not exists supervisao boolean not null default false;
