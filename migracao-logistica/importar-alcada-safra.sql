-- ════════════════════════════════════════════════════════════════════
-- IMPORTAR ALÇADA DO SAFRA  ·  SQL Editor do zdckr
-- Dá acesso ao Safra (e só ao Safra) a todos os operadores que ainda não
-- têm alçada, lendo direto do auth.users. Nome vem do metadata (senão e-mail).
-- NÃO toca na alçada específica do escritório (quem já tem cf_acesso).
-- Aditivo e idempotente (pode rodar de novo sem duplicar).
-- ════════════════════════════════════════════════════════════════════

-- 1) perfil para quem ainda não tem (os 5 do escritório já têm e são preservados)
insert into cf_perfil(user_id, nome, master, ativo)
  select u.id,
         coalesce(nullif(trim(u.raw_user_meta_data->>'nome'),''), u.email),
         false, true
  from auth.users u
  where not exists (select 1 from cf_perfil p where p.user_id = u.id);

-- 2) acesso ao Safra para quem ainda não tem NENHUM acesso
--    (os do escritório com Gestor/Financeiro já têm cf_acesso -> intactos;
--     o Master já enxerga tudo, então um extra é inofensivo)
insert into cf_acesso(user_id, app, papel)
  select u.id, 'safra', 'operador'
  from auth.users u
  where not exists (select 1 from cf_acesso c where c.user_id = u.id);

-- conferência (contagens): esperado perfis=50, acessos_safra=46
select
  (select count(*) from cf_perfil) as perfis,
  (select count(*) from cf_acesso where app = 'safra') as acessos_safra;
