// ════════════════════════════════════════════════════════════
// Central FOCO · Suíte de regressão (roda no GitHub Actions)
// Node 20+ (fetch nativo). Sem dependências.
// Valida invariantes que NÃO podem quebrar entre mudanças:
//   - os 4 apps no ar e servindo a página certa
//   - botão "← Central" presente em cada app
//   - código de SSO presente (Agro: gf_sso; Logística: tentarSSO)
//   - RPCs e tabelas de alçada respondendo no Supabase
// Uso local/CI:  node tests/regressao.mjs
// ════════════════════════════════════════════════════════════

const APPS = {
  central:   "https://grupo-foco.github.io/central-foco/",
  safra:     "https://grupo-foco.github.io/safra-nas-maos/",
  agro:      "https://grupo-foco.github.io/Grupo-foco-lancamentos-/",
  logistica: "https://grupo-foco.github.io/foco-logistica-lancamentos/",
};

const ZDCKR = {
  url: "https://zdckrfthpfpnzcxzaghd.supabase.co",
  anon: "sb_publishable_MQqBTOljjCVtOI3bamIKsg_4fXfRVuj",
};
const KAFU = {
  url: "https://kafucdhwbgpdwefkxlta.supabase.co",
  anon: "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImthZnVjZGh3YmdwZHdlZmt4bHRhIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODI1OTE2NjgsImV4cCI6MjA5ODE2NzY2OH0.m8PZZf844Gn5xteopsA0s5nRlcS-HEKgzsVNMoWqLog",
};

const results = [];
const check = (name, cond, detail="") =>
  results.push({ name, ok: !!cond, detail: cond ? "" : detail });

async function getText(url){
  const r = await fetch(url, { redirect: "follow" });
  return { status: r.status, text: await r.text() };
}
async function rest(sb, path, opts={}){
  const r = await fetch(`${sb.url}/rest/v1/${path}`, {
    ...opts,
    headers: { apikey: sb.anon, Authorization: `Bearer ${sb.anon}`,
      "Content-Type": "application/json", ...(opts.headers||{}) },
  });
  const t = await r.text();
  return { status: r.status, body: t ? JSON.parse(t) : null };
}

async function run(){
  // 1) Apps no ar + conteúdo esperado
  const marcadores = {
    central:   ["CENTRAL FOCO", "cf_sessao"],
    safra:     ["SAFRA NAS M", "APP_VERSION"],
    agro:      ["gf_sso", "tentarSSO"],
    logistica: ["FOCO log", "tentarSSO"],
  };
  for (const [id, url] of Object.entries(APPS)) {
    try {
      const { status, text } = await getText(url);
      check(`[${id}] responde 200`, status === 200, `status=${status}`);
      for (const m of marcadores[id])
        check(`[${id}] contém "${m}"`, text.includes(m), "marcador ausente");
      // botão voltar em todos menos o Central (o Central é o hub)
      if (id !== "central")
        check(`[${id}] tem botão "← Central" (cf-voltar)`, text.includes("cf-voltar"), "botão ausente");
    } catch (e) {
      check(`[${id}] acessível`, false, String(e.message||e));
    }
  }

  // 2) Supabase zdckr — alçada e RPCs de SSO
  try {
    const perfil = await rest(ZDCKR, "cf_perfil?select=user_id&limit=1");
    check("[zdckr] tabela cf_perfil responde", perfil.status === 200, `status=${perfil.status}`);
    const acesso = await rest(ZDCKR, "cf_acesso?select=user_id&limit=1");
    check("[zdckr] tabela cf_acesso responde", acesso.status === 200, `status=${acesso.status}`);
    const sso = await rest(ZDCKR, "rpc/gf_sso", { method:"POST", body: JSON.stringify({ p_cpf: "00000000000" }) });
    check("[zdckr] RPC gf_sso existe", sso.status === 200, `status=${sso.status}`);
    check("[zdckr] gf_sso com CPF inexistente retorna vazio", sso.body == null, `retornou ${JSON.stringify(sso.body)}`);
    const login = await rest(ZDCKR, "rpc/gf_login", { method:"POST", body: JSON.stringify({ p_login:"__inexistente__", p_senha:"x" }) });
    check("[zdckr] RPC gf_login existe", login.status === 200, `status=${login.status}`);
  } catch (e) {
    check("[zdckr] Supabase acessível", false, String(e.message||e));
  }

  // 3) Supabase kafu — Logística ainda responde (até a consolidação)
  try {
    const u = await rest(KAFU, "usuarios?select=login&limit=1");
    check("[kafu] tabela usuarios responde", u.status === 200, `status=${u.status}`);
  } catch (e) {
    check("[kafu] Supabase acessível", false, String(e.message||e));
  }

  // Relatório
  const falhas = results.filter(r => !r.ok);
  for (const r of results) console.log(`${r.ok ? "✅" : "❌"} ${r.name}${r.detail ? "  — " + r.detail : ""}`);
  console.log(`\n${results.length - falhas.length}/${results.length} passaram.`);
  if (falhas.length) { console.error(`\n${falhas.length} falha(s).`); process.exit(1); }
  console.log("Tudo verde. 🌱");
}

run().catch(e => { console.error("Erro fatal na suíte:", e); process.exit(1); });
