#!/bin/bash

FILES_LOCAL_TO_BUMP=( playlists/*/* )


#https://unix.stackexchange.com/users/alexkli Alexander Klimetschek you a reall one.
# Renders a text based list of options that can be selected by the
# user using up, down and enter keys and returns the chosen option.
#
#   Arguments   : list of options, maximum of 256
#                 "opt1" "opt2" ...
#   Return value: selected index (0 for opt1, 1 for opt2 ...)
function select_option {

    # little helpers for terminal print control and key input
    ESC=$( printf "\033")
    cursor_blink_on()  { printf "$ESC[?25h"; }
    cursor_blink_off() { printf "$ESC[?25l"; }
    cursor_to()        { printf "$ESC[$1;${2:-1}H"; }
    print_option()     { printf "   $1 "; }
    print_selected()   { printf "  $ESC[7m $1 $ESC[27m"; }
    get_cursor_row()   { IFS=';' read -sdR -p $'\E[6n' ROW COL; echo ${ROW#*[}; }
    key_input()        { read -s -n3 key 2>/dev/null >&2
                         if [[ $key = $ESC[A ]]; then echo up;    fi
                         if [[ $key = $ESC[B ]]; then echo down;  fi
                         if [[ $key = ""     ]]; then echo enter; fi; }

    # initially print empty new lines (scroll down if at bottom of screen)
    for opt; do printf "\n"; done

    # determine current screen position for overwriting the options
    local lastrow=`get_cursor_row`
    local startrow=$(($lastrow - $#))

    # ensure cursor and input echoing back on upon a ctrl+c during read -s
    trap "cursor_blink_on; stty echo; printf '\n'; exit" 2
    cursor_blink_off

    local selected=0
    while true; do
        # print options by overwriting the last lines
        local idx=0
        for opt; do
            cursor_to $(($startrow + $idx))
            if [ $idx -eq $selected ]; then
                print_selected "$opt"
            else
                print_option "$opt"
            fi
            ((idx++))
        done

        if [[ -n $SONG_ARG_CHOOSE ]]; then
            break
        fi

        # user key control
        case `key_input` in
            enter) break;;
            up)    ((selected--));
                   if [ $selected -lt 0 ]; then selected=$(($# - 1)); fi;;
            down)  ((selected++));
                   if [ $selected -ge $# ]; then selected=0; fi;;
        esac
    done

    # cursor position back to normal
    cursor_to $lastrow
    printf "\n"
    cursor_blink_on

    return $selected
}

function song_selection {
    clear

    echo " "
    echo "-----------------------------------"
    echo "Select song..."
    if [[ -z $SONG_ARG_CHOOSE ]]; then
        if [[ ${#FILES_LOCAL_TO_BUMP[@]} == 0 ]]; then
            echo "File not found!"
        else
            options=( "${FILES_LOCAL_TO_BUMP[@]}" )
        fi
    else
        if [[ ${#found_song[@]} == 0 ]]; then
            echo "File not found!"
        else
            options=("${found_song[@]}")
        fi
    fi

    select_option "${options[@]}"
    choice=$?

    echo "PLAYING: ${options[$choice]}"
    echo " "
    echo "main menu: q"
    echo "pause/play song: p"
    echo "play new song: n"
    echo "-----------------------------------"

    play_audio "${options[$choice]}"
}

while true; do
    FILES_LOCAL_TO_BUMP=( playlists/*/*.@(mp3|mp4|wav|ogg|flac|opus) )

    song_selection

    read -sn 1 keybinds
    case "$keybinds" in
        'n')
            kill -15 $SONG_PID
            SONG_ARG_CHOOSE=''
            song_selection
            ;;
        'p') 
            if [[ "$PAUSED" == false ]]; then
                kill -20 "$SONG_PID"
                PAUSED=true
            elif [[ "$PAUSED" == true ]]; then
                kill -18 "$SONG_PID"
                PAUSED=false
            fi
            ;;
        'q') 
            option=0
            echo ' quit' 
            kill -15 $SONG_PID
            SONG_ARG_CHOOSE=''
            clear
            break
            ;;
        *)
            continue
        ;;
    esac
done 