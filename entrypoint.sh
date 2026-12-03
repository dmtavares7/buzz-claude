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
    buzz channels add-member --channel "$id" --pubkey "$BUZZ_BOOTSTRAP_OWNER" --role owner 2>&1 \
      | sed 's/^/[bootstrap] add-member: /'
  else
    echo "[bootstrap] não consegui obter o id do canal '$name' (seguindo sem bootstrap)"
  fi
fi

exec buzz-acp "$@"
