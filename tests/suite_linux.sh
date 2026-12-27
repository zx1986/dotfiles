echo ">>> Running Linux Suite..."
check "No osxkeychain in .gitconfig" "! grep -q 'osxkeychain' \$TMP_HOME/.gitconfig"
check "APT commands in install script" "grep -q 'apt-get install' \$TMP_HOME/00_install_packages.sh"
check "gh in apt install list" "grep -E -q 'apt-get install.*\bgh\b' \$TMP_HOME/00_install_packages.sh"
check "pipx in apt install list" "grep -E -q 'apt-get install.*\bpipx\b' \$TMP_HOME/00_install_packages.sh"
check "neovim PPA and software-properties-common removed" "! grep -q 'neovim-ppa' \$TMP_HOME/00_install_packages.sh && ! grep -q 'software-properties-common' \$TMP_HOME/00_install_packages.sh"
check "neovim and fzf not in apt install list" "! grep -E -q 'apt-get install -y.*\b(neovim|fzf)\b' \$TMP_HOME/00_install_packages.sh"
check "Neovim official tarball downloaded" "grep -q 'nvim-linux-' \$TMP_HOME/00_install_packages.sh"
check "fzf official tarball downloaded" "grep -E -q 'fzf-.*-linux_' \$TMP_HOME/00_install_packages.sh"
check "gitleaks not in apt install list" "! grep -E -q 'apt-get install -y.*\bgitleaks\b' \$TMP_HOME/00_install_packages.sh"
check "gitleaks official tarball downloaded" "grep -E -q 'gitleaks_.*_linux_' \$TMP_HOME/00_install_packages.sh"
check "black installed via pipx" "grep -q 'pipx install black' \$TMP_HOME/00_install_packages.sh"
check "Node.js LTS installed via NodeSource" "grep -q 'deb.nodesource.com/setup_lts.x' \$TMP_HOME/00_install_packages.sh"
check "Font installation script rendered" "grep -q 'JetBrainsMono' \$TMP_HOME/after_install_fonts.sh"
check "Font version is correct" "grep -q 'version=\"v3.2.1\"' \$TMP_HOME/after_install_fonts.sh"
check "antigravity installation script is empty when offline" "[[ -z \$(chezmoi execute-template -f --init --source . --override-data-file .chezmoidata.yaml --override-data '{\"is_offline\": true, \"chezmoi\": {\"os\": \"linux\"}}' run_onchange_before_06_install_antigravity.sh.tmpl | tr -d '[:space:]') ]]"
check "spaceship installation script is empty when offline" "[[ -z \$(chezmoi execute-template -f --init --source . --override-data-file .chezmoidata.yaml --override-data '{\"is_offline\": true, \"chezmoi\": {\"os\": \"linux\"}}' run_onchange_before_25_install_spaceship.sh.tmpl | tr -d '[:space:]') ]]"
check "tmux config disables plugin auto-update when offline" "chezmoi execute-template -f --init --source . --override-data-file .chezmoidata.yaml --override-data '{\"is_offline\": true, \"chezmoi\": {\"os\": \"linux\"}}' dot_tmux.conf.local.tmpl | grep -q 'tmux_conf_update_plugins_on_launch=false'"
check "tmux config enables plugin auto-update when online" "chezmoi execute-template -f --init --source . --override-data-file .chezmoidata.yaml --override-data '{\"is_offline\": false, \"chezmoi\": {\"os\": \"linux\"}}' dot_tmux.conf.local.tmpl | grep -q 'tmux_conf_update_plugins_on_launch=true'"
check "all offline rendered shell scripts pass bash -n syntax check" "
  for f in run_*.sh.tmpl; do
    out=\$(chezmoi execute-template -f --init --source . --override-data-file .chezmoidata.yaml --override-data '{\"is_offline\": true, \"chezmoi\": {\"os\": \"linux\"}}' \"\$f\")
    if [ -n \"\$(printf '%s' \"\$out\" | tr -d '[:space:]')\" ]; then
      printf '%s\n' \"\$out\" | bash -n || { echo \"Syntax error in offline render of \$f\" >&2; exit 1; }
    fi
  done
"
check ".chezmoiignore excludes .gemini/ when offline" "chezmoi execute-template -f --init --source . --override-data-file .chezmoidata.yaml --override-data '{\"is_offline\": true, \"chezmoi\": {\"os\": \"linux\"}}' .chezmoiignore | grep -qx '.gemini/'"
