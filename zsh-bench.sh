#!/usr/bin/env bash
set -euo pipefail

for ((i=1; i<=5; i++)); do
  start=$(perl -MTime::HiRes -e 'print int(Time::HiRes::time() * 1000)')
  zsh -i -c exit
  end=$(perl -MTime::HiRes -e 'print int(Time::HiRes::time() * 1000)')
  echo "$((end - start)) ms"
done
