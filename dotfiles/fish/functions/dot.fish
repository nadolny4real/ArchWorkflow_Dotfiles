function dot --description "Comandos do dotctl"
    set -l repo "$HOME/dotctl"
    if set -q DOTFILES_REPO
        set repo "$DOTFILES_REPO"
    end

    if test -x "$HOME/.local/bin/dot"
        command "$HOME/.local/bin/dot" $argv
        return $status
    end

    if test -x "$repo/dot"
        command "$repo/dot" $argv
        return $status
    end

    echo "dot: script não encontrado. Defina DOTFILES_REPO ou clone em ~/dotctl." >&2
    return 1
end
