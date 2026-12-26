-- ALTERAÇÕES SOLICITADAS - COMPRAS E PORTAL DO MOTORISTA
-- Execute no Supabase SQL Editor antes de publicar os arquivos atualizados.
-- Migração aditiva: preserva os registros existentes.

-- Novos campos do módulo Compras.
alter table public.pedidos_compra add column if not exists tipo_verba text;
alter table public.pedidos_compra add column if not exists verba_utilizada numeric(14,2);
alter table public.pedidos_compra add column if not exists numero_medicao text;

-- Garante no banco que cada motorista tenha no máximo uma viagem sem retorno.
-- Se houver viagens em aberto duplicadas, regularize-as antes de executar esta migração.
do $$
declare v_duplicados text;
begin
  select string_agg(motorista || ' (' || quantidade || ' viagens)', ', ')
    into v_duplicados
  from (
    select motorista, count(*) as quantidade
    from public.frota_viagens
    where km_retorno is null
    group by motorista_id, motorista
    having count(*) > 1
  ) d;
  if v_duplicados is not null then
    raise exception 'Existem motoristas com mais de uma viagem em aberto: %. Regularize os retornos antes de executar novamente.', v_duplicados;
  end if;
end $$;

create unique index if not exists uq_frota_viagens_uma_aberta_por_motorista
  on public.frota_viagens (motorista_id)
  where km_retorno is null;

notify pgrst, 'reload schema';
