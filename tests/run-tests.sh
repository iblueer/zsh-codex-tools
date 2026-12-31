#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")"/.. && pwd)"

for sh in zsh bash; do
  echo "=== testing $sh ==="
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  export CODEX_HOME="$tmp/.codex"
  export CODEX_USE_EDITOR_CMD="true"
  mkdir -p "$CODEX_HOME/envs"
  if [ "$sh" = zsh ]; then
    export ZDOTDIR="$tmp"
  fi
  BIN="$ROOT/bin/codex-switch.$([ "$sh" = zsh ] && echo zsh || echo bash)"

  _run() {
    $sh -c "set -e; source '$BIN'; $*"
  }

  echo "== list on empty =="
  out="$(_run 'codex-switch list')"
  echo "$out" | grep -q '（空）' || { echo "FAIL: list should be empty"; exit 1; }

  echo "== new foo =="
  _run 'codex-switch new foo' </dev/null || true
  test -f "$CODEX_HOME/envs/foo.env" || { echo "FAIL: foo.env not created"; exit 1; }

  echo "== edit bar (autocreate) =="
  rm -f "$CODEX_HOME/envs/bar.env"
  _run 'codex-switch edit bar' </dev/null || true
  test -f "$CODEX_HOME/envs/bar.env" || { echo "FAIL: bar.env not created"; exit 1; }

  echo "== guard chatgpt name =="
  if _run 'codex-switch new chatgpt-dev' 2>/dev/null; then
    echo "FAIL: chatgpt-dev should be rejected"; exit 1
  fi
  test ! -f "$CODEX_HOME/envs/chatgpt-dev.env" || { echo "FAIL: chatgpt-dev.env should not exist"; exit 1; }

  echo "== switch foo =="
  cat >"$CODEX_HOME/envs/foo.env" <<'ENV'
export CODEX_MODEL="demo-model"
export CODEX_MODEL_PROVIDER="acme"
export CODEX_PREFERRED_AUTH_METHOD="apikey"
export CODEX_PROVIDER_NAME="Acme"
export CODEX_PROVIDER_BASE_URL="https://api.acme.test/v1"
export CODEX_PROVIDER_WIRE_API="responses"
export OPENAI_API_KEY="demo-key"
ENV
  _run 'export ANTHROPIC_API_KEY="keep-claude"; codex-switch use foo ; test "$CODEX_MODEL" = "demo-model"; test "$ANTHROPIC_API_KEY" = "keep-claude"'
  test "$(cat "$CODEX_HOME/last_choice")" = foo || { echo "FAIL: last choice should be foo"; exit 1; }
  grep -q 'model = "demo-model"' "$CODEX_HOME/config.toml" || { echo "FAIL: config not written"; exit 1; }
  grep -q 'model_provider = "acme"' "$CODEX_HOME/config.toml" || { echo "FAIL: provider not written"; exit 1; }
  grep -q 'base_url = "https://api.acme.test/v1"' "$CODEX_HOME/config.toml" || { echo "FAIL: base_url missing"; exit 1; }
  grep -q 'requires_openai_auth = true' "$CODEX_HOME/config.toml" || { echo "FAIL: requires_openai_auth missing"; exit 1; }
  _run 'codex-switch current' >/dev/null
  python3 - <<'PY'
import json, os
path = os.environ['CODEX_HOME'] + '/auth.json'
with open(path, 'r', encoding='utf-8') as fh:
    data = json.load(fh)
if data.get('OPENAI_API_KEY') != 'demo-key':
    raise SystemExit('FAIL: auth.json not updated')
PY

  echo "== switch env_key mode =="
  cat >"$CODEX_HOME/envs/envkey.env" <<'ENV'
export CODEX_MODEL="demo-model"
export CODEX_MODEL_PROVIDER="acme"
export CODEX_PROVIDER_NAME="Acme"
export CODEX_PROVIDER_BASE_URL="https://api.acme.test/v1"
export CODEX_PROVIDER_WIRE_API="responses"
export CODEX_PROVIDER_ENV_KEY="OPENAI_API_KEY"
export OPENAI_API_KEY="demo-key"
ENV
  _run 'codex-switch use envkey'
  grep -q 'env_key = "OPENAI_API_KEY"' "$CODEX_HOME/config.toml" || { echo "FAIL: env_key missing"; exit 1; }
  if grep -q 'requires_openai_auth' "$CODEX_HOME/config.toml"; then
    echo "FAIL: should not mix env_key and requires_openai_auth"; exit 1
  fi

  echo "== switch custom CODEX_CONFIG_TOML with literal \\n =="
  cat >"$CODEX_HOME/envs/customtoml.env" <<'ENV'
export OPENAI_API_KEY="demo-key"
export CODEX_CONFIG_TOML='model = "demo-custom"\nmodel_provider = "acme"\npreferred_auth_method = "apikey"\n[model_providers.acme]\nname = "Acme"\nbase_url = "https://api.acme.test/v1"\nwire_api = "responses"\nrequires_openai_auth = true'
ENV
  show_out="$(_run 'codex-switch use customtoml')"
  grep -q '^model = "demo-custom"$' "$CODEX_HOME/config.toml" || { echo "FAIL: CODEX_CONFIG_TOML newline expansion failed"; exit 1; }
  grep -q '^requires_openai_auth = true$' "$CODEX_HOME/config.toml" || { echo "FAIL: CODEX_CONFIG_TOML auth missing"; exit 1; }
  echo "$show_out" | grep -q 'CODEX_MODEL *= demo-custom' || { echo "FAIL: show missing model from CODEX_CONFIG_TOML"; exit 1; }
  echo "$show_out" | grep -q 'CODEX_MODEL_PROVIDER *= acme' || { echo "FAIL: show missing provider from CODEX_CONFIG_TOML"; exit 1; }
  echo "$show_out" | grep -q 'CODEX_PROVIDER_BASE_URL *= https://api.acme.test/v1' || { echo "FAIL: show missing base_url from CODEX_CONFIG_TOML"; exit 1; }
  echo "$show_out" | grep -q 'CODEX_PREFERRED_AUTH_METHOD *= apikey' || { echo "FAIL: show missing preferred_auth_method from CODEX_CONFIG_TOML"; exit 1; }
  echo "$show_out" | grep -q 'OPENAI_API_KEY *= <已设置>' || { echo "FAIL: show missing OPENAI_API_KEY status"; exit 1; }

  echo "== show in fresh shell reads config.toml and auth.json =="
  fresh_out="$(_run 'codex-switch show')"
  echo "$fresh_out" | grep -q 'CODEX_MODEL *= demo-custom' || { echo "FAIL: fresh show missing model from config.toml"; exit 1; }
  echo "$fresh_out" | grep -q 'CODEX_MODEL_PROVIDER *= acme' || { echo "FAIL: fresh show missing provider from config.toml"; exit 1; }
  echo "$fresh_out" | grep -q 'CODEX_PROVIDER_BASE_URL *= https://api.acme.test/v1' || { echo "FAIL: fresh show missing base_url from config.toml"; exit 1; }
  echo "$fresh_out" | grep -q 'CODEX_PREFERRED_AUTH_METHOD *= apikey' || { echo "FAIL: fresh show missing preferred_auth_method from config.toml"; exit 1; }
  echo "$fresh_out" | grep -q 'OPENAI_API_KEY *= <已设置 (auth.json)>' || { echo "FAIL: fresh show missing auth.json status"; exit 1; }

  echo "== switch chatgpt =="
  _run 'codex-switch chatgpt'
  grep -q '^\[model_providers.chatgpt\]' "$CODEX_HOME/config.toml" || { echo "FAIL: chatgpt provider config missing"; exit 1; }
  grep -q 'auth_via_browser = true' "$CODEX_HOME/config.toml" || { echo "FAIL: chatgpt browser config missing"; exit 1; }
  fresh_cgpt="$(_run 'codex-switch show')"
  echo "$fresh_cgpt" | grep -q 'chatgpt (browser)' || { echo "FAIL: fresh show should detect chatgpt browser mode"; exit 1; }
  python3 - <<'PY'
import json, os
path = os.environ['CODEX_HOME'] + '/auth.json'
with open(path, 'r', encoding='utf-8') as fh:
    data = json.load(fh)
if data.get('mode') != 'browser':
    raise SystemExit('FAIL: chatgpt auth marker missing')
PY

  echo "== del foo =="
  ( echo "yes" | _run 'codex-switch del foo' )
  test ! -f "$CODEX_HOME/envs/foo.env" || { echo "FAIL: foo.env should be deleted"; exit 1; }

  rm -rf "$tmp"
  trap - EXIT
  echo
done

echo "== all pass =="
