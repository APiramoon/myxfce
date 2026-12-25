# Prompt: Starship when installed. Without it, zsh keeps its own default prompt.
if (( $+commands[starship] )); then
  export STARSHIP_CONFIG="$HOME/.config/starship.toml"
  eval "$(starship init zsh)"
fi
