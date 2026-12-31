-- ════════════════════════════════════════════════════════════════════
-- UNIFICAR Henrique e Nirlany  ·  SQL Editor do zdckr  ·  ATÔMICO
-- A conta dos dados (e-mail) passa a logar por CPF; a alçada é MOVIDA
-- da duplicata de CPF -> conta dos dados (preserva Gestor / Financeiro);
-- a duplicata some. Tudo num bloco: se algo falhar, nada é aplicado.
-- ════════════════════════════════════════════════════════════════════
do $$
declare
  pares text[] := array[
    'henriquebz@yahoo.com.br','00999348175@operador.foco',
    'nirlanny@ciagricola.com.br','04376399167@operador.foco'
  ];
  i int; ea text; eb text; a uuid; b uuid;
begin
  i := 1;
  while i < array_length(pares,1) loop
    ea := pares[i]; eb := pares[i+1]; i := i + 2;
    select id into a from auth.users where email = ea;
    select id into b from auth.users where email = eb;
    if a is null then raise exception 'Conta de dados % nao encontrada', ea; end if;
    if b is null then raise exception 'Conta de CPF % nao encontrada', eb; end if;

    delete from cf_acesso where user_id = a;
    delete from cf_perfil  where user_id = a;
    update cf_perfil set user_id = a where user_id = b;
    update cf_acesso set user_id = a where user_id = b;

    delete from auth.users where id = b;

    update auth.users set email = eb, email_confirmed_at = coalesce(email_confirmed_at, now()), updated_at = now() where id = a;
    update auth.identities set identity_data = jsonb_set(coalesce(identity_data,'{}'::jsonb),'{email}', to_jsonb(eb)) where user_id = a;
  end loop;
end $$;

-- conferência (só contagens, sem expor CPF)
select
  (select count(*) from auth.users where email in ('00999348175@operador.foco','04376399167@operador.foco')) as contas_cpf,       -- esperado 2
  (select count(*) from auth.users where email in ('henriquebz@yahoo.com.br','nirlanny@ciagricola.com.br')) as emails_restantes,  -- esperado 0
  (select count(*) from cf_perfil where user_id in
     (select id from auth.users where email in ('00999348175@operador.foco','04376399167@operador.foco'))) as perfis;            -- esperado 2
