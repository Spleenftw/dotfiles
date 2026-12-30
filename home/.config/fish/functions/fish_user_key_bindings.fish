function fish_user_key_bindings
    # Raccourcis du paquet Debian fzf, sinon ceux du plugin fzf.fish.
    if functions -q fzf_key_bindings
        fzf_key_bindings
    else if functions -q fzf_configure_bindings
        fzf_configure_bindings
    end
end
