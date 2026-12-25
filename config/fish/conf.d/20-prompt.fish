# Prompt: Starship (the only prompt framework; Tide and Pure are not used).
# Falls back to fish's built-in prompt when starship is not installed.
status is-interactive; or return

if command -q starship
    set -gx STARSHIP_CONFIG $HOME/.config/starship.toml
    starship init fish | source
end
