-- Adiciona a classificação manual da ordem de saída nas férias.
-- Execute no SQL Editor do Supabase antes de cadastrar/editar férias com essa classificação.
ALTER TABLE public.lancamentos_ferias
ADD COLUMN IF NOT EXISTS ordem_saida integer;

COMMENT ON COLUMN public.lancamentos_ferias.ordem_saida IS
'Prioridade/ordem de saída para programação das férias; menor número sai primeiro.';
