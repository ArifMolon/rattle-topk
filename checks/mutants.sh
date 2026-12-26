#!/usr/bin/env bash
# Breaks the code on purpose, one way at a time, and checks that the build refuses each.
# Refused means "not proved by the proofs in the repo", not "proved wrong": a correct body can be refused too,
# when a handwritten proof no longer fits it.
# It edits topk/ in place and restores it, so commit first. Output goes to .logs/mutant-NAME.log.
set -u
cd "$(dirname "$0")/.."
bazel=${BAZEL:-bazel}
mkdir -p .logs
if ! git diff --quiet -- topk; then echo "commit topk/ first"; exit 2; fi
saved=$(mktemp -d)
cp -r topk "$saved/"
restore() { cp -r "$saved/topk/." topk/; }
trap 'restore; rm -r "$saved"' EXIT
failed=0

# mutant NAME FILE PERL [FILE PERL ..]
mutant() {
    local name=$1; shift
    if [ -n "${ONLY:-}" ] && [ "$name" != "$ONLY" ]; then return; fi
    while [ $# -gt 0 ]; do
        cp "$1" "$saved/before"
        perl -0pi -e "$2" "$1"
        if cmp -s "$1" "$saved/before"; then echo "$name: the edit of $1 changed nothing"; failed=1; fi
        shift 2
    done
    timeout 20m "$bazel" build //topk > ".logs/mutant-$name.log" 2>&1
    local status=$?
    restore
    if [ $status -eq 1 ] && grep -q '^error' ".logs/mutant-$name.log"; then
        echo "$name: refused, not proved (exit $status): $(grep -m1 '^error' ".logs/mutant-$name.log" | cut -c1-150)"
    else
        echo "$name: NOT REFUSED (exit $status)"; failed=1
    fi
}

lib=topk/src/lib.rt
proofs=topk/proofs/Lib.antt
# Returns the first k indices. The answer that cites the deleted call goes too, so the tactic tries the goal.
mutant first-k $lib 's/let at = place\(scores, &kept, new\);/let at = kept.len();/' \
    $proofs 's/pub top_k-loop-new-preserved.*?\n\n|pub top_k-loop-new-preserved.*\z//s; s/, top_k-loop-new-preserved-goal//'
# Returns the right set, worst first.
mutant wrong-order $lib 's/(        new \+= 1;\n    \}\n)    kept\n/$1    kept.reverse();\n    kept\n/'
# Gives a tie to the higher index.
mutant tie-high $lib 's/\] < score \{/] <= score {/'
# Keeps one too few.
mutant one-short $lib 's/kept\.len\(\) > k/kept.len() >= k/'
# Prefers the smaller score.
mutant smallest $lib 's/\] < score \{/] > score {/'

# Leaves out the last product, the first product, or a sign.
mutant dot-short $lib 's/while i < a\.len\(\) \{/while i + 1 < a.len() {/'
mutant dot-late $lib 's/(let mut total: i64 = 0;\n    let mut i =) 0;/$1 1;/'
mutant dot-minus $lib 's/total \+= product;/total -= product;/'
# Allows sums that may overflow.
mutant dot-long $lib 's/(requires short \{ length a\.now < 2 \^) 49/$1 50/'
# Reads each vector one number late, scores the first one each time, or returns too few.
mutant search-late $lib 's/let start = i \* size;/let start = i * size + 1;/'
mutant search-same $lib 's/&vectors\[start\.\.end\]/&vectors[0..size]/'
mutant search-k $lib 's/top_k\(&scores, k\)/top_k(&scores, k \/ 2)/'
# Never ends.
mutant forever $lib "s{        new \\+= 1;\n}{}"

echo 'Refused means "not proved by the proofs in the repo", not "proved wrong".'
exit $failed
