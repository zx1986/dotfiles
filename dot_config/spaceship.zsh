# Spaceship Prompt v4 configuration (auto-loaded & precompiled by Spaceship)
# Docs: https://spaceship-prompt.sh/config/prompt/

# Prompt behavior
SPACESHIP_PROMPT_ASYNC=true
SPACESHIP_PROMPT_ADD_NEWLINE=false

# Kubernetes (v4 uses `kubectl` section with `kubectl_version` + `kubectl_context` subsections;
# disable `kubectl_version` to avoid network RPC to the cluster API server)
SPACESHIP_KUBECTL_SHOW=true
SPACESHIP_KUBECTL_VERSION_SHOW=false
SPACESHIP_KUBECTL_CONTEXT_SHOW=true

# Prompt section order (migrated from v3: `pyenv` -> `python`, `kubecontext` -> `kubectl`, added `async`)
SPACESHIP_PROMPT_ORDER=(
  time           # Time stamps section
  user           # Username section
  dir            # Current directory section
  host           # Hostname section
  git            # Git section (git_branch + git_status)
  package        # Package version
  node           # Node.js section
  ruby           # Ruby section
  python         # Python section (replaces v3 `pyenv`)
  venv           # Python virtualenv section
  golang         # Go section
  php            # PHP section
  docker         # Docker section
  aws            # AWS section
  kubectl        # Kubectl context section (replaces v3 `kubecontext`)
  terraform      # Terraform workspace section
  exec_time      # Execution time
  async          # Async jobs indicator
  line_sep       # Line break
  jobs           # Background jobs indicator
  exit_code      # Exit code section
  char           # Prompt character
)
