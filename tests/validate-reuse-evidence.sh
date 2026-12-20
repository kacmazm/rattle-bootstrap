#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd "$(dirname "$0")/.." && pwd)
validator="$repo_root/scripts/validate-reuse-evidence.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

hash=0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef
printf 'hello\n' > "$tmp/stdout"
jq -n -c \
  '{id:{buildFinished:{}},finished:{exitCode:{code:0}}},
   {id:{targetCompleted:{label:"//tests/programs/cat:cat"}},completed:{success:true}},
   {action:{type:"RattleTheorem",success:true}},
   {action:{type:"RattleVerdict",success:true}}' > "$tmp/success.jsonl"

"$validator" "$tmp/success.jsonl" "$tmp/stdout" "$hash" "$hash" "$hash"
echo "PASS successful evidence accepted"

jq -n -c \
  '{id:{buildFinished:{}},finished:{exitCode:{code:0}}},
   {id:{targetCompleted:{label:"//tests/programs/cat:cat"}},completed:{success:true}},
   {action:{type:"RattleTheorem",success:true}},
   {action:{type:"RattleVerdict",success:false}}' > "$tmp/failing-proof.jsonl"
if "$validator" "$tmp/failing-proof.jsonl" "$tmp/stdout" "$hash" "$hash" "$hash"; then
  echo "FAIL failed proof evidence was accepted" >&2
  exit 1
fi
echo "PASS failed proof action rejected"

if "$validator" "$tmp/success.jsonl" "$tmp/stdout" "$hash" "$hash" "ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff"; then
  echo "FAIL changed compiler hash was accepted" >&2
  exit 1
fi
echo "PASS changed compiler hash rejected"

printf 'not hello\n' > "$tmp/bad-stdout"
if "$validator" "$tmp/success.jsonl" "$tmp/bad-stdout" "$hash" "$hash" "$hash"; then
  echo "FAIL unexpected stdout was accepted" >&2
  exit 1
fi
echo "PASS unexpected stdout rejected"

echo "All reuse evidence regression scenarios passed"
