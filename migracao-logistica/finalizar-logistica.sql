-- ════════════════════════════════════════════════════════════════════
-- FINALIZAR CONSOLIDAÇÃO LOGÍSTICA  ·  rodar UMA vez no SQL Editor do zdckr
-- (projeto "Grupo-Foco's Project" → SQL Editor → cole tudo → Run)
-- Seguro: só mexe no schema logistica e no bucket comprovantes. kafu intacto.
-- ════════════════════════════════════════════════════════════════════

-- 1) STORAGE: bucket público (leitura por URL, como era no kafu) + anon pode subir
update storage.buckets set public = true where id = 'comprovantes';

drop policy if exists "comprovantes anon all" on storage.objects;
create policy "comprovantes anon all" on storage.objects
  for all to anon
  using  (bucket_id = 'comprovantes')
  with check (bucket_id = 'comprovantes');
-- (temporário — espelha o kafu; na fase de endurecimento troca por URL assinada + RLS por alçada)

-- 1b) COLETOR DE E-MAIL: deixar a função de inbox chamável pela chave pública
--     (amanhã o coletor só troca a URL p/ o zdckr + header "Content-Profile: logistica")
grant execute on function logistica.gf_inbox_add(jsonb) to anon;

-- 2) SEQUÊNCIAS: avançar para max(id)+1 (os dados vieram com os ids originais)
do $$
declare t text; seq text; mx bigint;
begin
  foreach t in array array['usuarios','caminhoes','motoristas','clientes','fornecedores',
    'fretes','receita_parcelas','despesas','endividamento','endividamento_parcelas',
    'comissao_fechamento','posicionamento','frete_observacoes','lancamentos_pendentes']
  loop
    seq := pg_get_serial_sequence('logistica.'||t, 'id');
    if seq is not null then
      execute format('select coalesce(max(id),0) from logistica.%I', t) into mx;
      perform setval(seq, greatest(mx, 1));
    end if;
  end loop;
end $$;

-- 3) CONFERÊNCIA: contagem por tabela (confira com o esperado à direita)
select 'usuarios'               t, count(*) n from logistica.usuarios                -- esperado 4
union all select 'caminhoes',               count(*) from logistica.caminhoes              -- 17
union all select 'motoristas',              count(*) from logistica.motoristas             -- 20
union all select 'clientes',                count(*) from logistica.clientes               -- 116
union all select 'fornecedores',            count(*) from logistica.fornecedores           -- 450
union all select 'fretes',                  count(*) from logistica.fretes                 -- 412
union all select 'receita_parcelas',        count(*) from logistica.receita_parcelas       -- 606
union all select 'despesas',                count(*) from logistica.despesas               -- 4316
union all select 'endividamento',           count(*) from logistica.endividamento          -- 13
union all select 'endividamento_parcelas',  count(*) from logistica.endividamento_parcelas -- 432
union all select 'comissao_fechamento',     count(*) from logistica.comissao_fechamento    -- 0
union all select 'posicionamento',          count(*) from logistica.posicionamento         -- 98
union all select 'frete_observacoes',       count(*) from logistica.frete_observacoes      -- 3
union all select 'lancamentos_pendentes',   count(*) from logistica.lancamentos_pendentes  -- 101
order by t;
-- Total esperado: 6588 linhas
