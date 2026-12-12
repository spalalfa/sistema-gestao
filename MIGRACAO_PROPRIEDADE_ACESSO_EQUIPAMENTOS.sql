-- GRUPO AQUINO | PROPRIEDADE DOS VEÍCULOS, ACESSO DE FUNCIONÁRIOS E ABASTECIMENTO DE MÁQUINAS
-- Execute após MIGRACAO_PORTAL_MOTORISTAS.sql. Não apaga dados existentes.

-- 1) Classificação da frota e autorização do funcionário ao Portal.
alter table public.frota add column if not exists propriedade text not null default 'PRÓPRIO';
alter table public.funcionarios add column if not exists acesso_portal_frota text not null default 'NÃO';

-- Libera automaticamente credenciais para motoristas e funcionários explicitamente autorizados.
insert into public.motoristas_credenciais(funcionario_id, cpf, senha_hash, trocar_senha, ativo)
select f.id,
       regexp_replace(coalesce(f.cpf,''), '\D', '', 'g'),
       crypt(left(regexp_replace(coalesce(f.cpf,''), '\D', '', 'g'), 4), gen_salt('bf')),
       true, true
from public.funcionarios f
where upper(coalesce(f.situacao,'ATIVO'))='ATIVO'
  and (upper(coalesce(f.funcao,'')) like '%MOTORISTA%' or upper(coalesce(f.acesso_portal_frota,'NÃO'))='SIM')
  and length(regexp_replace(coalesce(f.cpf,''), '\D', '', 'g'))=11
on conflict (funcionario_id) do update set ativo=true, cpf=excluded.cpf;

create or replace function public.sincronizar_acesso_portal_frota()
returns trigger language plpgsql security definer set search_path=public,extensions as $$
declare v_cpf text;
begin
  v_cpf := regexp_replace(coalesce(new.cpf,''), '\D', '', 'g');
  if upper(coalesce(new.situacao,'ATIVO'))='ATIVO'
     and (upper(coalesce(new.funcao,'')) like '%MOTORISTA%' or upper(coalesce(new.acesso_portal_frota,'NÃO'))='SIM')
     and length(v_cpf)=11 then
    insert into public.motoristas_credenciais(funcionario_id,cpf,senha_hash,trocar_senha,ativo)
    values(new.id,v_cpf,crypt(left(v_cpf,4),gen_salt('bf')),true,true)
    on conflict(funcionario_id) do update set cpf=excluded.cpf,ativo=true;
  else
    update public.motoristas_credenciais set ativo=false where funcionario_id=new.id;
  end if;
  return new;
end; $$;

drop trigger if exists trg_sincronizar_acesso_portal_frota on public.funcionarios;
create trigger trg_sincronizar_acesso_portal_frota
after insert or update of cpf,funcao,situacao,acesso_portal_frota on public.funcionarios
for each row execute function public.sincronizar_acesso_portal_frota();

-- 2) Lançamentos de abastecimento de máquinas enviados pelo Portal.
alter table public.equipamentos_abastecimentos add column if not exists motorista_id uuid references public.funcionarios(id);
alter table public.equipamentos_abastecimentos add column if not exists hora_lancamento_motorista text;

create or replace function public.motorista_listar_equipamentos(p_token text)
returns table(nome text) language plpgsql security definer set search_path=public,extensions as $$
begin
  if not exists(
    select 1 from public.motoristas_sessoes s
    join public.motoristas_credenciais c on c.funcionario_id=s.funcionario_id
    join public.funcionarios f on f.id=s.funcionario_id
    where s.token_hash=encode(digest(coalesce(p_token,''),'sha256'),'hex')
      and s.expira_em>now() and c.ativo=true and c.trocar_senha=false
      and upper(coalesce(f.situacao,'ATIVO'))='ATIVO'
  ) then raise exception 'Sessão expirada ou sem autorização para o portal.' using errcode='28000'; end if;
  return query select e.nome from public.equipamentos e
    where upper(coalesce(e.situacao,'ATIVO'))='ATIVO' order by e.nome;
end; $$;

create or replace function public.motorista_lancar_abastecimento_equipamento(
  p_token text, p_equipamento text, p_nota text, p_valor numeric, p_data date, p_hora time
) returns uuid language plpgsql security definer set search_path=public,extensions as $$
declare v_funcionario uuid; v_nome text; v_id uuid;
begin
  select f.id,f.nome into v_funcionario,v_nome
  from public.motoristas_sessoes s
  join public.funcionarios f on f.id=s.funcionario_id
  join public.motoristas_credenciais c on c.funcionario_id=f.id
  where s.token_hash=encode(digest(coalesce(p_token,''),'sha256'),'hex')
    and s.expira_em>now() and c.ativo=true and c.trocar_senha=false
    and upper(coalesce(f.situacao,'ATIVO'))='ATIVO';
  if v_funcionario is null then raise exception 'Sessão expirada ou sem autorização para o portal.' using errcode='28000'; end if;
  if nullif(trim(p_equipamento),'') is null or nullif(trim(p_nota),'') is null
     or p_valor is null or p_valor<=0 or p_data is null or p_hora is null then
    raise exception 'Informe equipamento, número da nota, valor, data e hora.';
  end if;
  if not exists(select 1 from public.equipamentos e where upper(e.nome)=upper(trim(p_equipamento)) and upper(coalesce(e.situacao,'ATIVO'))='ATIVO') then
    raise exception 'Equipamento não encontrado ou inativo.';
  end if;
  insert into public.equipamentos_abastecimentos(
    data_inclusao,nota,data_abastecimento,valor,atendente,equipamento,operador,status,valor_total,observacao,motorista_id,hora_lancamento_motorista
  ) values (
    p_data::text,trim(p_nota),p_data::text,round(p_valor,2)::text,'PORTAL DO MOTORISTA',trim(p_equipamento),v_nome,'PENDENTE',round(p_valor,2)::text,
    'Nota lançada pelo funcionário em '||to_char(p_data,'DD/MM/YYYY')||' às '||to_char(p_hora,'HH24:MI'),v_funcionario,to_char(p_hora,'HH24:MI')
  ) returning id into v_id;
  return v_id;
end; $$;

revoke all on function public.motorista_listar_equipamentos(text) from public;
revoke all on function public.motorista_lancar_abastecimento_equipamento(text,text,text,numeric,date,time) from public;
grant execute on function public.motorista_listar_equipamentos(text) to anon,authenticated;
grant execute on function public.motorista_lancar_abastecimento_equipamento(text,text,text,numeric,date,time) to anon,authenticated;
