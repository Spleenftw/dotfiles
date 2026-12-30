set -gx fish_greeting ''
set -gx SSH_AUTH_SOCK "$HOME/.bitwarden-ssh-agent.sock"

source "$HOME/.config/fish/aliases.fish"
# Alias propres à cette machine (facultatif, hors du dépôt).
if test -f "$HOME/.bash_aliases"
    source "$HOME/.bash_aliases"
end
source "$HOME/.config/fish/functions/extract.fish"

set fish_color_normal white
set fish_color_autosuggestion grey
set fish_color_command white
set fish_color_param brblue
set fish_color_redirection green

fish_add_path --path --append "$HOME/.local/bin"
