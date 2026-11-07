function setwall --description "Fond d’écran et palette pywal commune"
    if test (count $argv) -gt 0
        "$HOME/.local/bin/dotfiles-wallpaper" $argv
    else
        "$HOME/.local/bin/dotfiles-wallpaper" --random
    end
end
