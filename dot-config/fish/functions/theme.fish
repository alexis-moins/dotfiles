function theme --argument-names variant --description 'Bascule le thème clair/sombre (GNOME, Ghostty, Alacritty, Starship)'
    # Sans argument : inverse le thème courant.
    if test -z "$variant"
        if test (gsettings get org.gnome.desktop.interface color-scheme) = "'prefer-light'"
            set variant dark
        else
            set variant light
        end
    end

    switch $variant
        case light
            # Ghostty suit color-scheme (theme = light:...,dark:...).
            gsettings set org.gnome.desktop.interface color-scheme prefer-light
            sed -i 's!themes/rose-pine-moon!themes/rose-pine-dawn!g' ~/.config/alacritty/alacritty.toml
            sed -i 's!palette = "rose-pine-moon"!palette = "rose-pine-dawn"!g' ~/.config/starship.toml
        case dark
            gsettings set org.gnome.desktop.interface color-scheme prefer-dark
            sed -i 's!themes/rose-pine-dawn!themes/rose-pine-moon!g' ~/.config/alacritty/alacritty.toml
            sed -i 's!palette = "rose-pine-dawn"!palette = "rose-pine-moon"!g' ~/.config/starship.toml
        case '*'
            echo "theme: variant must be one of 'light' or 'dark'" >&2
            return 1
    end
end
