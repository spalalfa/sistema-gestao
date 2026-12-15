-- Execute este arquivo no SQL Editor do Supabase após atualizar os arquivos do sistema.
-- Classificação de funcionários: RH ou SUPERVISÃO. Registros existentes passam a RH.
alter table public.funcionarios add column if not exists classificacao_rh text default 'RH';
update public.funcionarios set classificacao_rh = 'RH' where classificacao_rh is null or btrim(classificacao_rh) = '';

-- Campos adicionais solicitados.
alter table public.lancamentos_disciplinares add column if not exists descricao_motivo text;
alter table public.frota_abastecimentos add column if not exists tipo_pgto text;
