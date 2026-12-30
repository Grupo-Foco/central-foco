# Central FOCO

Plataforma unificada do Grupo Foco: **login único** (por CPF) + **alçada por perfil**
(cada pessoa vê só o que é dela). Reúne, aos poucos e **sem apagão**, os sistemas
Safra nas Mãos, Foco Agro e Foco Logística.

**Fase 0 (atual):** shell de entrada — login único (mesmo Supabase Auth do Safra) +
lançador que mostra só os módulos liberados. `sql/alcada.sql` cria as tabelas de
alçada (`cf_perfil`, `cf_acesso`) com RLS default-deny. Ambiente de teste; a produção
dos sistemas atuais segue intacta.

- `index.html` — shell (login por CPF, troca de senha no 1º acesso, lançador)
- `sql/alcada.sql` — tabelas de alçada + RLS (aditivo, roda no projeto compartilhado)

Senhas nunca em texto (hash pelo Supabase Auth). CPFs dos usuários **não** ficam
neste repositório.
