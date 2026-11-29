#!/bin/bash

clear

VERSION=1.0
CREATOR='Jamal Awojide'
TIME=$(date +"%H:%M")

shopt -s extglob

#Playback variables -----------------------
export PAUSED=false
declare -i SONG_INDEX=0
export SONG_INDEX
declare -i SONG_PID
export SONG_PID

#Settings values ----------------------------
declare -i SONG_VOLUME=$2
export SONG_VOLUME
declare -i SFX_ENABLED
export SFX_ENABLED

#Settings retrival and volume clamping ------------
if [[ -e saves/settings.txt ]]; then
    SONG_VOLUME=$(sed -n "1p" saves/settings.txt)
    SFX_ENABLED=$(sed -n "2p" saves/settings.txt)
else
    SFX_ENABLED=1
    if [[ -z $2 ]]; then
        SONG_VOLUME=50
    fi

    if [[ $SONG_VOLUME -ge 100 ]]; then
        SONG_VOLUME=100
    elif [[ $SONG_VOLUME -le 0 ]]; then
        SONG_VOLUME=0
    fi
fi

play_audio () {
    audio_file=$1
    ffplay "$audio_file" -loglevel quiet -nostats -nodisp -autoexit -volume $SONG_VOLUME &
    SONG_PID=$!
}
play_sfx () {
    audio_file_name=$1
    if [[ $SFX_ENABLED == 1 ]]; then
        ffplay "sfx/$audio_file.mp3" -loglevel quiet -nostats -nodisp -autoexit -volume $SONG_VOLUME &
    fi
}
export -f play_audio
export -f play_sfx

#start sound
play_sfx "StartSnd"

#LINE 1: volume setting
#LINE 2: sfx enable setting
function save_settings {
    if [[ ! -e saves/settings.txt ]]; then
        mkdir saves
        touch saves/settings.txt
    fi
    
    if [[ -e saves/settings.txt ]]; then
        echo $SONG_VOLUME > saves/settings.txt
        echo $SFX_ENABLED >> saves/settings.txt
    fi
}
declare -g -a PLAYLISTS_LOCAL_TO_BUMP=( playlists/* )


menu_display="
^________________BUMP_______________^
|                                   
| ~Time: '$TIME'                    
| ~Version: '$VERSION'              
| ~By: '$CREATOR'                   
|                                   
|         ~ [1] Play Single Song    
|         ~ [2] Play Playlist       
|         ~ [3] Settings            
|         ~ [4] Exit                
\___________________________________/
"

#main loop
while true; do
    clear
    echo "$menu_display"

    read -e -p "Select an option: " option
    declare -i option=$option

    case $option in
        1)menus/single_song.sh;;
        2)menus/playlist.sh;;
        3)menus/settings.sh;;
        4)
            play_sfx "sfx/CloseSnd"
            save_settings
            echo "Closing bump..."
            break
        ;;
    esac

done