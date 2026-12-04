#!/bin/bash
# Bootstrap opcional: cria o canal (se ainda não existir) com o agente dentro e
# adiciona o dono como owner. Depois inicia o harness. Falha no bootstrap não
# derruba o agente.
set -uo pipefail

if [ -n "${BUZZ_BOOTSTRAP_CHANNEL:-}" ] && [ -n "${BUZZ_BOOTSTRAP_OWNER:-}" ]; then
  name="$BUZZ_BOOTSTRAP_CHANNEL"
  id=$(buzz channels list 2>/dev/null | node -e '
    let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{
      try{const j=JSON.parse(s);const a=Array.isArray(j)?j:(j.channels||j.data||[]);
      const c=a.find(x=>x.name===process.argv[1]);if(c)console.log(c.id||c.channel_id||"");}catch(e){}})' "$name")
  if [ -z "$id" ]; then
    out=$(buzz channels create --name "$name" --type stream --visibility open 2>&1)
    echo "[bootstrap] create: $out"
    id=$(printf '%s' "$out" | node -e '
      let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{
        try{const j=JSON.parse(s);console.log(j.id||j.channel_id||(j.channel&&j.channel.id)||"");}catch(e){}})')
  fi
  if [ -n "$id" ]; then
    echo "[bootstrap] canal '$name' = $id"
    # Remove e re-adiciona o dono: força o relay a republicar a lista de membros (kind 39002),
    # que ficou desatualizada no app (relay respondia "already a member, skipping").
    if [ "${BUZZ_BOOTSTRAP_REFRESH_OWNER:-0}" = "1" ]; then
      buzz channels remove-member --channel "$id" --pubkey "$BUZZ_BOOTSTRAP_OWNER" 2>&1 \
        | sed 's/^/[bootstrap] remove-member: /'
      sleep 2
    fi
    buzz channels add-member --channel "$id" --pubkey "$BUZZ_BOOTSTRAP_OWNER" --role owner 2>&1 \
      | sed 's/^/[bootstrap] add-member: /'
  else
    echo "[bootstrap] não consegui obter o id do canal '$name' (seguindo sem bootstrap)"
  fi
fi

# Diagnóstico somente leitura: lista membros do relay e do canal no log.
# Não concede permissão a ninguém (isso é feito explicitamente por variável).
if [ -n "${BUZZ_BOOTSTRAP_CHANNEL:-}" ] && [ -n "${id:-}" ]; then
  buzz raw query '{"kinds":[13534],"limit":5}' 2>/dev/null | node -e '
    let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{
      try{let j=JSON.parse(s);const a=Array.isArray(j)?j:(j.events||[]);const set=new Set();
      for(const e of a)for(const t of (e.tags||[]))if(t[0]==="p")set.add(t[1]);
      console.log("[diag] membros do relay: "+([...set].join(" ")||"<nenhum lido>"));}catch(e){console.log("[diag] membros do relay: erro "+e.message)}})'
  buzz raw query '{"kinds":[0],"limit":20}' 2>/dev/null | node -e '
    let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{
      try{let j=JSON.parse(s);const a=Array.isArray(j)?j:(j.events||[]);
      for(const e of a){let n="";try{n=JSON.parse(e.content).name||JSON.parse(e.content).display_name||""}catch(_){ }
        console.log("[diag] perfil: "+e.pubkey+" "+n);}}catch(e){console.log("[diag] perfis: erro "+e.message)}})'
  buzz channels members --channel "$id" 2>&1 | head -c 1500 | sed 's/^/[diag] membros do canal: /'
  echo
fi

# Perfil do agente: nome (e avatar/bio opcionais) vindos de variáveis do serviço.
if [ -n "${BUZZ_AGENT_NAME:-}" ]; then
  args=(--name "$BUZZ_AGENT_NAME")
  [ -n "${BUZZ_AGENT_AVATAR:-}" ] && args+=(--avatar "$BUZZ_AGENT_AVATAR")
  [ -n "${BUZZ_AGENT_ABOUT:-}" ] && args+=(--about "$BUZZ_AGENT_ABOUT")
  buzz users set-profile "${args[@]}" 2>&1 | head -c 400 | sed 's/^/[perfil] /'
  echo
fi

exec buzz-acp "$@"
