#!/usr/bin/env bash
# Do not print key material even when an assertion fails.
set -eu
source "$(dirname "$0")/../install-platform.sh"
test_python=$(command -v python || command -v python3)
validate() { "$test_python" -c 'import sys, base64; s=sys.stdin.buffer.read().strip(); assert len(s)==44 and len(base64.b64decode(s, altchars=b"-_", validate=True))==32'; }
python3() { "$test_python" "$@"; }
generate_fernet_key | validate
(
    a=$(generate_secret); b=$(generate_secret)
    [[ $a =~ ^[a-f0-9]{64}$ && $b =~ ^[a-f0-9]{64}$ && $a != "$b" ]]
    openssl() { printf 'short'; }; c=$(generate_secret); [[ $c =~ ^[a-f0-9]{64}$ ]]
    python3() { return 1; }; if generate_secret >/dev/null; then exit 1; fi
    python3() { printf 'invalid'; }; if generate_secret >/dev/null; then exit 1; fi
)
python3() { return 127; }
a=$(generate_fernet_key); b=$(generate_fernet_key)
[[ $a != "$b" ]]; printf '%s' "$a" | validate
openssl() { return 1; }
if generate_fernet_key >/dev/null; then exit 1; fi
openssl() { echo not-a-key; }
if generate_fernet_key >/dev/null; then exit 1; fi
printf 'OK: native and fallback Fernet keys decode to 32 bytes; invalid generators rejected\n'
