-- GRUPO AQUINO | Complemento Demissões e Abastecimento
-- Execute no Supabase > SQL Editor uma única vez (script idempotente).

alter table public.desligamentos
  add column if not exists tempo_servico text,
  add column if not exists data_ultimo_dia_trabalho date;

alter table public.frota_abastecimentos
  add column if not exists propriedade text;

notify pgrst, 'reload schema';
