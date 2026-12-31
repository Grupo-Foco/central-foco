# Consolidação do Logística (kafu → projeto compartilhado zdckr)

Objetivo: trazer o Foco Logística para o mesmo projeto Supabase do Safra/Agro,
no schema isolado `logistica`. Ganhos: SSO nativo, RLS por alçada (fim do `anon_all`)
e ~US$ 10/mês. **Sem apagão** — o projeto antigo (kafu) continua no ar como rollback
até tudo ser validado.

## Ordem dos passos

1. **`01-schema-logistica.sql`** — cria o schema `logistica` e as 14 tabelas + view
   + função no zdckr (só estrutura). *(Eu rodo no editor do zdckr.)*
2. **Exposed schemas + bucket** — adicionar `logistica` em Settings → API → Exposed
   schemas, e criar o bucket `comprovantes` no Storage do zdckr. *(Eu faço.)*
3. **`migrar.mjs`** — copia os dados + os 3.133 arquivos de kafu para zdckr.
   **Você roda no seu Mac** com as 2 chaves em variáveis de ambiente (abaixo).
4. **`03-resetar-sequencias.sql`** — ajusta as sequências e confere as contagens.
   *(Eu rodo após a cópia.)*
5. **Repoint do app + coletor de e-mail** para zdckr/`logistica`. *(Eu faço.)*
6. **Validação** com a suíte de regressão → só então **desativar o kafu**. *(Você confirma.)*

## Como rodar o `migrar.mjs` (passo 3)

No Terminal do Mac, na pasta onde está o arquivo:

```bash
export KAFU_URL="https://kafucdhwbgpdwefkxlta.supabase.co"
export KAFU_KEY="<service_role / secret do projeto Logística (kafu)>"
export ZDCKR_URL="https://zdckrfthpfpnzcxzaghd.supabase.co"
export ZDCKR_KEY="<secret key sb_secret_... do projeto compartilhado (zdckr)>"

node migrar.mjs
```

- Precisa de **Node 20+** (`node -v`). Se não tiver: `brew install node`.
- As chaves ficam **só no seu terminal** — não vão para o código nem para o GitHub.
- O script é **re-executável**: se algum arquivo falhar, é só rodar de novo que ele
  repete só o que faltou (faz upsert).
- Ao terminar, ele mostra um resumo (linhas por tabela + arquivos). Me manda o resumo.

## Segurança

O `migrar.mjs` não guarda chave nenhuma. A chave `service_role`/`secret` é poderosa
(ignora o RLS) — use só localmente e, se quiser, revogue/rotacione depois da migração
em Settings → API Keys.
