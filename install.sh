#!/bin/bash
set -euo pipefail

[[ $(uname -s) == Darwin ]] || { echo "Требуется macOS." >&2; exit 1; }
bin="$HOME/.local/bin"
target="$bin/ipinfo"
if [[ -L "$target" ]] || { [[ -e "$target" ]] && ! grep -Fq 'Локальный HTML-отчёт GeoIPBoss для macOS.' "$target"; }; then
  echo "Уже существует $target. Установка остановлена." >&2
  exit 1
fi

has_python() {
  command -v python3 >/dev/null && python3 -c 'import sys; sys.exit(sys.version_info < (3,9))' >/dev/null 2>&1
}
if ! has_python; then
  if command -v brew >/dev/null; then
    brew install python
    hash -r
  fi
  has_python || { echo "Установите Python 3.9+ с https://www.python.org/downloads/macos/ и повторите установку." >&2; exit 1; }
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
curl -fsSL --retry 2 --max-time 60 https://raw.githubusercontent.com/Daloshka/ipinfo-mac/v1.7.0/ipinfo -o "$tmp/ipinfo"
(cd "$tmp" && echo '46daebfef6a24bffe5be1b121a30052815a324f49b6ae40a57fb1e1286c07921  ipinfo' | shasum -a 256 -c -)
python3 "$tmp/ipinfo" --help >/dev/null
mkdir -p "$bin"
install -m 755 "$tmp/ipinfo" "$target"
case ":${PATH}:" in
  *":$bin:"*) ;;
  *)
    case "${SHELL:-/bin/zsh}" in
      */zsh) rc="${ZDOTDIR:-$HOME}/.zshrc" ;;
      */bash) rc="$HOME/.bash_profile" ;;
      *) rc="" ;;
    esac
    line='export PATH="$HOME/.local/bin:$PATH"'
    if [[ -n "$rc" ]]; then
      grep -Fqx "$line" "$rc" 2>/dev/null || printf '\n%s\n' "$line" >> "$rc"
      echo 'Откройте новую вкладку терминала для обновления PATH.'
    else
      echo 'Добавьте ~/.local/bin в PATH вашей оболочки.'
    fi ;;
esac
echo 'Готово. Запуск в текущей вкладке — ~/.local/bin/ipinfo 1.1.1.1'
