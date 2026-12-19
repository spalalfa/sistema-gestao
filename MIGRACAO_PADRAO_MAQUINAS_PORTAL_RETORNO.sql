-- GRUPO AQUINO | PADRONIZAÇÃO DO CADASTRO DE EQUIPAMENTOS E PORTAL DO MOTORISTA
-- Execute no Supabase > SQL Editor. Não apaga os equipamentos nem os lançamentos existentes.

-- 1) Todos os cadastros de equipamentos passam a pertencer à categoria fixa MÁQUINAS.
ALTER TABLE public.equipamentos
  ADD COLUMN IF NOT EXISTS categoria text;

UPDATE public.equipamentos
SET categoria = 'MÁQUINAS'
WHERE categoria IS DISTINCT FROM 'MÁQUINAS';

-- 2) O Portal não escolhe uma máquina individual: o campo é fixo como MÁQUINAS.
-- A validação confirma que há pelo menos um equipamento ativo cadastrado nessa categoria.
CREATE OR REPLACE FUNCTION public.motorista_lancar_abastecimento_equipamento(
  p_token text,
  p_equipamento text,
  p_nota text,
  p_valor numeric,
  p_data date,
  p_hora time
) RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path=public,extensions
AS $$
DECLARE
  v_funcionario uuid;
  v_nome text;
  v_id uuid;
BEGIN
  SELECT f.id, f.nome INTO v_funcionario, v_nome
  FROM public.motoristas_sessoes s
  JOIN public.funcionarios f ON f.id=s.funcionario_id
  JOIN public.motoristas_credenciais c ON c.funcionario_id=f.id
  WHERE s.token_hash=encode(digest(coalesce(p_token,''),'sha256'),'hex')
    AND s.expira_em>now()
    AND c.ativo=true
    AND c.trocar_senha=false
    AND upper(coalesce(f.situacao,'ATIVO'))='ATIVO';

  IF v_funcionario IS NULL THEN
    RAISE EXCEPTION 'Sessão expirada ou sem autorização para o portal.' USING ERRCODE='28000';
  END IF;

  IF upper(trim(coalesce(p_equipamento,''))) <> 'MÁQUINAS'
     OR nullif(trim(p_nota),'') IS NULL
     OR p_valor IS NULL OR p_valor<=0
     OR p_data IS NULL OR p_hora IS NULL THEN
    RAISE EXCEPTION 'Informe a categoria MÁQUINAS, número da nota, valor, data e hora.';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.equipamentos e
    WHERE upper(trim(coalesce(e.categoria,'')))='MÁQUINAS'
      AND upper(coalesce(e.situacao,'ATIVO'))='ATIVO'
  ) THEN
    RAISE EXCEPTION 'Não há máquinas ativas cadastradas.';
  END IF;

  INSERT INTO public.equipamentos_abastecimentos(
    data_inclusao, nota, data_abastecimento, valor, atendente,
    equipamento, operador, status, valor_total, observacao,
    motorista_id, hora_lancamento_motorista
  ) VALUES (
    p_data::text, trim(p_nota), p_data::text, round(p_valor,2)::text,
    'PORTAL DO MOTORISTA', 'MÁQUINAS', v_nome, 'PENDENTE',
    round(p_valor,2)::text,
    'Nota lançada pelo funcionário em '||to_char(p_data,'DD/MM/YYYY')||' às '||to_char(p_hora,'HH24:MI'),
    v_funcionario, to_char(p_hora,'HH24:MI')
  ) RETURNING id INTO v_id;

  RETURN v_id;
END;
$$;

REVOKE ALL ON FUNCTION public.motorista_lancar_abastecimento_equipamento(text,text,text,numeric,date,time) FROM public;
GRANT EXECUTE ON FUNCTION public.motorista_lancar_abastecimento_equipamento(text,text,text,numeric,date,time) TO anon,authenticated;
