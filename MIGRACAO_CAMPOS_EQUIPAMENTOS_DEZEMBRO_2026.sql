-- Migração dos novos campos de cadastro de equipamentos.
-- Mantém as colunas antigas para preservar dados já cadastrados.
alter table public.equipamentos
  add column if not exists marca text,
  add column if not exists especie_tipo text,
  add column if not exists modelo text,
  add column if not exists cor text,
  add column if not exists tipo_combustivel text,
  add column if not exists numero_serie text,
  add column if not exists data_compra date,
  add column if not exists fornecedor text,
  add column if not exists cnpj_cpf_fornecedor text,
  add column if not exists nf_cupom text,
  add column if not exists valor_compra numeric(14,2),
  add column if not exists data_recebimento date,
  add column if not exists devolucao date;

-- Migra informações existentes para os novos campos quando aplicável.
update public.equipamentos
set marca = coalesce(nullif(marca,''), nullif(marca_modelo,'')),
    data_recebimento = coalesce(data_recebimento, data_aquisicao)
where marca is null or data_recebimento is null;
