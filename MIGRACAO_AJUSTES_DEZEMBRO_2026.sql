-- Campos complementares do cadastro de veículos da frota.
ALTER TABLE public.frota
  ADD COLUMN IF NOT EXISTS proprietario text,
  ADD COLUMN IF NOT EXISTS cnpj_cpf_proprietario text,
  ADD COLUMN IF NOT EXISTS data_compra date,
  ADD COLUMN IF NOT EXISTS fornecedor text,
  ADD COLUMN IF NOT EXISTS cnpj_cpf_fornecedor text,
  ADD COLUMN IF NOT EXISTS nf_cupom text,
  ADD COLUMN IF NOT EXISTS valor_compra numeric(14,2);

-- Mantém o preço por litro com precisão de três casas decimais.
ALTER TABLE public.frota_abastecimentos
  ALTER COLUMN preco_litro TYPE numeric(14,3)
  USING preco_litro::numeric;
