-- Migração das alterações solicitadas em Verbas e Despesas de Compra
-- Execute no SQL Editor do Supabase antes de publicar o novo app.js.

ALTER TABLE public.verbas
  ADD COLUMN IF NOT EXISTS descricao text;

ALTER TABLE public.despesas_compra
  ADD COLUMN IF NOT EXISTS valor numeric(14,2),
  ADD COLUMN IF NOT EXISTS parcelas integer,
  ADD COLUMN IF NOT EXISTS tipo_verba text;

-- Campos já existentes em pedidos_compra são preservados.
-- Não há alteração destrutiva de dados.
