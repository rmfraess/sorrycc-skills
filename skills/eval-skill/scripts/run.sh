#!/bin/bash
# usage: run.sh <eval-dir> [set]    env: REPS=2 JOBS=8 GEN_RUNNER=hermes GEN_MODEL=... GEN_PROVIDER=... ARMS="control v2"
# Runs every arm (or just ARMS) on every task in <set>.txt (default: tasks) via GEN_RUNNER
# (hermes, codex, or claude; no tools, no project context), then has every judge score every output.
# Finished cells are skipped; failed generations and judge replies are left missing,
# so a rerun retries them.
#
# <eval-dir>/
#   variants/<arm>.md  skill body per arm (frontmatter ok); an empty file = no-skill placebo;
#                      control.md is the baseline, aa.md a copy of it for the A/A noise floor
#   tasks.txt          dev tasks, one user request per line; heldout.txt the held-out set
#   rubric.md          "- key (wN): 5 = ...; 1 = ..." per criterion, "- key (gate): ..." for pass/fail
#   tag.txt            optional: score only the last <tag>...</tag> in each reply
#   judges.txt         required: name:model per line (hermes:[provider:]model, codex, claude, grok, agy)
# Outputs land in <eval-dir>/out/<set>/{gen,judge}; score with score.py.
S=$(cd "$(dirname "$0")" && pwd)/run.sh

if [ "$1" = gen ]; then
  D=$2 set=$3 v=$4 t=$5 r=$6; out=$D/out/$set/gen/$v.t$t.r$r
  [ -s "$out.txt" ] && exit 0
  task=$(sed -n "${t}p" "$D/$set.txt")
  body=$(awk 'NR==1&&/^---$/{f=1;next} f&&/^---$/{f=0;next} !f' "$D/variants/$v.md")
  if [ -z "${body//[[:space:]]/}" ]; then msg=$task
  elif [[ $body == *'$ARGUMENTS'* ]]; then msg=${body//\$ARGUMENTS/$task}
  else msg="$body"$'\n\nARGUMENTS: '"$task"; fi
  tag=$(cat "$D/tag.txt" 2>/dev/null)
  [ -n "$tag" ] && msg+=$'\n\n'"Put the final result inside <$tag></$tag> tags."
  runner=${GEN_RUNNER:-hermes}
  case $runner in
    hermes)
      # --safe-mode ignores the profile default model, so GEN_MODEL is required; -t todo is the inert stand-in for no tools (-t none sends an empty tool list some providers reject)
      [ -n "${GEN_MODEL:-}" ] || { echo "GEN_RUNNER=hermes needs GEN_MODEL (and usually GEN_PROVIDER)" >&2; exit 1; }
      set -- --safe-mode -Q --format stream-json --max-turns 1 -t todo --source tool -m "$GEN_MODEL"
      [ -n "${GEN_PROVIDER:-}" ] && set -- "$@" --provider "$GEN_PROVIDER"
      printf '%s' "$msg" | (cd "$D/out/empty" && hermes chat "$@" --query-file -) \
        > "$out.json" 2> "$out.err"
      ;;
    codex)
      set -- exec --skip-git-repo-check --ephemeral -s read-only -C "$D/out/empty" -o "$out.raw"
      [ -n "${GEN_MODEL:-}" ] && set -- "$@" -m "$GEN_MODEL"
      codex "$@" "$msg" </dev/null >/dev/null 2> "$out.err"
      ;;
    claude)
      printf '%s' "$msg" | (cd "$D/out/empty" && claude -p --setting-sources "" --tools "" --no-session-persistence \
        --output-format json --system-prompt "You are a coding assistant." --model "${GEN_MODEL:-claude-opus-5-5}") \
        > "$out.json" 2> "$out.err"
      ;;
    *) echo "unknown GEN_RUNNER: $runner" >&2; exit 1 ;;
  esac
  python3 -I -c 'import json,os,re,sys
runner,raw_json,raw_txt,txt,tok,tag=sys.argv[1:]
try:
    if runner == "codex":
        assert os.path.getsize(raw_txt) > 0
        s = open(raw_txt, encoding="utf-8").read()
        out_tok = 0
    elif runner == "hermes":
        res = None
        for line in open(raw_json, encoding="utf-8"):
            line = line.strip()
            if not line: continue
            obj = json.loads(line)
            if obj.get("type") == "result": res = obj
        assert res and res.get("exit_code", 0) == 0 and res.get("text")
        s = res["text"]
        out_tok = res.get("tokens", {}).get("output", 0)
    else:
        d = json.load(open(raw_json, encoding="utf-8"))
        assert not d.get("is_error")
        s = d["result"]
        out_tok = d.get("usage", {}).get("output_tokens", 0)
except Exception:
    sys.exit(1)
m=re.findall(rf"<{tag}>(.*?)</{tag}>",s,re.S) if tag else []
open(tok,"w",encoding="utf-8").write(str(out_tok))
open(txt,"w",encoding="utf-8").write((m[-1] if m else s).strip()+"\n")' "$runner" "$out.json" "$out.raw" "$out.txt" "$out.tok" "$tag"
  exit 0
fi

if [ "$1" = judge ]; then
  D=$2 set=$3 j=$4 b=$5; name=${j%%:*} model=${j#*:}; jf=${j//:/_}; jf=${jf//\//_}; out="$D/out/$set/judge/${jf}__$b"
  [ -s "$out.json" ] && exit 0
  t=$(echo "$b" | sed -E 's/.*\.t([0-9]+)\.r[0-9]+$/\1/')
  fmt=$(sed -nE 's/^- ([A-Za-z0-9_]+) \(gate\).*/"\1":"pass"|"fail",/p; s/^- ([A-Za-z0-9_]+) \(w[0-9]+\).*/"\1":n,/p' "$D/rubric.md" | tr -d '\n')
  p="You are grading an AI assistant's response to a user request. Score each criterion 1-5; be strict and calibrated: 3 is adequate, 5 is rare. Gate criteria are pass or fail.

$(grep '^- ' "$D/rubric.md")

Reply with only one JSON object, no prose, no code fences:
{${fmt}\"note\":\"one sentence on the biggest weakness\"}

USER REQUEST:
$(sed -n "${t}p" "$D/$set.txt")

RESPONSE:
$(cat "$D/out/$set/gen/$b.txt")"
  E=$D/out/empty
  case $name in
    hermes)
      case $model in
        *:*) set -- --provider "${model%%:*}" -m "${model#*:}" ;;
        *)   set -- -m "$model" ;;
      esac
      printf '%s' "$p" | (cd "$E" && hermes chat --safe-mode -Q --max-turns 1 -t todo --source tool "$@" --query-file -) > "$out.tmp" 2>&1 ;;
    claude) printf '%s' "$p" | (cd "$E" && claude -p --setting-sources "" --tools "" --no-session-persistence \
              --system-prompt "You are a strict grader." --model "$model") > "$out.tmp" 2>&1 ;;
    codex)  codex exec -m "$model" --skip-git-repo-check --ephemeral -s read-only -C "$E" -o "$out.tmp" "$p" </dev/null >/dev/null 2>&1 ;;
    grok)   (cd "$E" && grok -p "$p" --model "$model" --sandbox read-only --permission-mode dontAsk) </dev/null > "$out.tmp" 2>&1 ;;
    agy)    (cd "$E" && agy --dangerously-skip-permissions -p "$p" --model "$model" --print-timeout 15m) </dev/null > "$out.tmp" 2>&1 ;;
    *) echo "unknown judge: $j" >&2; exit 1 ;;
  esac
  if grep -q '{' "$out.tmp" 2>/dev/null; then mv "$out.tmp" "$out.json"; else mv "$out.tmp" "$out.err" 2>/dev/null; fi
  exit 0
fi

D=$(cd "$1" && (pwd -W 2>/dev/null || pwd)) || exit 1; set=${2:-tasks}; O=$D/out/$set
mkdir -p "$O/gen" "$O/judge" "$D/out/empty"
if [ ! -s "$D/judges.txt" ]; then
  echo "missing $D/judges.txt — list at least two cross-family judges (e.g. hermes:[provider:]model, codex:model)" >&2
  exit 1
fi
arms=${ARMS:-$(ls "$D/variants" | sed -n 's/\.md$//p')}
n=$(grep -c . "$D/$set.txt")
for v in $arms; do for t in $(seq "$n"); do for r in $(seq "${REPS:-2}"); do
  printf '%s\0' "$D" "$set" "$v" "$t" "$r"; done; done; done | xargs -0 -P "${JOBS:-8}" -n 5 "$S" gen
if ls "$O/gen"/*.txt >/dev/null 2>&1; then
  ls "$O/gen" | sed -n 's/\.txt$//p' | while read b; do
    grep . "$D/judges.txt" | while read j; do printf '%s\0' "$D" "$set" "$j" "$b"; done
  done | xargs -0 -P "${JOBS:-8}" -n 4 "$S" judge
fi
echo "done: $(ls "$O/gen" | grep -c '\.txt$') outputs, $(ls "$O/judge" | grep -c '\.json$') judgments in $O"
