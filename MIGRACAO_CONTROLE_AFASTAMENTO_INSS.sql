-- Execute no SQL Editor do Supabase antes de usar os novos campos de afastamento.
ALTER TABLE public.lancamentos_medicos
  ADD COLUMN IF NOT EXISTS continua_afastamento text,
  ADD COLUMN IF NOT EXISTS data_retorno_real date;

COMMENT ON COLUMN public.lancamentos_medicos.continua_afastamento IS
  'SIM quando o funcionário permanece afastado após a previsão inicial de retorno; NÃO quando não continua.';
COMMENT ON COLUMN public.lancamentos_medicos.data_retorno_real IS
  'Data efetiva em que o funcionário retornou ao trabalho.';
