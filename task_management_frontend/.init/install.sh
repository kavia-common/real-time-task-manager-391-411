#!/usr/bin/env bash
set -euo pipefail
WS="/tmp/kavia/workspace/code-generation/real-time-task-manager-391-411/task_management_frontend"
sudo mkdir -p "$WS" && sudo chown "$(id -u):$(id -g)" "$WS" >/dev/null 2>&1 || true
PROFILE=/etc/profile.d/node_env.sh
read -r -d '' NEW_PROFILE <<'EOF'
# Node development defaults (evaluated at shell source time)
export NODE_ENV=development
# Append npm global bin to PATH if available and not already present
if command -v npm >/dev/null 2>&1; then
  NPM_GLBIN="$(npm bin -g 2>/dev/null || echo /usr/local/bin)"
  case ":$PATH:" in
    *:"$NPM_GLBIN":*) ;; # already present
    *) PATH="$NPM_GLBIN:$PATH" ;;
  esac
fi
export PATH
EOF
# write only if different (idempotent)
if [ -f "$PROFILE" ]; then
  if ! sudo sh -c "cmp -s '$PROFILE' /dev/stdin" <<<"$NEW_PROFILE"; then
    printf '%s' "$NEW_PROFILE" | sudo tee "$PROFILE" >/dev/null
    sudo chmod 0644 "$PROFILE"
  fi
else
  printf '%s' "$NEW_PROFILE" | sudo tee "$PROFILE" >/dev/null
  sudo chmod 0644 "$PROFILE"
fi
# verify Node and npm
if ! command -v node >/dev/null 2>&1; then echo "node not found" >&2; exit 2; fi
NODE_V_RAW=$(node -v 2>/dev/null || true)
NODE_V=${NODE_V_RAW#v}
NODE_MAJOR=${NODE_V%%.*}
if ! [[ "$NODE_MAJOR" =~ ^[0-9]+$ ]]; then echo "unexpected node version: $NODE_V_RAW" >&2; exit 2; fi
if [ "$NODE_MAJOR" -lt 18 ]; then echo "node version $NODE_V < required LTS 18" >&2; exit 2; fi
if ! command -v npm >/dev/null 2>&1; then echo "npm not found" >&2; exit 2; fi
NPM_V=$(npm -v 2>/dev/null || echo "?")
NPM_MAJOR=${NPM_V%%.*}
if ! [[ "$NPM_MAJOR" =~ ^[0-9]+$ ]] || [ "$NPM_MAJOR" -lt 8 ]; then
  echo "warning: npm version $NPM_V may be old for Node $NODE_V; consider upgrading" >&2
fi
printf "node=%s npm=%s\n" "$NODE_V" "$NPM_V"
# minimal ESLint config if user has none
if [ ! -f "$WS/.eslintrc.json" ] && [ ! -f "$WS/.eslintrc" ] && [ ! -f "$WS/.eslintrc.js" ]; then
  cat > "$WS/.eslintrc.json" <<'E'
{ "env": { "browser": true, "es2021": true }, "extends": ["eslint:recommended"], "rules": {} }
E
fi
