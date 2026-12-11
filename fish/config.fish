function just_booted
    set uptime_seconds (cat /proc/uptime | cut -d' ' -f1 | cut -d'.' -f1)
    test $uptime_seconds -lt 200
end

function set_xdg_default_app
    set -l TYPE $argv[1]
    set -l APP $argv[2]
    set -l CHECK (xdg-settings check "$TYPE" "$APP")
    if [ "$CHECK" = 'no' ]
        xdg-settings set "$TYPE" "$APP"
    end
end

function mime_app_available
    set -l MIME_TYPE $argv[1]
    set -l APP $argv[2]
    # Apparently, the xdg-mime command can't be used to do this. How disappointing is that?
    for FILE in $HOME/.config/mimeapps.list $HOME/.local/share/applications/mimeinfo.cache /usr/share/applications/mimeinfo.cache /usr/local/share/applications/mimeapps.list /usr/share/applications/mimeapps.list
        if test -f "$FILE"
            if grep -q -E "^$MIME_TYPE=.*$APP" "$FILE"
                return 0
            end
        end
    end
    return 1
end

function set_xdg_default_app_for_mimetime
    set -l MIME_TYPE $argv[1]
    set -l APP $argv[2]
    set -l CURRENT_APP (xdg-mime query default "$MIME_TYPE")
    if ! mime_app_available "$MIME_TYPE" "$APP"
        return # abort if app not available (otherwise it will silently set some weird default and overwrite previous settings!)
    end
    if test -z "$CURRENT_APP" -o "$CURRENT_APP" != "$APP"
        xdg-mime default "$APP" "$MIME_TYPE"
    end
end

function set_xdg_default_apps
    if command -v xdg-settings >/dev/null
        if test -z "$BROWSER"
            set_xdg_default_app 'default-web-browser' 'org.mozilla.firefox.desktop'
            set_xdg_default_app 'default-web-browser' 'com.brave.Browser.desktop'
        end
    end
    if command -v xdg-mime >/dev/null
        set_xdg_default_app_for_mimetime 'application/pdf'           'org.pwmt.zathura.desktop'
        set_xdg_default_app_for_mimetime 'image/jpeg'                'nsxiv-rifle.desktop'
        set_xdg_default_app_for_mimetime 'image/png'                 'nsxiv-rifle.desktop'
        set_xdg_default_app_for_mimetime 'x-scheme-handler/http'     'com.brave.Browser.desktop'
        set_xdg_default_app_for_mimetime 'x-scheme-handler/https'    'com.brave.Browser.desktop'
        set_xdg_default_app_for_mimetime 'text/html'                 'com.brave.Browser.desktop'
    end
end


#############################################################
# print number of lines of output after executing a command #
#############################################################

# TODO: make this work
# https://unix.stackexchange.com/questions/518068/automatically-print-number-of-lines-of-command-line-output

# function fish_command_line_counter -e fish_preexec
    # commandline -a ' | tee /proc/self/fd/2 | wc -l'
    # commandline -f end-of-line
# end



#############################################################

function in_X
    set -q DISPLAY
end

function set_color_theme

    # change colors for virtual console
    set_tty_colors gruvbox

    # modify the terminal's 256 color palette to use the gruvbox theme
    set -l GRUVBOX_SCRIPT ~/.vim/bundle/gruvbox/gruvbox_256palette.sh
    if test -f $GRUVBOX_SCRIPT
        bash $GRUVBOX_SCRIPT
    end

    # change colors of ls
    # eval (dircolors -c LS_COLORS)
    if test -f ~/.dircolors
        set -x LS_COLORS (bash -c 'eval `dircolors ~/.dircolors`; echo $LS_COLORS')
    end

end

# show error exit status after each command
function setup_exit_status_printing
    function postcmd --on-event fish_postexec
        switch $status
            case 0
                true
            case '*'
                set last_status $status
                echo
                set_color --bold $fish_my_color_red
                printf "%"$COLUMNS"s" "[ Exit status: $last_status ] "
                set_color normal
        end
    end
end

function eval_keychain_on_some_hosts
    function keychain_start
        for key in ~/.ssh/id_*
            if test -f "$key"
                string match -q "*.pub" -- "$key"; and continue
                eval (command keychain --eval --quiet --timeout 201000 "$key")
            end
        end
    end
    if command -v keychain >/dev/null
        set -l host_where_to_start_keychain_automatically 'falbala' 'mimir' 'frey' 'nott'
        if contains -- $hostname $host_where_to_start_keychain_automatically
            keychain_start
        end
    end
end

function fix_network_if_offline
    if not ping -c 1 8.8.8.8 >/dev/null 2>&1
        if read_confirm "We're offline. Fix network? "
            set -l script "$HOME/src-projects/dotfiles/i3/bin/fix-network.sh"
            if test -f "$script"
                eval "$script"
            else
                echo "WARNING: $script not found!"
            end
        else
            false
        end
    end
end

function pull_dotfiles_etc
    if read_confirm 'Pull dotfiles etc? '
        for dir in "$HOME/src-projects/dotfiles" "$HOME/src-projects/shellscripts"
            if test -d "$dir"
                echo "Pulling " (basename "$dir") "..."
                pushd "$dir"
                git pull
                popd
            else
                echo "WARNING: " (basename "$dir") " not found!"
            end
        end
    end
end

function load_abbreviations
    source $HOME/.config/fish/abbr.fish
    if test -f $HOME/.config/fish/abbr.local.fish
        source $HOME/.config/fish/abbr.local.fish
    end
end

function load_environment
    source $HOME/.config/fish/environment.fish
end

function configure_fish_command_timer
    set -x fish_command_timer_enabled      1
    set -x fish_command_timer_color        $fish_my_color_gray_middle
    set -x fish_command_timer_time_format  '%b %d %I:%M%p'
end

function configure_thefuck
    # correct typos the fun way
    # https://github.com/nvbn/thefuck
    if command -v thefuck >/dev/null
        eval (thefuck --alias) # (does not work, so i added the function manually)
    end
end

function alias_hub
    if command -v hub >/dev/null
        alias git hub
    end
end

function load_pyenv
    if command -v pyenv >/dev/null
        pyenv init - | source
    end
end


function source_sdkman
    if test -f "$HOME/.sdkman/bin/sdkman-init.sh"
        source "$HOME/.sdkman/bin/sdkman-init.sh"
    end
end

function source_asdf_version_manager
    if test -f ~/.asdf/asdf.fish
        source ~/.asdf/asdf.fish
    end
end

function active_mise
    if test -f $HOME/.local/bin/mise
        $HOME/.local/bin/mise activate fish | source
    else if test -f /usr/bin/mise
        /usr/bin/mise activate fish | source
    end
end


#############################################################

set fish_greeting "" # don't show welcome message

load_environment

if status --is-interactive
    load_abbreviations
    active_mise
end

if status --is-interactive; and status --is-login
    alias_hub
    load_pyenv
    # source_sdkman # doesn't work for fish
    set_color_theme
    source_asdf_version_manager
    setup_exit_status_printing
    configure_fish_command_timer
    # configure_thefuck
end

if status --is-login; and just_booted; and in_X
    set_xdg_default_apps # this takes rather long
end

if status --is-interactive;
    if in_X
        eval_keychain_on_some_hosts
    else if just_booted
        # something starts ssh-agent before I start my window manager, I don't know what, so let's get rid of the password prompt like this:
        pkill ssh-agent
    end
end

if status --is-interactive; and status --is-login; and just_booted; and not in_X
    sleep 1; fix_network_if_offline; and pull_dotfiles_etc
end


if test -f '/usr/share/doc/git-extras/git-extras.fish'
    source '/usr/share/doc/git-extras/git-extras.fish'
end
