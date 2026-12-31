-- ════════════════════════════════════════════════════════════
-- CONSOLIDAÇÃO LOGÍSTICA · Passo 1 — schema "logistica" no zdckr
-- Rodar no SQL Editor do projeto compartilhado (zdckr).
-- Só ESTRUTURA (sem dados). Aditivo e isolado no schema logistica —
-- não encosta em nada do Safra/Agro (que ficam no schema public).
-- ════════════════════════════════════════════════════════════

create schema if not exists logistica;

create table if not exists logistica.usuarios (
  id bigserial primary key,
  login text unique not null,
  nome text not null,
  senha text not null,
  role text not null default 'funcionario',
  ativo boolean not null default true,
  perms jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  cpf text
);

create table if not exists logistica.caminhoes (
  id bigserial primary key,
  placa text unique not null,
  modelo text,
  motorista_padrao text,
  ativo boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists logistica.motoristas (
  id bigserial primary key,
  nome text not null,
  telefone text,
  chave_pix text,
  login text,
  ativo boolean not null default true,
  created_at timestamptz not null default now(),
  taxa_comissao numeric default 10.5,
  vale numeric default 400
);

create table if not exists logistica.clientes (
  id bigserial primary key,
  nome text not null,
  cnpj text,
  ativo boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists logistica.fornecedores (
  id bigserial primary key,
  nome text not null,
  cnpj text,
  created_at timestamptz not null default now(),
  chave_pix text
);

create table if not exists logistica.fretes (
  id bigserial primary key,
  codigo text,
  cliente text,
  cliente_id bigint references logistica.clientes(id),
  origem text,
  destino text,
  placa text,
  motorista text,
  produto text,
  valor_total numeric(14,2) not null default 0,
  data_carregamento date,
  data_descarregamento date,
  status text not null default 'EM_ANDAMENTO',
  observacao text,
  lancador text,
  created_at timestamptz not null default now(),
  tipo text default 'SIMPLES',
  viagens int default 1,
  anexo text,
  peso numeric(14,3),
  preco_ton numeric(14,2),
  data_pagamento date,
  desconto1 numeric(14,2),
  desconto2 numeric(14,2),
  desconto1_obs text,
  desconto2_obs text
);

create table if not exists logistica.receita_parcelas (
  id bigserial primary key,
  frete_id bigint not null references logistica.fretes(id) on delete cascade,
  tipo text not null,
  valor numeric(14,2) not null default 0,
  previsao date,
  status text not null default 'PREVISTA',
  data_recebimento date,
  conta text,
  comprovante text,
  observacao text,
  created_at timestamptz not null default now(),
  valor_recebido numeric(14,2)
);

create table if not exists logistica.despesas (
  id bigserial primary key,
  tipo_despesa text,
  placa text,
  motorista text,
  frete_id bigint references logistica.fretes(id),
  fornecedor text,
  cnpj text,
  documento text,
  valor numeric(14,2) not null default 0,
  data_doc date,
  vencimento date,
  pagamento date,
  status text not null default 'A_PAGAR',
  conta text,
  forma_pagamento text default 'PIX',
  chave_pix text,
  cg text,
  nf text,
  boleto text,
  historico text,
  lancador text,
  created_at timestamptz not null default now(),
  titulo text,
  origem text,
  juros numeric(14,2),
  codigo_barras text,
  comprovante text
);

create table if not exists logistica.endividamento (
  id bigserial primary key,
  descricao text not null,
  credor text,
  placa text,
  valor_total numeric(14,2) not null default 0,
  qtd_parcelas int default 1,
  taxa_juros numeric(8,4),
  data_inicio date,
  status text not null default 'ATIVO',
  observacao text,
  lancador text,
  created_at timestamptz not null default now(),
  anexo text,
  saldo_quitacao numeric(14,2),
  data_quitacao date
);

create table if not exists logistica.endividamento_parcelas (
  id bigserial primary key,
  divida_id bigint not null references logistica.endividamento(id) on delete cascade,
  numero int,
  valor numeric(14,2) not null default 0,
  vencimento date,
  pagamento date,
  status text not null default 'A_PAGAR',
  comprovante text
);

create table if not exists logistica.comissao_fechamento (
  id bigserial primary key,
  motorista text not null,
  competencia text not null,
  diarias numeric default 0,
  gratificacao numeric default 0,
  obs text,
  created_at timestamptz default now(),
  unique (motorista, competencia)
);

create table if not exists logistica.posicionamento (
  id bigserial primary key,
  data date not null,
  placa text not null,
  grupo text,
  produto text,
  empresa text,
  origem text,
  destino text,
  localizacao text,
  situacao text,
  motorista text,
  obs text,
  ordem int,
  lancador text,
  created_at timestamptz default now()
);

create table if not exists logistica.frete_observacoes (
  id bigserial primary key,
  frete_id bigint not null references logistica.fretes(id) on delete cascade,
  texto text not null,
  usuario text,
  created_at timestamptz default now()
);

create table if not exists logistica.lancamentos_pendentes (
  id bigserial primary key,
  message_id text,
  origem text,
  remetente text,
  titulo text,
  data_email timestamptz,
  arquivos jsonb default '[]'::jsonb,
  tipo text,
  chave_nf text,
  hash text,
  status text default 'pendente',
  lancamento_id bigint,
  criado_em timestamptz default now()
);

-- índices
create index if not exists idx_desp_placa on logistica.despesas(placa);
create index if not exists idx_desp_frete on logistica.despesas(frete_id);
create index if not exists idx_desp_status on logistica.despesas(status);
create index if not exists idx_parc_frete on logistica.receita_parcelas(frete_id);
create index if not exists idx_parc_status on logistica.receita_parcelas(status);
create index if not exists idx_fretes_placa on logistica.fretes(placa);
create index if not exists idx_posicionamento_data on logistica.posicionamento(data);
create index if not exists frete_observacoes_frete_idx on logistica.frete_observacoes(frete_id);
create index if not exists lancamentos_pendentes_status_idx on logistica.lancamentos_pendentes(status);
create unique index if not exists lancamentos_pendentes_msg_uidx on logistica.lancamentos_pendentes(message_id) where message_id is not null;

-- view de margem por frete
create or replace view logistica.vw_margem_frete as
select f.id, f.codigo, f.cliente, f.placa, f.status,
  f.valor_total as receita_total,
  coalesce((select sum(rp.valor) from logistica.receita_parcelas rp where rp.frete_id=f.id and rp.status='RECEBIDA'),0) as receita_recebida,
  coalesce((select sum(d.valor) from logistica.despesas d where d.frete_id=f.id),0) as despesa_total,
  f.valor_total - coalesce((select sum(d.valor) from logistica.despesas d where d.frete_id=f.id),0) as margem
from logistica.fretes f;

-- função da bandeja de e-mail (dedupe + insert de pendência)
create or replace function logistica.gf_inbox_add(p jsonb)
returns bigint language plpgsql security definer set search_path = logistica, extensions as $$
declare novo bigint;
begin
  if exists (select 1 from logistica.lancamentos_pendentes lp
    where (nullif(p->>'message_id','') is not null and lp.message_id = p->>'message_id')
       or (nullif(p->>'chave_nf','')   is not null and lp.chave_nf   = p->>'chave_nf')
       or (nullif(p->>'hash','')       is not null and lp.hash       = p->>'hash')) then
    return null;
  end if;
  insert into logistica.lancamentos_pendentes
    (message_id, origem, remetente, titulo, data_email, arquivos, tipo, chave_nf, hash)
  values
    (nullif(p->>'message_id',''), nullif(p->>'origem',''), nullif(p->>'remetente',''),
     nullif(p->>'titulo',''), (nullif(p->>'data_email',''))::timestamptz,
     coalesce(p->'arquivos','[]'::jsonb),
     nullif(p->>'tipo',''), nullif(p->>'chave_nf',''), nullif(p->>'hash',''))
  returning id into novo;
  return novo;
end; $$;

-- PostgREST precisa enxergar o schema e as tabelas
grant usage on schema logistica to anon, authenticated;
grant select, insert, update, delete on all tables in schema logistica to anon, authenticated;
grant usage, select on all sequences in schema logistica to anon, authenticated;
grant execute on function logistica.gf_inbox_add(jsonb) to anon, authenticated;

-- RLS — PONTE TEMPORÁRIA: reproduz o comportamento atual (acesso via chave pública
-- atrás do login próprio) para o app funcionar IDÊNTICO logo após o repoint.
-- >>> Será ENDURECIDO (RLS por alçada + Supabase Auth) no passo seguinte, após validar. <<<
do $$ declare t text; begin
  foreach t in array array['usuarios','caminhoes','motoristas','clientes','fornecedores',
    'fretes','receita_parcelas','despesas','endividamento','endividamento_parcelas',
    'comissao_fechamento','posicionamento','frete_observacoes','lancamentos_pendentes']
  loop
    execute format('alter table logistica.%I enable row level security;', t);
    execute format('drop policy if exists anon_all on logistica.%I;', t);
    execute format('create policy anon_all on logistica.%I for all to anon, authenticated using (true) with check (true);', t);
  end loop;
end $$;

notify pgrst, 'reload schema';
