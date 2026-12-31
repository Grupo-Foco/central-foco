-- ════════════════════════════════════════════════════════════════════
-- UNIFICAR IDENTIDADE DO RODOLFO  ·  SQL Editor do zdckr  ·  ATÔMICO
-- A conta que JÁ TEM os dados (e-mail) passa a logar por CPF.
-- A alçada é MOVIDA da conta de CPF (duplicata) para a conta dos dados
-- (preserva as liberações). Depois a duplicata é apagada.
-- Se qualquer passo falhar, TUDO é desfeito (conta dos dados intacta).
-- ════════════════════════════════════════════════════════════════════
do $$
declare a uuid;  -- conta DOS DADOS (e-mail rodolfinhocp@gmail.com)
        b uuid;  -- duplicata de CPF (01745887121@operador.foco), tem a alçada
begin
  select id into a from auth.users where email = 'rodolfinhocp@gmail.com';
  select id into b from auth.users where email = '01745887121@operador.foco';
  if a is null then raise exception 'Conta dos dados (e-mail) nao encontrada — nada alterado.'; end if;
  if b is null then raise exception 'Conta de CPF nao encontrada — nada alterado.'; end if;

  -- 1) MOVER a alçada de B -> A (preserva as liberações)
  delete from cf_acesso where user_id = a;      -- A nao deve ter, mas garante
  delete from cf_perfil  where user_id = a;
  update cf_perfil set user_id = a where user_id = b;
  update cf_acesso set user_id = a where user_id = b;

  -- 2) apagar a duplicata de CPF (B) — ja sem alçada apontando pra ela
  delete from auth.users where id = b;

  -- 3) A passa a logar por CPF (muda e-mail + confirma + identities)
  update auth.users
     set email = '01745887121@operador.foco',
         email_confirmed_at = coalesce(email_confirmed_at, now()),
         updated_at = now()
   where id = a;
  update auth.identities
     set identity_data = jsonb_set(coalesce(identity_data, '{}'::jsonb), '{email}', '"01745887121@operador.foco"')
   where user_id = a;
end $$;

-- conferência (sem expor CPF no resultado): deve vir is_master=t, n_apps=3
select p.master as is_master, count(c.app) as n_apps
from cf_perfil p
left join cf_acesso c on c.user_id = p.user_id
where p.user_id = (select id from auth.users where email = '01745887121@operador.foco')
group by p.master;
