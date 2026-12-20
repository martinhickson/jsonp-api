#!/usr/bin/env bash
# Rewrite every module in this JSON-P tree onto the fork groupIds.
# Plugin coordinates such as org.glassfish.build are left alone.
# The impl unpack of jakarta.json:jakarta.json-api:1.1.6:sources stays upstream.
set -euo pipefail

fork_group="${1:-io.github.martinhickson}"
fork_jsonp_group="${fork_group}.jsonp"
root="${2:-.}"

rewrite_file() {
  local file="$1"
  local tmp
  tmp=$(mktemp)
  mapfile -t lines < "$file"
  local i line next window j art
  for ((i = 0; i < ${#lines[@]}; i++)); do
    line="${lines[$i]}"
    next=""
    if (( i + 1 < ${#lines[@]} )); then
      next="${lines[$((i + 1))]}"
    fi
    if [[ "$line" == *"<groupId>org.glassfish</groupId>"* ]]; then
      art="${next#*<artifactId>}"
      art="${art%%</artifactId>*}"
      case "$art" in
        json|jakarta.json|jsonp-jaxrs|jsonp-jaxrs-1x|json-bundles|json-ri-bundle|jsonp-tests)
          line="${line//<groupId>org.glassfish<\/groupId>/<groupId>${fork_group}<\/groupId>}"
          ;;
      esac
    fi
    if [[ "$line" == *"<groupId>org.glassfish.jsonp</groupId>"* ]]; then
      line="${line//<groupId>org.glassfish.jsonp<\/groupId>/<groupId>${fork_jsonp_group}<\/groupId>}"
    fi
    if [[ "$line" == *"<groupId>jakarta.json</groupId>"* && "$next" == *"<artifactId>jakarta.json-api</artifactId>"* ]]; then
      window=""
      for ((j = i + 1; j < i + 6 && j < ${#lines[@]}; j++)); do
        window+="${lines[$j]}"
      done
      if [[ "$window" != *"<classifier>sources</classifier>"* ]]; then
        line="${line//<groupId>jakarta.json<\/groupId>/<groupId>${fork_group}<\/groupId>}"
      fi
    fi
    printf '%s\n' "$line"
  done > "$tmp"
  mv "$tmp" "$file"
}

while IFS= read -r -d '' pom; do
  rewrite_file "$pom"
done < <(find "$root" -name pom.xml -not -path '*/target/*' -not -path '*/.ci-scripts/*' -print0)

# Every module parent must agree with the rewritten root POM.
if grep -R --include=pom.xml -n -A1 "<parent>" "$root" \
    | grep -v '/target/' \
    | grep -v '/.ci-scripts/' \
    | grep -E "<groupId>org\\.glassfish</groupId>|<groupId>org\\.glassfish\\.jsonp</groupId>" >/dev/null; then
  echo "A JSON-P module parent still uses an upstream groupId" >&2
  grep -R --include=pom.xml -n -A1 "<parent>" "$root" | grep -v '/target/' | grep -v '/.ci-scripts/' >&2 || true
  exit 1
fi

if ! grep -q "<groupId>jakarta.json</groupId>" "$root/impl/pom.xml"; then
  echo "The upstream API sources pin was rewritten" >&2
  exit 1
fi

echo "Rewrote JSON-P modules to ${fork_group}"
