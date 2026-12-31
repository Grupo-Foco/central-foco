-- ════════════════════════════════════════════════════════════
-- CONSOLIDAÇÃO LOGÍSTICA · Passo 3 — reset das sequências (APÓS a cópia)
-- Rodar no SQL Editor do zdckr DEPOIS que o migrar.mjs terminar.
-- Como os dados foram copiados com os ids originais, as sequências
-- precisam avançar para max(id)+1, senão o próximo cadastro colide.
-- ════════════════════════════════════════════════════════════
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

-- conferência rápida: contagem por tabela
select 'usuarios' t, count(*) n from logistica.usuarios
union all select 'caminhoes', count(*) from logistica.caminhoes
union all select 'motoristas', count(*) from logistica.motoristas
union all select 'clientes', count(*) from logistica.clientes
union all select 'fornecedores', count(*) from logistica.fornecedores
union all select 'fretes', count(*) from logistica.fretes
union all select 'receita_parcelas', count(*) from logistica.receita_parcelas
union all select 'despesas', count(*) from logistica.despesas
union all select 'endividamento', count(*) from logistica.endividamento
union all select 'endividamento_parcelas', count(*) from logistica.endividamento_parcelas
union all select 'comissao_fechamento', count(*) from logistica.comissao_fechamento
union all select 'posicionamento', count(*) from logistica.posicionamento
union all select 'frete_observacoes', count(*) from logistica.frete_observacoes
union all select 'lancamentos_pendentes', count(*) from logistica.lancamentos_pendentes
order by t;
