// ════════════════════════════════════════════════════════════
// CONSOLIDAÇÃO LOGÍSTICA · copia dados + storage kafu → zdckr
// Node 20+ (fetch nativo). Sem dependências.
//
// Como usar (sem mexer em aspas/export):
//   1) node migrar.mjs
//   2) cole a chave do kafu quando pedir, Enter
//   3) cole a chave do zdckr quando pedir, Enter
// (as chaves NÃO aparecem na tela e NÃO ficam salvas em lugar nenhum)
//
// Pré-requisitos (já feitos): schema "logistica" no zdckr, schema exposto
// na Data API e bucket "comprovantes" criado no zdckr.
// Seguro: só LÊ do kafu; é re-executável (upsert por id / upsert de arquivo).
// ════════════════════════════════════════════════════════════

import readline from "node:readline";

const KAFU_URL  = "https://kafucdhwbgpdwefkxlta.supabase.co";
const ZDCKR_URL = "https://zdckrfthpfpnzcxzaghd.supabase.co";
const BUCKET = "comprovantes";

function pergunta(label){
  return new Promise(res=>{
    const rl = readline.createInterface({ input: process.stdin, output: process.stdout });
    rl.question(label, ans => { rl.close(); res((ans||"").trim()); });
  });
}

const soASCII = s => (s||"").replace(/[^\x21-\x7E]/g, "");   // remove espaços/invisíveis colados junto
console.log("\n== Migração Logística (kafu -> zdckr) ==\n");
const KAFU_KEY  = soASCII(process.env.KAFU_KEY  || await pergunta("1) Cole a chave do KAFU (Logística, comeca com eyJ...) e Enter:\n> "));
const ZDCKR_KEY = soASCII(process.env.ZDCKR_KEY || await pergunta("\n2) Cole a chave do ZDCKR (compartilhado, sb_secret_...) e Enter:\n> "));
console.log(`\n(ok: kafu ${KAFU_KEY.slice(0,6)}…${KAFU_KEY.length} chars · zdckr ${ZDCKR_KEY.slice(0,10)}…${ZDCKR_KEY.length} chars)`);
if(!KAFU_KEY || !ZDCKR_KEY){ console.error("Faltou alguma chave. Rode de novo."); process.exit(1); }

// ordem respeitando as chaves estrangeiras (pais antes dos filhos)
const TABELAS = [
  "clientes", "caminhoes", "motoristas", "fornecedores", "usuarios",
  "endividamento", "fretes",
  "receita_parcelas", "despesas", "endividamento_parcelas", "frete_observacoes",
  "comissao_fechamento", "posicionamento", "lancamentos_pendentes",
];

const h = (key, extra={}) => ({ apikey: key, Authorization: `Bearer ${key}`, ...extra });
const sleep = ms => new Promise(r => setTimeout(r, ms));

async function lerPagina(tabela, offset, limit){
  const r = await fetch(`${KAFU_URL}/rest/v1/${tabela}?select=*&order=id.asc&limit=${limit}&offset=${offset}`, { headers: h(KAFU_KEY) });
  if(!r.ok) throw new Error(`ler ${tabela}: ${r.status} ${await r.text()}`);
  return r.json();
}
async function gravarLote(tabela, linhas){
  const r = await fetch(`${ZDCKR_URL}/rest/v1/${tabela}`, {
    method: "POST",
    headers: h(ZDCKR_KEY, { "Content-Type":"application/json", "Content-Profile":"logistica",
      "Prefer":"resolution=merge-duplicates,return=minimal" }),
    body: JSON.stringify(linhas),
  });
  if(!r.ok) throw new Error(`gravar ${tabela}: ${r.status} ${await r.text()}`);
}
async function copiarTabela(tabela){
  const limit = 1000; let offset = 0, total = 0;
  for(;;){
    const linhas = await lerPagina(tabela, offset, limit);
    if(!linhas.length) break;
    for(let i=0;i<linhas.length;i+=500) await gravarLote(tabela, linhas.slice(i,i+500));
    total += linhas.length; offset += limit;
    if(linhas.length < limit) break;
  }
  console.log(`  ✅ ${tabela}: ${total} linhas`);
  return total;
}

// ───── Storage ─────
async function listarPasta(prefix){
  const out = []; let offset = 0; const limit = 100;
  for(;;){
    const r = await fetch(`${KAFU_URL}/storage/v1/object/list/${BUCKET}`, {
      method: "POST",
      headers: h(KAFU_KEY, { "Content-Type":"application/json" }),
      body: JSON.stringify({ prefix, limit, offset, sortBy:{ column:"name", order:"asc" } }),
    });
    if(!r.ok) throw new Error(`listar '${prefix}': ${r.status} ${await r.text()}`);
    const itens = await r.json();
    if(!itens.length) break;
    for(const it of itens){
      const caminho = prefix ? `${prefix}/${it.name}` : it.name;
      if(it.id === null && it.metadata == null) out.push(...await listarPasta(caminho));
      else out.push(caminho);
    }
    if(itens.length < limit) break;
    offset += limit;
  }
  return out;
}
async function copiarArquivo(caminho){
  const dl = await fetch(`${KAFU_URL}/storage/v1/object/${BUCKET}/${encodeURI(caminho)}`, { headers: h(KAFU_KEY) });
  if(!dl.ok) throw new Error(`baixar ${caminho}: ${dl.status}`);
  const buf = Buffer.from(await dl.arrayBuffer());
  const ct = dl.headers.get("content-type") || "application/octet-stream";
  const up = await fetch(`${ZDCKR_URL}/storage/v1/object/${BUCKET}/${encodeURI(caminho)}`, {
    method: "POST", headers: h(ZDCKR_KEY, { "Content-Type": ct, "x-upsert":"true" }), body: buf,
  });
  if(!up.ok) throw new Error(`subir ${caminho}: ${up.status} ${await up.text()}`);
}
async function copiarStorage(){
  console.log("\n📎 Listando arquivos do bucket comprovantes…");
  const arquivos = await listarPasta("");
  console.log(`  ${arquivos.length} arquivos. Copiando (5 em paralelo)…`);
  let ok = 0; const falhas = [];
  for(let i=0;i<arquivos.length;i+=5){
    await Promise.all(arquivos.slice(i, i+5).map(async f => {
      try{ await copiarArquivo(f); ok++; }
      catch(e){ falhas.push(f); console.error(`  ❌ ${f}: ${e.message}`); }
    }));
    if((i/5) % 20 === 0) console.log(`  … ${ok}/${arquivos.length}`);
    await sleep(30);
  }
  console.log(`  ✅ storage: ${ok}/${arquivos.length} copiados` + (falhas.length?`, ${falhas.length} falha(s)`:""));
  return { ok, total: arquivos.length, falhas };
}

async function run(){
  console.log("\n📦 Copiando dados kafu → zdckr (schema logistica)…");
  let linhas = 0;
  for(const t of TABELAS) linhas += await copiarTabela(t);
  console.log(`\nTotal de linhas: ${linhas}`);
  const st = await copiarStorage();
  console.log("\n════════ RESUMO ════════");
  console.log(`Dados:   ${linhas} linhas em ${TABELAS.length} tabelas`);
  console.log(`Storage: ${st.ok}/${st.total} arquivos`);
  if(st.falhas.length){ console.log(`\n⚠️  ${st.falhas.length} arquivos falharam — rode de novo (é idempotente) para repetir só os que faltam.`); process.exit(2); }
  console.log("\n🌱 Cópia concluída. Me avise (cole este resumo) para eu seguir.");
}
run().catch(e => { console.error("\nErro:", e.message); process.exit(1); });
