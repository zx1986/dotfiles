#!/usr/bin/env bats

@test "Zsh starts without errors" {
  run zsh -i -c "exit"
  [ "$status" -eq 0 ]
  [ "$output" = "" ]
}

@test "Spaceship theme is loaded" {
  run zsh -i -c "typeset -f spaceship_prompt > /dev/null && ([[ -n \$SPACESHIP_VERSION ]] || [[ -n \$SPACESHIP_ROOT ]]) && echo 'found'"
  [ "$status" -eq 0 ]
  [[ "$output" == *"found"* ]]
}

@test "Core aliases are available and mapped correctly (g, k)" {
  run zsh -i -c "[[ \"\$(alias g)\" == \"g=git\" ]] && echo 'found'"
  [ "$status" -eq 0 ]
  [[ "$output" == *"found"* ]]
  if command -v kubectl >/dev/null 2>&1; then
    run zsh -i -c "[[ \"\$(alias k)\" == \"k=kubectl\" ]] && echo 'found'"
    [ "$status" -eq 0 ]
    [[ "$output" == *"found"* ]]
  fi
}

@test "Zsh completions are available (git, kubectl)" {
  run zsh -i -c "[[ \"\$(whence -w _git)\" == \"_git: function\" ]] && echo 'found'"
  [ "$status" -eq 0 ]
  [[ "$output" == *"found"* ]]
  if command -v kubectl >/dev/null 2>&1; then
    run zsh -i -c "[[ \"\$(whence -w _kubectl)\" == \"_kubectl: function\" ]] && echo 'found'"
    [ "$status" -eq 0 ]
    [[ "$output" == *"found"* ]]
  fi
}

@test "Right prompt (RPROMPT) is empty" {
  run zsh -i -c "echo \"\$RPROMPT\""
  [ "$status" -eq 0 ]
  [ "$output" = "" ]
}

@test "git config has correct user email" {
  run git config --get user.email
  [ "$status" -eq 0 ]
  [ "$output" = "zx1986@gmail.com" ]
}

@test "ssh key id_ed25519 exists" {
  [ -f "$HOME/.ssh/id_ed25519" ]
}

@test "ssh key id_ed25519 has correct permissions" {
  if [[ "$OSTYPE" == "linux-gnu"* ]]; then
    run stat -c "%a" "$HOME/.ssh/id_ed25519"
    [ "$output" = "600" ]
  fi
}

@test "neovim is installed and version is 0.9+" {
  run nvim --version
  [ "$status" -eq 0 ]
  # Check for 0.9 or 0.10 or 0.11+ etc.
  [[ "$output" =~ "NVIM v0."([9]|[1-9][0-9]) ]]
}

@test "tree is available" {
  run command -v tree
  [ "$status" -eq 0 ]
}

@test "ag is available" {
  run command -v ag
  [ "$status" -eq 0 ]
}

@test "tmux is available" {
  run command -v tmux
  [ "$status" -eq 0 ]
}

@test "tmux plugins are installed" {
  # Check for at least one default plugin from dot_tmux.conf.local.tmpl
  [ -d "$HOME/.tmux/plugins/tmux-sensible" ]
}

@test "fzf keybindings are loaded" {
  run zsh -i -c "typeset -f fzf-history-widget > /dev/null && echo 'found'"
  [ "$status" -eq 0 ]
  [[ "$output" == *"found"* ]]
}

@test "delta is available and version is 0.18+" {
  run delta --version
  [ "$status" -eq 0 ]
  [[ "$output" =~ "delta 0."(1[8-9]|[2-9][0-9]) ]]
}

@test "gh CLI is available" {
  run command -v gh
  [ "$status" -eq 0 ]
}

@test "black is available" {
  run zsh -i -c "black --version"
  [ "$status" -eq 0 ]
}

@test "antigravity-cli availability matches mode" {
  if [[ "${OFFLINE_MODE:-0}" = "1" ]]; then
    run zsh -i -c "command -v agy"
    [ "$status" -ne 0 ]
  else
    run zsh -i -c "command -v agy"
    [ "$status" -eq 0 ]
  fi
}

@test "codegraph availability matches mode" {
  if [[ "${OFFLINE_MODE:-0}" = "1" ]]; then
    run zsh -i -c "command -v codegraph"
    [ "$status" -ne 0 ]
  else
    run command -v codegraph
    [ "$status" -eq 0 ]
  fi
}

@test "asdf and .gemini are absent (offline mode)" {
  if [[ "${OFFLINE_MODE:-0}" != "1" ]]; then
    skip "offline-only check"
  fi
  run zsh -i -c "command -v asdf"
  [ "$status" -ne 0 ]
  [ ! -d "$HOME/.asdf" ]
  [ ! -d "$HOME/.gemini" ]
}

@test "antigravity skills.json mounts ~/.agents/skills (online mode)" {
  if [[ "${OFFLINE_MODE:-0}" = "1" ]]; then
    skip "AI tools are excluded in offline mode"
  fi
  [ -f "$HOME/.gemini/config/skills.json" ]
  run grep -q "~/.agents/skills" "$HOME/.gemini/config/skills.json"
  [ "$status" -eq 0 ]
}

@test "curated agent skills are installed (online mode)" {
  if [[ "${OFFLINE_MODE:-0}" = "1" ]]; then
    skip "AI tools are excluded in offline mode"
  fi
  [ -d "$HOME/.agents/skills/tdd" ] || [ -d "$HOME/.gemini/config/skills/tdd" ]
  [ -d "$HOME/.agents/skills/find-skills" ] || [ -d "$HOME/.gemini/config/skills/find-skills" ]
}

@test "tmux offline config disables plugin auto-update (offline mode)" {
  if [[ "${OFFLINE_MODE:-0}" != "1" ]]; then
    skip "offline-only check"
  fi
  grep -q 'tmux_conf_update_plugins_on_launch=false' "$HOME/.tmux.conf.local"
  grep -q 'tmux_conf_update_plugins_on_reload=false' "$HOME/.tmux.conf.local"
}

@test "chezmoi config persists is_offline = true (offline mode)" {
  if [[ "${OFFLINE_MODE:-0}" != "1" ]]; then
    skip "offline-only check"
  fi
  [ -f "$HOME/.config/chezmoi/chezmoi.toml" ]
  grep -q 'is_offline = true' "$HOME/.config/chezmoi/chezmoi.toml"
}

@test "NvChad, Lazy plugins, Treesitter parsers, and Mason LSPs are installed offline" {
  if [[ "${OFFLINE_MODE:-0}" != "1" ]]; then
    skip "offline-only check"
  fi
  [ -f "$HOME/.config/nvim/init.lua" ]
  [ -d "$HOME/.local/share/nvim/lazy" ]
  for parser in vim lua vimdoc html css; do
    find "$HOME/.local/share/nvim" -path "*/parser/${parser}.so" | grep -q .
  done
  run "$HOME/.local/share/nvim/mason/bin/lua-language-server" --version
  [ "$status" -eq 0 ]
  run "$HOME/.local/share/nvim/mason/bin/stylua" --version
  [ "$status" -eq 0 ]
  run "$HOME/.local/share/nvim/mason/bin/prettier" --version
  [ "$status" -eq 0 ]
  [ -x "$HOME/.local/share/nvim/mason/bin/vscode-html-language-server" ]
  [ -x "$HOME/.local/share/nvim/mason/bin/vscode-css-language-server" ]
}

@test "JetBrainsMono Nerd Font is installed (offline mode)" {
  if [[ "${OFFLINE_MODE:-0}" != "1" ]]; then
    skip "offline-only check"
  fi
  [ -d "$HOME/.local/share/fonts/JetBrainsMono" ]
}

@test "No broken symlinks in home dotfiles" {
  if [[ "${OFFLINE_MODE:-0}" != "1" ]]; then
    skip "offline-only check"
  fi
  [ -L "$HOME/.tmux.conf" ]
  [ -e "$HOME/.tmux.conf" ]
  for link in "$HOME"/.z*; do
    if [ -L "$link" ]; then
      [ -e "$link" ]
    fi
  done
}
