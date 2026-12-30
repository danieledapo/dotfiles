#
# ~/.config/fish/config.fish
#

#
# Utilities
#
function cb --description "Copy a file's contents to the clipboard"
    fish_clipboard_copy < $argv[1]
end

#
# Environment
#

set -x EDITOR nvim

set -x PATH "$HOME/.local/bin" "$HOME/.cargo/bin" $PATH

#
# UI
#
fish_config theme choose catppuccin-frappe --color-theme=dark

#
# zoxide
#
zoxide init fish | source

#
# Direnv
#
direnv hook fish | source

if test (uname) = Darwin
    alias o open
else
    alias o xdg-open
end
