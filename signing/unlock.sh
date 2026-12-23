#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
umask 077
rm -f debug.keystore
KP=$(printf '%s' "${KEYSTONE_PASS:-}" | tr -d '[:space:]`')
if [[ -z "$KP" ]]; then
  echo "::error::KEYSTONE_PASS is required for Android signing" >&2
  exit 1
fi
expected=$(tr -d '[:space:]' < signing/keystone.sha256)
[[ "$expected" =~ ^([A-F0-9]{2}:){31}[A-F0-9]{2}$ ]]
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
enc=signing/keystone.keystore.enc
if [[ ! -f "$enc" ]]; then
  enc="$tmp/key.enc"
  curl -fsSL --retry 3 -o "$enc" \
    https://raw.githubusercontent.com/duffpowell-commits/godot-game-starter/112b66ecc537306b810a1895f0b094a7e30fb983/signing/keystone.keystore.enc
fi
KP="$KP" openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 -in "$enc" -out "$tmp/key" -pass env:KP
actual=$(keytool -exportcert -alias androiddebugkey -keystore "$tmp/key" -storepass android |
  openssl x509 -inform DER -noout -fingerprint -sha256)
if [[ "${actual#*=}" != "$expected" ]]; then
  echo "::error::Keystone certificate fingerprint mismatch" >&2
  exit 1
fi
mv "$tmp/key" debug.keystore
