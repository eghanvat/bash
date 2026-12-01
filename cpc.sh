cpc() {
  local cmd out clip
  cmd=$(HISTTIMEFORMAT= history 2 | head -1 | sed 's/^ *[0-9]* *//')
  out=$(eval "$cmd" 2>&1)
  if command -v wl-copy >/dev/null; then
    clip="wl-copy"
  elif command -v xclip >/dev/null; then
    clip="xclip -selection clipboard"
  else clip="xsel -ib"; fi
  printf '$ %s\n%s\n' "$cmd" "$out" | $clip
  printf '$ %s\n%s\n' "$cmd" "$out"
}
