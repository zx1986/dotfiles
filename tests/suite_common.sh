echo ">>> Running Common Suite..."
check ".gitconfig rendered" "[[ -f \$TMP_HOME/.gitconfig ]]"
check ".gitmessage rendered" "[[ -f \$TMP_HOME/.gitmessage ]]"
check ".zshrc rendered" "[[ -f \$TMP_HOME/.zshrc ]]"
check ".zshrc contains fzf_shell_paths" "grep -q 'fzf_shell_paths' \$TMP_HOME/.zshrc"
# Add some checks for directories we expect to exist
check ".tmux.conf.local exists" "[[ -f \$TMP_HOME/.tmux.conf.local ]]"
check "antigravity installation script rendered" "[[ -f \$TMP_HOME/06_install_antigravity.sh ]]"
check "all non-empty rendered run scripts start with a valid shebang (#!)" "(
  for f in run_*.sh.tmpl; do
    target=\$(echo \"\$f\" | sed -E 's/^run_(once|onchange|always)_(before_)?//; s/\.tmpl\$//')
    if [ -s \"\$TMP_HOME/\$target\" ]; then
      head -n 1 \"\$TMP_HOME/\$target\" | grep -q '^#!/' || exit 1
    fi
  done
)"
check "antigravity installation script installs superpowers" "grep -q 'obra/superpowers' \$TMP_HOME/06_install_antigravity.sh"
check "antigravity installation script installs ponytail" "grep -q 'DietrichGebert/ponytail' \$TMP_HOME/06_install_antigravity.sh"
check "antigravity installation script does not install mattpocock/skills as plugin" "! grep -q 'mattpocock/skills' \$TMP_HOME/06_install_antigravity.sh"
check "ai_tools installation script rendered" "[[ -f \$TMP_HOME/07_install_ai_tools.sh ]]"
check "ai_tools script installs codegraph" "grep -q '@colbymchenry/codegraph' \$TMP_HOME/07_install_ai_tools.sh"
check "ai_tools script configures codegraph MCP" "grep -q 'codegraph install --yes' \$TMP_HOME/07_install_ai_tools.sh"
check "ai_tools script installs neovim npm" "grep -q 'neovim' \$TMP_HOME/07_install_ai_tools.sh"
check "ai_tools script syncs mattpocock/skills via npx skills" "grep -q 'npx -y skills add \"mattpocock/skills\" -g -a antigravity-cli -s' \$TMP_HOME/07_install_ai_tools.sh"
check "ai_tools script syncs vercel-labs/skills via npx skills" "grep -q 'npx -y skills add \"vercel-labs/skills\" -g -a antigravity-cli -s' \$TMP_HOME/07_install_ai_tools.sh"
check "ai_tools script syncs tt-a1i/archify via npx skills" "grep -q 'npx -y skills add \"tt-a1i/archify\" -g -a antigravity-cli -s' \$TMP_HOME/07_install_ai_tools.sh"
# check "ai_tools script syncs backnotprop/pstack via npx skills" "grep -q 'npx -y skills add \"backnotprop/pstack\" -g -a antigravity-cli -s' \$TMP_HOME/07_install_ai_tools.sh"
# check "ai_tools script installs renamed pstack-tdd skill" "grep -q -- '--rename \"pstack-tdd\"' \$TMP_HOME/07_install_ai_tools.sh"
# check "ai_tools script installs renamed pstack-teach skill" "grep -q -- '--rename \"pstack-teach\"' \$TMP_HOME/07_install_ai_tools.sh"
check "ai_tools script prunes unlisted skills" "grep -q 'npx -y skills remove -g -s' \$TMP_HOME/07_install_ai_tools.sh"
check ".zshrc does not reference asdf" "! grep -q 'asdf' \$TMP_HOME/.zshrc"
check ".zshrc does not source omz-kube-ps1.plugin.zsh" "! grep -q 'omz-kube-ps1' \$TMP_HOME/.zshrc"
check ".zshrc guards compinit behind compdef check" "grep -q 'functions\[compdef\]' \$TMP_HOME/.zshrc"
check ".zshrc defines ZSH_CACHE_DIR" "grep -q 'ZSH_CACHE_DIR=' \$TMP_HOME/.zshrc"
check ".zshrc does not define kubectl lazy-load wrapper" "! grep -q '^  kubectl()' \$TMP_HOME/.zshrc"
check "omz-git plugin does not call git version" "! grep -q 'git version' \$TMP_HOME/.config/zsh/parts/omz-git.plugin.zsh"
check "spaceship v4 config rendered" "[[ -f \$TMP_HOME/.config/spaceship.zsh ]]"
check "spaceship install script rendered with pinned version" "[[ -f \$TMP_HOME/25_install_spaceship.sh ]] && grep -q 'v4.22.7' \$TMP_HOME/25_install_spaceship.sh"
check "spaceship config enables async and kubectl without version RPC" "grep -q '^SPACESHIP_PROMPT_ASYNC=true' \$TMP_HOME/.config/spaceship.zsh && grep -q '^SPACESHIP_KUBECTL_SHOW=true' \$TMP_HOME/.config/spaceship.zsh && grep -q '^SPACESHIP_KUBECTL_VERSION_SHOW=false' \$TMP_HOME/.config/spaceship.zsh"
check "spaceship config avoids deprecated v3 kubecontext/pyenv sections" "! grep -Eq '^[[:space:]]+(kubecontext|pyenv)([[:space:]]|\$)' \$TMP_HOME/.config/spaceship.zsh"
check ".zshrc sources standalone spaceship v4" "grep -q 'spaceship-prompt/spaceship.zsh' \$TMP_HOME/.zshrc"
check ".zpreztorc does not load contrib-prompt" "! grep -q 'contrib-prompt' \$TMP_HOME/.zpreztorc"
check "agy skills.json rendered" "[[ -f \$TMP_HOME/.gemini/config/skills.json ]]"
check "agy skills.json mounts ~/.agents/skills" "grep -q '~/.agents/skills' \$TMP_HOME/.gemini/config/skills.json"
check ".codegraph directory is ignored by chezmoi" "[[ ! -d \$TMP_HOME/.codegraph ]]"
check ".github directory is ignored by chezmoi" "[[ ! -d \$TMP_HOME/.github ]]"
check ".githooks directory is ignored by chezmoi" "[[ ! -d \$TMP_HOME/.githooks ]]"
check "AGENTS.md is ignored by chezmoi" "[[ ! -f \$TMP_HOME/AGENTS.md ]]"
check "no private keys tracked in repository" "bash scripts/check_private_keys.sh --tracked"
check "make init and update enable git hooks" "grep -q '^init:.*install-hooks' Makefile && grep -q '^update:.*install-hooks' Makefile"
check "private key scanner blocks key filenames and headers" "(
  mkdir -p \"\$TMP_HOME/key-scan-test\" &&
  touch \"\$TMP_HOME/key-scan-test/id_ed25519\" &&
  printf '%s %s %s\n' '-----BEGIN' 'OPENSSH PRIVATE' 'KEY-----' > \"\$TMP_HOME/key-scan-test/innocent.txt\" &&
  echo 'just normal text' > \"\$TMP_HOME/key-scan-test/clean.txt\" &&
  ! bash scripts/check_private_keys.sh --file \"\$TMP_HOME/key-scan-test/id_ed25519\" 2>/dev/null &&
  ! bash scripts/check_private_keys.sh --file \"\$TMP_HOME/key-scan-test/innocent.txt\" 2>/dev/null &&
  bash scripts/check_private_keys.sh --file \"\$TMP_HOME/key-scan-test/clean.txt\"
)"
check "global .gitignore ignores .codegraph/" "grep -qx '.codegraph/' \$TMP_HOME/.gitignore"
check "global .gitignore ignores .archify/" "grep -qx '.archify/' \$TMP_HOME/.gitignore"
check "Makefile exposes update-ai in help" "make help | grep -q 'update-ai'"
check "make update-ai updates npm globals, npx skills, and agy plugins" "
  mkdir -p \"\$TMP_HOME/mock-bin\" &&
  printf '#!/bin/sh\necho \"npm \$*\" >> \"\$HOME/update-ai.log\"\n' > \"\$TMP_HOME/mock-bin/npm\" &&
  printf '#!/bin/sh\necho \"npx \$*\" >> \"\$HOME/update-ai.log\"\n' > \"\$TMP_HOME/mock-bin/npx\" &&
  printf '#!/bin/sh\necho \"agy \$*\" >> \"\$HOME/update-ai.log\"\n' > \"\$TMP_HOME/mock-bin/agy\" &&
  printf '#!/bin/sh\necho \"codegraph \$*\" >> \"\$HOME/update-ai.log\"\n' > \"\$TMP_HOME/mock-bin/codegraph\" &&
  chmod +x \"\$TMP_HOME/mock-bin/npm\" \"\$TMP_HOME/mock-bin/npx\" \"\$TMP_HOME/mock-bin/agy\" \"\$TMP_HOME/mock-bin/codegraph\" &&
  PATH=\"\$TMP_HOME/mock-bin:\$PATH\" HOME=\"\$TMP_HOME\" make update-ai >/dev/null &&
  grep -q 'npm install -g @colbymchenry/codegraph@latest neovim@latest' \"\$TMP_HOME/update-ai.log\" &&
  grep -q 'codegraph install --refresh' \"\$TMP_HOME/update-ai.log\" &&
  grep -q 'npx -y skills update -g -y' \"\$TMP_HOME/update-ai.log\" &&
  grep -q 'agy plugin install https://github.com/obra/superpowers' \"\$TMP_HOME/update-ai.log\" &&
  grep -q 'agy plugin install https://github.com/DietrichGebert/ponytail' \"\$TMP_HOME/update-ai.log\"
"
check "Makefile exposes update-nvim in help" "make help | grep -q 'update-nvim'"
check "make update-nvim updates Lazy.nvim plugins and Mason registries" "
  mkdir -p \"\$TMP_HOME/mock-bin\" \"\$TMP_HOME/.config/nvim\" &&
  : > \"\$TMP_HOME/.config/nvim/init.lua\" &&
  printf '#!/bin/sh\necho \"nvim \$*\" >> \"\$HOME/update-nvim.log\"\n' > \"\$TMP_HOME/mock-bin/nvim\" &&
  chmod +x \"\$TMP_HOME/mock-bin/nvim\" &&
  PATH=\"\$TMP_HOME/mock-bin:\$PATH\" HOME=\"\$TMP_HOME\" make update-nvim >/dev/null &&
  grep -q 'nvim --headless +Lazy! sync +qa' \"\$TMP_HOME/update-nvim.log\" &&
  grep -q 'nvim --headless +MasonUpdate +qa' \"\$TMP_HOME/update-nvim.log\"
"
