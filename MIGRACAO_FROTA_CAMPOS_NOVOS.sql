-- Novos campos do cadastro da frota e filtro de máquinas no portal do motorista.
ALTER TABLE public.frota ADD COLUMN IF NOT EXISTS renavan text;
ALTER TABLE public.frota ADD COLUMN IF NOT EXISTS veiculo text;
ALTER TABLE public.frota ADD COLUMN IF NOT EXISTS chassi text;
ALTER TABLE public.frota ADD COLUMN IF NOT EXISTS ano_modelo integer;
ALTER TABLE public.frota ADD COLUMN IF NOT EXISTS cor_predominante text;
ALTER TABLE public.frota ADD COLUMN IF NOT EXISTS combustivel text;
ALTER TABLE public.frota ADD COLUMN IF NOT EXISTS data_devolucao date;
ALTER TABLE public.frota ADD COLUMN IF NOT EXISTS km_devolucao numeric;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='frota' AND column_name='validade_documento')
     AND NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='frota' AND column_name='data_entrada') THEN
    ALTER TABLE public.frota RENAME COLUMN validade_documento TO data_entrada;
  ELSE
    ALTER TABLE public.frota ADD COLUMN IF NOT EXISTS data_entrada date;
  END IF;
END $$;

-- Atualiza a lista do portal para exibir somente registros classificados como MÁQUINAS.
CREATE OR REPLACE FUNCTION public.motorista_listar_equipamentos(p_token text)
RETURNS TABLE(nome text) LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,extensions AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.motoristas_sessoes s
    JOIN public.motoristas_credenciais c ON c.funcionario_id=s.funcionario_id
    JOIN public.funcionarios f ON f.id=s.funcionario_id
    WHERE s.token_hash=encode(digest(coalesce(p_token,''),'sha256'),'hex')
      AND s.expira_em>now() AND c.ativo=true AND c.trocar_senha=false
      AND upper(coalesce(f.situacao,'ATIVO'))='ATIVO'
  ) THEN
    RAISE EXCEPTION 'Sessão expirada ou sem autorização para o portal.' USING ERRCODE='28000';
  END IF;
  RETURN QUERY
    SELECT e.nome FROM public.equipamentos e
    WHERE upper(coalesce(e.situacao,'ATIVO'))='ATIVO'
      AND upper(trim(coalesce(e.categoria,'')))='MÁQUINAS'
    ORDER BY e.nome;
END; $$;

REVOKE ALL ON FUNCTION public.motorista_listar_equipamentos(text) FROM public;
GRANT EXECUTE ON FUNCTION public.motorista_listar_equipamentos(text) TO anon,authenticated;
