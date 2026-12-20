#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 5 ]]; then
  echo "usage: $0 BEP_JSONL STDOUT EXPECTED_SHA256 BEFORE_SHA256 AFTER_SHA256" >&2
  exit 64
fi

events=$1
stdout=$2
expected_sha256=$3
before_sha256=$4
after_sha256=$5

for hash in "$expected_sha256" "$before_sha256" "$after_sha256"; do
  [[ "$hash" =~ ^[[:xdigit:]]{64}$ ]] || {
    echo "compiler SHA-256 evidence is malformed" >&2
    exit 1
  }
done
[[ "$expected_sha256" == "$before_sha256" && "$before_sha256" == "$after_sha256" ]] || {
  echo "compiler SHA-256 changed or differs from the pinned artifact" >&2
  exit 1
}

printf 'hello\n' | cmp -s - "$stdout" || {
  echo "cat stdout did not exactly match the expected hello output" >&2
  exit 1
}

jq -e -s '
  ([.[] | select(.id.buildFinished != null)] | length) == 1
  and ([.[] | select(.id.buildFinished != null) | .finished.exitCode.code] == [0])
  and any(.[];
    .id.targetCompleted.label == "//tests/programs/cat:cat"
    and .completed.success == true)
  and ([.[] | select(.action? != null and (.action.type // "" | startswith("Rattle")))
        | select(.action.success != true)] | length) == 0
  and any(.[]; .action.type? == "RattleTheorem" and .action.success == true)
  and any(.[]; .action.type? == "RattleVerdict" and .action.success == true)
' "$events" >/dev/null || {
  echo "Bazel BEP does not show a successful command, cat target, theorem and verdict actions" >&2
  exit 1
}

echo "reuse evidence validated: stdout, compiler integrity, Bazel completion, cat target, theorem and verdict"
