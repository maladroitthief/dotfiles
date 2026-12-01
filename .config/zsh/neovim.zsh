export PATH="$PATH:$HOME/.local/share/nvim/mason/bin:$HOME/.local/bin"
export EDITOR="nvim"
export VISUAL="nvim"

nvim() {
  if [ -n "$NVIM" ] && [ $# -eq 0 ]; then
    echo "Already inside Neovim."
    return 0
  fi

  nvim-open "$@"
}
