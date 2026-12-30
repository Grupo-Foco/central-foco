-- ════════════════════════════════════════════════════════════
-- CENTRAL FOCO · Alçada (Fase 0) — projeto compartilhado zdckr…
-- Puramente ADITIVO. Não altera nada dos sistemas existentes.
-- Modelo: generalização do "Acessos da equipe" do Safra.
--   cf_perfil  = quem é a pessoa (nome, se é master)
--   cf_acesso  = por app, qual papel e quais módulos ela enxerga
-- Regra: SEM linha = SEM acesso (default-deny).
-- ════════════════════════════════════════════════════════════

create extension if not exists pgcrypto;

-- Identidade / perfil base ------------------------------------------------
create table if not exists public.cf_perfil (
  user_id    uuid primary key references auth.users(id) on delete cascade,
  nome       text,
  master     boolean not null default false,
  ativo      boolean not null default true,
  criado_em  timestamptz not null default now()
);

-- Alçada por app (safra | agro | logistica) -------------------------------
create table if not exists public.cf_acesso (
  user_id  uuid not null references auth.users(id) on delete cascade,
  app      text not null check (app in ('safra','agro','logistica')),
  papel    text not null default 'operador',   -- master|gestor|financeiro|logistica|operador
  modulos  jsonb,                               -- null = todos daquele app; [] = nenhum
  escopo   jsonb,                               -- fazendas/empresas que alcança (null = todas do app)
  primary key (user_id, app)
);

-- Helper: o solicitante é master? (SECURITY DEFINER evita recursão de RLS)
create or replace function public.cf_is_master()
returns boolean language sql security definer stable
set search_path = public as $$
  select coalesce((select master from public.cf_perfil where user_id = auth.uid()), false)
$$;

-- RLS: cada um lê só o seu; master lê/gere tudo. Fim do anon_all. -----------
alter table public.cf_perfil enable row level security;
alter table public.cf_acesso enable row level security;

drop policy if exists cf_perfil_sel on public.cf_perfil;
create policy cf_perfil_sel on public.cf_perfil for select
  using (user_id = auth.uid() or public.cf_is_master());

drop policy if exists cf_perfil_adm on public.cf_perfil;
create policy cf_perfil_adm on public.cf_perfil for all
  using (public.cf_is_master()) with check (public.cf_is_master());

drop policy if exists cf_acesso_sel on public.cf_acesso;
create policy cf_acesso_sel on public.cf_acesso for select
  using (user_id = auth.uid() or public.cf_is_master());

drop policy if exists cf_acesso_adm on public.cf_acesso;
create policy cf_acesso_adm on public.cf_acesso for all
  using (public.cf_is_master()) with check (public.cf_is_master());

-- PostgREST enxerga as tabelas
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on public.cf_perfil, public.cf_acesso to authenticated;
