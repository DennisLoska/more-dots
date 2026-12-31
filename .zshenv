# T3 Code starts `zsh -ilc` without a terminal to read PATH. ~/.zshrc then starts an
# ssh-agent that nothing uses and nothing stops (262 of them on 2026-12-31).
# Real terminals still get their agent.
if [[ -o interactive && ! -t 0 ]]; then
  ssh-agent() { : }
fi
