# delta (pager de git) suit le thème clair/sombre du terminal : fish renseigne
# fish_terminal_color_theme au premier prompt puis à chaque changement de thème.
status is-interactive || exit

function __delta_follow_theme --on-variable fish_terminal_color_theme
    switch "$fish_terminal_color_theme"
        case light
            set -gx DELTA_FEATURES +grayscale-light
        case '*'
            set -gx DELTA_FEATURES +grayscale-dark
    end
end
