-- ════════════════════════════════════════════════════════════════════
-- UNIFICAR os 5 restantes + remover acesso do "outro"  ·  SQL Editor zdckr
-- Esses 5 NÃO têm conta de CPF duplicada: é só renomear o e-mail deles para
-- o CPF (passam a logar por CPF) e já gravar o nome real no perfil.
-- ribeirodesousa10 perde a alçada do Central (login do Safra por e-mail segue).
-- ATÔMICO: se algo falhar, nada é aplicado.
-- ════════════════════════════════════════════════════════════════════
do $$
declare
  pares text[] := array[
    'alefbrenner7@gmail.com','06887019140','Alef',
    'marcoaureliofernandessouto@gmail.com','03014581119','Marco Aurélio',
    'matheusdasilvacavalcante2@gmail.com','07968967120','Matheus da Silva',
    'wemersonfernandeszoi2106@gmail.com','08338935131','Wemerson',
    'joaoantoniodre@hotmail.com','03513827121','João Antônio'
  ];
  i int; ea text; cpf text; nm text; cpfmail text; a uuid; b uuid;
begin
  i := 1;
  while i < array_length(pares,1) loop
    ea := pares[i]; cpf := pares[i+1]; nm := pares[i+2]; i := i + 3;
    cpfmail := cpf || '@operador.foco';
    select id into a from auth.users where email = ea;
    if a is null then raise exception 'conta de dados % nao encontrada', ea; end if;
    -- (se por acaso já existir conta de CPF, move a alçada e apaga a duplicata)
    select id into b from auth.users where email = cpfmail;
    if b is not null and b <> a then
      delete from cf_acesso where user_id = a;
      delete from cf_perfil  where user_id = a;
      update cf_perfil set user_id = a where user_id = b;
      update cf_acesso set user_id = a where user_id = b;
      delete from auth.users where id = b;
    end if;
    update auth.users set email = cpfmail, email_confirmed_at = coalesce(email_confirmed_at, now()), updated_at = now() where id = a;
    update auth.identities set identity_data = jsonb_set(coalesce(identity_data,'{}'::jsonb),'{email}', to_jsonb(cpfmail)) where user_id = a;
    update cf_perfil set nome = nm where user_id = a;
  end loop;

  -- remover o acesso do "outro" (tira a alçada do Central; não apaga a conta)
  delete from cf_acesso where user_id = (select id from auth.users where email = 'ribeirodesousa10@gmail.com');
  delete from cf_perfil  where user_id = (select id from auth.users where email = 'ribeirodesousa10@gmail.com');
end $$;

-- conferência: esperado contas_cpf=5, emails_restantes=0, ribeiro_perfil=0
select
  (select count(*) from auth.users where email in
     ('06887019140@operador.foco','03014581119@operador.foco','07968967120@operador.foco','08338935131@operador.foco','03513827121@operador.foco')) as contas_cpf,
  (select count(*) from auth.users where email in
     ('alefbrenner7@gmail.com','marcoaureliofernandessouto@gmail.com','matheusdasilvacavalcante2@gmail.com','wemersonfernandeszoi2106@gmail.com','joaoantoniodre@hotmail.com')) as emails_restantes,
  (select count(*) from cf_perfil p join auth.users u on u.id=p.user_id where u.email='ribeirodesousa10@gmail.com') as ribeiro_perfil;
