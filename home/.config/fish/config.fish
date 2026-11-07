set -gx fish_greeting ''
fish_add_path --path "$HOME/.local/bin"
set -gx SSH_AUTH_SOCK "$HOME/.bitwarden-ssh-agent.sock"
source "$HOME/.config/fish/functions/extract.fish"
set fish_color_normal white
set fish_color_autosuggestion grey
set fish_color_command white
set fish_color_param brblue
set fish_color_redirection green
if status is-interactive
    source "$HOME/.config/fish/aliases.fish"
end
