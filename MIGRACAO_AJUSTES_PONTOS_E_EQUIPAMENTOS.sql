-- Execute no SQL Editor do Supabase antes de utilizar os novos campos e a nova aba.

-- Campos adicionais no cadastro de equipamentos.
ALTER TABLE public.equipamentos
  ADD COLUMN IF NOT EXISTS data_inclusao date,
  ADD COLUMN IF NOT EXISTS propriedade text,
  ADD COLUMN IF NOT EXISTS proprietario text,
  ADD COLUMN IF NOT EXISTS cnpj_cpf_proprietario text;

-- Ajustes de pontos e abono vinculados ao cadastro do funcionário.
CREATE TABLE IF NOT EXISTS public.ajustes_pontos_abono (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  data_inclusao date NOT NULL DEFAULT CURRENT_DATE,
  funcionario text NOT NULL,
  matricula text NOT NULL,
  funcao text,
  data_admissao date,
  tempo_servico text,
  sistema text,
  data_ajuste date,
  entrada time,
  saida_intervalo time,
  entrada_intervalo time,
  saida time,
  abono text,
  observacao text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz
);

ALTER TABLE public.ajustes_pontos_abono ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS ga_select ON public.ajustes_pontos_abono;
DROP POLICY IF EXISTS ga_insert ON public.ajustes_pontos_abono;
DROP POLICY IF EXISTS ga_update ON public.ajustes_pontos_abono;
DROP POLICY IF EXISTS ga_delete ON public.ajustes_pontos_abono;
CREATE POLICY ga_select ON public.ajustes_pontos_abono
  FOR SELECT TO authenticated USING (public.acesso_ativo());
CREATE POLICY ga_insert ON public.ajustes_pontos_abono
  FOR INSERT TO authenticated WITH CHECK (public.meu_papel() IN ('operador','admin'));
CREATE POLICY ga_update ON public.ajustes_pontos_abono
  FOR UPDATE TO authenticated USING (public.meu_papel() IN ('operador','admin'))
  WITH CHECK (public.meu_papel() IN ('operador','admin'));
CREATE POLICY ga_delete ON public.ajustes_pontos_abono
  FOR DELETE TO authenticated USING (public.meu_papel()='admin');

NOTIFY pgrst, 'reload schema';
