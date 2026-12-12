-- GRUPO AQUINO | PORTAL DO MOTORISTA
-- Execute no Supabase > SQL Editor. Não apaga dados existentes.
create extension if not exists pgcrypto;

-- Cadastro de credenciais separado dos dados funcionais.
create table if not exists public.motoristas_credenciais (
  funcionario_id uuid primary key references public.funcionarios(id) on delete cascade,
  cpf text not null unique,
  senha_hash text not null,
  trocar_senha boolean not null default true,
  ativo boolean not null default true,
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now()
);

-- Um lançamento representa uma saída. O retorno pode ser preenchido depois.
create table if not exists public.frota_viagens (
  id uuid primary key default gen_random_uuid(),
  motorista_id uuid not null references public.funcionarios(id),
  matricula text,
  motorista text not null,
  placa text not null,
  data_saida date not null,
  hora_saida time not null,
  km_saida numeric(12,1) not null check (km_saida >= 0),
  data_retorno date,
  hora_retorno time,
  km_retorno numeric(12,1) check (km_retorno is null or km_retorno >= 0),
  destino text,
  observacao text,
  created_at timestamptz not null default now(),
  updated_at timestamptz,
  constraint frota_viagens_retorno_completo check (
    (data_retorno is null and hora_retorno is null and km_retorno is null)
    or (data_retorno is not null and hora_retorno is not null and km_retorno is not null)
  ),
  constraint frota_viagens_km_retorno check (km_retorno is null or km_retorno >= km_saida),
  constraint frota_viagens_data_retorno check (data_retorno is null or data_retorno >= data_saida)
);
create index if not exists idx_frota_viagens_motorista_data on public.frota_viagens(motorista_id, data_saida desc);
create index if not exists idx_frota_viagens_placa_data on public.frota_viagens(placa, data_saida desc);

-- Provisiona somente funcionários ativos cuja função contém MOTORISTA e CPF válido.
-- Senha inicial: quatro primeiros dígitos do CPF; armazenada somente como hash bcrypt.
insert into public.motoristas_credenciais(funcionario_id, cpf, senha_hash, trocar_senha, ativo)
select f.id,
       regexp_replace(coalesce(f.cpf,''), '\D', '', 'g'),
       crypt(left(regexp_replace(coalesce(f.cpf,''), '\D', '', 'g'), 4), gen_salt('bf')),
       true, true
from public.funcionarios f
where upper(coalesce(f.situacao,'ATIVO')) = 'ATIVO'
  and upper(coalesce(f.funcao,'')) like '%MOTORISTA%'
  and length(regexp_replace(coalesce(f.cpf,''), '\D', '', 'g')) = 11
on conflict do nothing;

create table if not exists public.motoristas_sessoes (
  token_hash text primary key,
  funcionario_id uuid not null references public.funcionarios(id) on delete cascade,
  expira_em timestamptz not null,
  criado_em timestamptz not null default now()
);
create index if not exists idx_motoristas_sessoes_expira on public.motoristas_sessoes(expira_em);

alter table public.motoristas_credenciais enable row level security;
alter table public.motoristas_sessoes enable row level security;
alter table public.frota_viagens enable row level security;
revoke all on public.motoristas_credenciais from anon, authenticated;
revoke all on public.motoristas_sessoes from anon, authenticated;
revoke all on public.frota_viagens from anon;
drop policy if exists "administradores consultam viagens da frota" on public.frota_viagens;
create policy "administradores consultam viagens da frota" on public.frota_viagens
  for all to authenticated using (true) with check (true);

create or replace function public.motorista_login(p_cpf text, p_senha text)
returns jsonb language plpgsql security definer set search_path = public, extensions as $$
declare c record; token text;
begin
  select mc.funcionario_id, mc.senha_hash, mc.trocar_senha, f.nome, f.matricula
    into c
  from public.motoristas_credenciais mc
  join public.funcionarios f on f.id = mc.funcionario_id
  where mc.cpf = regexp_replace(coalesce(p_cpf,''), '\D', '', 'g')
    and mc.ativo = true
    and upper(coalesce(f.situacao,'ATIVO')) = 'ATIVO'
  limit 1;
  if not found or p_senha is null or crypt(p_senha, c.senha_hash) <> c.senha_hash then
    raise exception 'CPF ou senha inválidos.' using errcode = '28000';
  end if;
  token := encode(gen_random_bytes(32), 'hex');
  insert into public.motoristas_sessoes(token_hash, funcionario_id, expira_em)
  values (encode(digest(token, 'sha256'), 'hex'), c.funcionario_id, now() + interval '24 hours');
  return jsonb_build_object('token', token, 'trocar_senha', c.trocar_senha,
    'motorista', jsonb_build_object('nome', c.nome, 'matricula', c.matricula));
end; $$;

create or replace function public.motorista_sessao(p_token text)
returns jsonb language plpgsql security definer set search_path = public, extensions as $$
declare c record;
begin
  select f.nome, f.matricula into c
  from public.motoristas_sessoes s join public.funcionarios f on f.id=s.funcionario_id
  join public.motoristas_credenciais c on c.funcionario_id=f.id
  where s.token_hash=encode(digest(coalesce(p_token,''),'sha256'),'hex') and s.expira_em>now()
    and upper(coalesce(f.situacao,'ATIVO'))='ATIVO' and c.ativo=true and c.trocar_senha=false;
  if not found then raise exception 'Sessão expirada. Entre novamente.' using errcode='28000'; end if;
  return jsonb_build_object('nome',c.nome,'matricula',c.matricula);
end; $$;

create or replace function public.motorista_listar_veiculos(p_token text)
returns table(placa text, modelo text) language plpgsql security definer set search_path = public, extensions as $$
begin
  if not exists(select 1 from public.motoristas_sessoes s join public.motoristas_credenciais c on c.funcionario_id=s.funcionario_id where s.token_hash=encode(digest(coalesce(p_token,''),'sha256'),'hex') and s.expira_em>now() and c.ativo=true and c.trocar_senha=false) then
    raise exception 'Sessão expirada ou altere sua senha inicial antes de continuar.' using errcode='28000';
  end if;
  return query select f.placa, f.modelo from public.frota f where upper(coalesce(f.situacao,'ATIVO'))='ATIVO' order by f.placa;
end; $$;

create or replace function public.motorista_listar_viagens(p_token text)
returns table(id uuid, motorista text, matricula text, placa text, data_saida date, hora_saida time,
  km_saida numeric, data_retorno date, hora_retorno time, km_retorno numeric, destino text, observacao text, created_at timestamptz)
language plpgsql security definer set search_path = public, extensions as $$
declare v_funcionario uuid;
begin
  select s.funcionario_id into v_funcionario from public.motoristas_sessoes s
  join public.motoristas_credenciais c on c.funcionario_id=s.funcionario_id
  where s.token_hash=encode(digest(coalesce(p_token,''),'sha256'),'hex') and s.expira_em>now() and c.ativo=true and c.trocar_senha=false;
  if v_funcionario is null then raise exception 'Sessão expirada ou altere sua senha inicial antes de continuar.' using errcode='28000'; end if;
  return query select v.id,v.motorista,v.matricula,v.placa,v.data_saida,v.hora_saida,v.km_saida,
    v.data_retorno,v.hora_retorno,v.km_retorno,v.destino,v.observacao,v.created_at
  from public.frota_viagens v where v.motorista_id=v_funcionario order by v.data_saida desc,v.hora_saida desc;
end; $$;

create or replace function public.motorista_salvar_viagem(
  p_token text, p_id uuid, p_placa text, p_data_saida date, p_hora_saida time, p_km_saida numeric,
  p_data_retorno date default null, p_hora_retorno time default null, p_km_retorno numeric default null,
  p_destino text default null, p_observacao text default null)
returns uuid language plpgsql security definer set search_path = public, extensions as $$
declare v_funcionario uuid; v_nome text; v_matricula text; v_id uuid;
begin
  select s.funcionario_id,f.nome,f.matricula into v_funcionario,v_nome,v_matricula
  from public.motoristas_sessoes s join public.funcionarios f on f.id=s.funcionario_id
  join public.motoristas_credenciais c on c.funcionario_id=f.id
  where s.token_hash=encode(digest(coalesce(p_token,''),'sha256'),'hex') and s.expira_em>now()
    and upper(coalesce(f.situacao,'ATIVO'))='ATIVO' and c.ativo=true and c.trocar_senha=false;
  if v_funcionario is null then raise exception 'Sessão expirada ou altere sua senha inicial antes de continuar.' using errcode='28000'; end if;
  if not exists(select 1 from public.frota f where upper(f.placa)=upper(trim(p_placa)) and upper(coalesce(f.situacao,'ATIVO'))='ATIVO') then
    raise exception 'Selecione um veículo ativo cadastrado na frota.';
  end if;
  if p_data_saida is null or p_hora_saida is null or p_km_saida is null or p_km_saida<0 then raise exception 'Informe todos os dados obrigatórios da saída.'; end if;
  if (p_data_retorno is not null or p_hora_retorno is not null or p_km_retorno is not null)
     and (p_data_retorno is null or p_hora_retorno is null or p_km_retorno is null) then
    raise exception 'Para registrar o retorno, informe data, hora e quilometragem.';
  end if;
  if p_data_retorno is not null and (p_data_retorno<p_data_saida or p_km_retorno<p_km_saida) then
    raise exception 'Os dados de retorno não podem ser anteriores à saída ou ter quilometragem menor.';
  end if;
  if p_id is null then
    insert into public.frota_viagens(motorista_id,matricula,motorista,placa,data_saida,hora_saida,km_saida,data_retorno,hora_retorno,km_retorno,destino,observacao)
    values(v_funcionario,v_matricula,v_nome,upper(trim(p_placa)),p_data_saida,p_hora_saida,p_km_saida,p_data_retorno,p_hora_retorno,p_km_retorno,nullif(trim(p_destino),''),nullif(trim(p_observacao),'')) returning id into v_id;
  else
    update public.frota_viagens set placa=upper(trim(p_placa)),data_saida=p_data_saida,hora_saida=p_hora_saida,km_saida=p_km_saida,
      data_retorno=p_data_retorno,hora_retorno=p_hora_retorno,km_retorno=p_km_retorno,destino=nullif(trim(p_destino),''),
      observacao=nullif(trim(p_observacao),''),updated_at=now()
    where id=p_id and motorista_id=v_funcionario and km_retorno is null returning id into v_id;
    if v_id is null then raise exception 'Viagem não encontrada ou já finalizada.'; end if;
  end if;
  if p_km_retorno is not null then
    update public.frota set quilometragem=greatest(coalesce(quilometragem,0),p_km_retorno) where upper(placa)=upper(trim(p_placa));
  end if;
  return v_id;
end; $$;

create or replace function public.motorista_alterar_senha(p_token text,p_nova_senha text)
returns boolean language plpgsql security definer set search_path = public, extensions as $$
declare v_funcionario uuid;
begin
  select funcionario_id into v_funcionario from public.motoristas_sessoes
  where token_hash=encode(digest(coalesce(p_token,''),'sha256'),'hex') and expira_em>now();
  if v_funcionario is null then raise exception 'Sessão expirada.' using errcode='28000'; end if;
  if length(coalesce(p_nova_senha,''))<8 then raise exception 'A nova senha deve ter pelo menos 8 caracteres.'; end if;
  update public.motoristas_credenciais set senha_hash=crypt(p_nova_senha,gen_salt('bf')),trocar_senha=false,atualizado_em=now()
  where funcionario_id=v_funcionario;
  return true;
end; $$;

grant select, insert, update, delete on public.frota_viagens to authenticated;

-- RPCs públicas apenas com token individual; dados brutos permanecem bloqueados para anon.
revoke all on function public.motorista_login(text,text) from public;
revoke all on function public.motorista_sessao(text) from public;
revoke all on function public.motorista_listar_veiculos(text) from public;
revoke all on function public.motorista_listar_viagens(text) from public;
revoke all on function public.motorista_salvar_viagem(text,uuid,text,date,time,numeric,date,time,numeric,text,text) from public;
revoke all on function public.motorista_alterar_senha(text,text) from public;
grant execute on function public.motorista_login(text,text) to anon, authenticated;
grant execute on function public.motorista_sessao(text) to anon, authenticated;
grant execute on function public.motorista_listar_veiculos(text) to anon, authenticated;
grant execute on function public.motorista_listar_viagens(text) to anon, authenticated;
grant execute on function public.motorista_salvar_viagem(text,uuid,text,date,time,numeric,date,time,numeric,text,text) to anon, authenticated;
grant execute on function public.motorista_alterar_senha(text,text) to anon, authenticated;

-- Limpeza de sessões vencidas.
delete from public.motoristas_sessoes where expira_em < now();

-- Sincroniza o acesso quando um funcionário motorista for cadastrado/alterado.
create or replace function public.motorista_sincronizar_credencial()
returns trigger language plpgsql security definer set search_path = public, extensions as $$
declare v_cpf text;
begin
  v_cpf := regexp_replace(coalesce(new.cpf,''), '\D', '', 'g');
  if upper(coalesce(new.situacao,'ATIVO'))='ATIVO'
     and upper(coalesce(new.funcao,'')) like '%MOTORISTA%'
     and length(v_cpf)=11 then
    insert into public.motoristas_credenciais(funcionario_id,cpf,senha_hash,trocar_senha,ativo)
    values(new.id,v_cpf,crypt(left(v_cpf,4),gen_salt('bf')),true,true)
    on conflict (funcionario_id) do update set
      cpf=excluded.cpf,
      senha_hash=case when motoristas_credenciais.cpf<>excluded.cpf then excluded.senha_hash else motoristas_credenciais.senha_hash end,
      trocar_senha=case when motoristas_credenciais.cpf<>excluded.cpf then true else motoristas_credenciais.trocar_senha end,
      ativo=true, atualizado_em=now();
  else
    update public.motoristas_credenciais set ativo=false,atualizado_em=now() where funcionario_id=new.id;
  end if;
  return new;
end; $$;
drop trigger if exists trg_motorista_sincronizar_credencial on public.funcionarios;
create trigger trg_motorista_sincronizar_credencial
after insert or update of cpf,funcao,situacao on public.funcionarios
for each row execute function public.motorista_sincronizar_credencial();

-- A senha inicial precisa ser trocada antes de liberar operações no portal.
create or replace function public.motorista_sessao(p_token text)
returns jsonb language plpgsql security definer set search_path = public, extensions as $$
declare c record;
begin
  select f.nome, f.matricula, mc.trocar_senha into c
  from public.motoristas_sessoes s
  join public.funcionarios f on f.id=s.funcionario_id
  join public.motoristas_credenciais mc on mc.funcionario_id=f.id
  where s.token_hash=encode(digest(coalesce(p_token,''),'sha256'),'hex') and s.expira_em>now()
    and upper(coalesce(f.situacao,'ATIVO'))='ATIVO' and mc.ativo=true;
  if not found then raise exception 'Sessão expirada. Entre novamente.' using errcode='28000'; end if;
  return jsonb_build_object('nome',c.nome,'matricula',c.matricula,'trocar_senha',c.trocar_senha);
end; $$;

-- ABASTECIMENTOS INFORMADOS PELO PORTAL DO MOTORISTA
alter table public.frota_abastecimentos add column if not exists motorista_id uuid references public.funcionarios(id);
alter table public.frota_abastecimentos add column if not exists hora_lancamento_motorista text;

create or replace function public.motorista_lancar_abastecimento(
  p_token text, p_placa text, p_km_atual numeric, p_valor numeric, p_data date, p_hora time
) returns uuid
language plpgsql security definer set search_path = public, extensions as $$
declare v_funcionario uuid; v_nome text; v_modelo text; v_id uuid;
begin
  select f.id,f.nome into v_funcionario,v_nome
  from public.motoristas_sessoes s
  join public.funcionarios f on f.id=s.funcionario_id
  join public.motoristas_credenciais c on c.funcionario_id=f.id
  where s.token_hash=encode(digest(coalesce(p_token,''),'sha256'),'hex')
    and s.expira_em>now() and c.ativo=true and c.trocar_senha=false
    and upper(coalesce(f.situacao,'ATIVO'))='ATIVO';
  if v_funcionario is null then raise exception 'Sessão expirada ou altere sua senha inicial antes de continuar.'; end if;
  if p_km_atual is null or p_km_atual<0 or p_valor is null or p_valor<=0 or p_data is null or p_hora is null then
    raise exception 'Informe quilometragem, valor, data e hora válidos.';
  end if;
  select modelo into v_modelo from public.frota
   where upper(placa)=upper(trim(p_placa)) and upper(coalesce(situacao,'ATIVO'))='ATIVO';
  if not found then raise exception 'Veículo não encontrado ou inativo.'; end if;
  insert into public.frota_abastecimentos(
    data_inclusao,data_abastecimento,valor,atendente,placa,veiculo,motorista,status,
    km_atual,valor_total,observacao,motorista_id,hora_lancamento_motorista
  ) values (
    p_data::text,p_data::text,round(p_valor,2)::text,'PORTAL DO MOTORISTA',upper(trim(p_placa)),
    coalesce(v_modelo,'VEÍCULO'),v_nome,'PENDENTE',p_km_atual::text,round(p_valor,2)::text,
    'Lançado pelo motorista em '||to_char(p_data,'DD/MM/YYYY')||' às '||to_char(p_hora,'HH24:MI'),
    v_funcionario,to_char(p_hora,'HH24:MI')
  ) returning id into v_id;
  update public.frota set quilometragem=greatest(coalesce(quilometragem,0),p_km_atual)
   where upper(placa)=upper(trim(p_placa));
  return v_id;
end; $$;

revoke all on function public.motorista_lancar_abastecimento(text,text,numeric,numeric,date,time) from public;
grant execute on function public.motorista_lancar_abastecimento(text,text,numeric,numeric,date,time) to anon, authenticated;
