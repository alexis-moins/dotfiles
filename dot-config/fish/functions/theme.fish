function theme --argument-names variant --description 'Bascule le thème clair/sombre (GNOME, Ghostty, Alacritty, Starship)'
    # L'AppImage de Ghostty exporte GSETTINGS_BACKEND=keyfile : sans ce forçage,
    # gsettings écrit dans ~/.config/glib-2.0 et ni GNOME ni Ghostty ne le voient.
    # Celui de Homebrew passe devant dans le PATH : on prend celui du système.
    function __theme_gsettings
        env GSETTINGS_BACKEND=dconf /usr/bin/gsettings $argv
    end

    # Sans argument : inverse le thème courant.
    if test -z "$variant"
        if test (__theme_gsettings get org.gnome.desktop.interface color-scheme) = "'prefer-light'"
            set variant dark
        else
            set variant light
        end
    end

    switch $variant
        case light
            # Ghostty suit color-scheme (theme = light:...,dark:...).
            __theme_gsettings set org.gnome.desktop.interface color-scheme prefer-light
            sed -i 's!themes/rose-pine-moon!themes/rose-pine-dawn!g' ~/.config/alacritty/alacritty.toml
            sed -i 's!palette = "rose-pine-moon"!palette = "rose-pine-dawn"!g' ~/.config/starship.toml
        case dark
            __theme_gsettings set org.gnome.desktop.interface color-scheme prefer-dark
            sed -i 's!themes/rose-pine-dawn!themes/rose-pine-moon!g' ~/.config/alacritty/alacritty.toml
            sed -i 's!palette = "rose-pine-dawn"!palette = "rose-pine-moon"!g' ~/.config/starship.toml
        case '*'
            echo "theme: variant must be one of 'light' or 'dark'" >&2
            return 1
    end
end
