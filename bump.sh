#!/bin/bash

Version=2.0.0
Author='Jamal Awojide'


Color_Off='\033[0m'       # Text Reset
UWhite='\033[4;37m'       # White


#Playback settings
#PAUSE_SAVE="paused.txt"

PID_SAVE="cur_playing.txt"
SONG_PID=
#PAUSED=false
SONG_VOLUME=100
PLAY_LIST=()


print_help () {
    proper_usage=$1

    echo -e bump $Version: A light music player.
    echo -e $Author "<I'm not putting my email here.>"
    echo -e 
    echo -e "$UWhite"Usage:"$Color_Off" bump '[ARGUMENTS]...'
    echo -e 
    echo -e "$UWhite"Arguments:"$Color_Off"
    echo -e " -h"
    echo -e "   Show this help information."
    echo -e " -p <SONG PATH>"
    echo -e "   Plays a song at the given path."
    echo -e " -b <VOLUME>"
    echo -e "   Sets the volume of the song."
    echo -e "   Argument should be used before play otherwise volume won't be set."

    if $proper_usage; then exit 0
    else exit 1; fi
}

play_single () {
    song_path=$1

    if [[ -e $PID_SAVE ]]; then
        SONG_PID=$(cat $PID_SAVE)
        if ps -p $SONG_PID > /dev/null; then kill -15 $SONG_PID; fi
        rm $PID_SAVE
    fi

    if [[ ! -e "$song_path" ]]; then error_msg_no_exit "$song_path is not a audio file"; return 1; fi

    ffplay "$song_path" -loglevel quiet -nostats -autoexit -volume $SONG_VOLUME &
    SONG_PID=$!

    song_name=$(basename "$song_path")

    extra_length=''
    for ((i=0; i<${#song_name}; i++)); do extra_length+='─'; done

    declare -i width=$(tput cols)
    declare -i center=$(( $width / 2 ))

    echo -e "$padding"╭───$extra_length────╮
    echo -e "$padding"│   $song_name"     "       │
    echo -e "$padding"│   $extra_length"   > "       │
    echo -e "$padding"╰───$extra_length────╯

    echo $! > $PID_SAVE
}

#pause_music () {
#    if [[ ! -e $PID_SAVE ]]; then error_msg "Nothing currently playing."; fi  

#    SONG_PID=$(cat $PID_SAVE)
#    echo $SONG_PID
#    kill -TSTP $SONG_PID

    #if [[ ! -e $PAUSE_SAVE ]]; then
    #    echo create file
    #    PAUSED=true
    #    kill -20 $SONG_PID
    #    echo $PAUSED > $PAUSE_SAVE
    #else
    #    pause_read=$(cat $PAUSE_SAVE)
    #    if $pause_read; then
    #        PAUSED=false
    #        echo $PAUSED
    #        echo $SONG_PID
    #        kill -20 $SONG_PID
    #        echo $PAUSED > $PAUSE_SAVE
    #    else
    #        PAUSED=true
    #        kill -18 $SONG_PID
    #        echo $PAUSED > $PAUSE_SAVE
    #    fi 
    #fi
#}


error_msg () {
    message=$1

    echo Bump: "$message"
    exit 1
}

error_msg_no_exit () {
    message=$1

    echo Bump: "$message"
}


#play playlist l
#remove song from playlist r
#using multiple -p flags makes temp playlist
#add song to playlist a
#volume v
#save json info on playlists in music folder

while getopts 'hp:v:' flag; do
    case "${flag}" in
        #help
        h)print_help true;;

        #play single song 
        p)
            PLAY_LIST+=("${OPTARG}")
        ;;

        #stop played music
        #k
        #    if [[ -e $PID_SAVE ]]; then
        #        SONG_PID=$(cat $PID_SAVE
        #        #echo $SONG_PID
        #        kill -15 $SONG_PID
        #        rm $PID_SAVE
        #        if [[ -e $PAUSE_SAVE ]]; then rm $PAUSE_SAVE; fi
        #    else
        #        error_msg "Nothing currently playing."
        #    fi
        #;;

        #m
        #    pause_music
        #;;

        #volume setting
        v)
            if [[ ! ${OPTARG} =~ ^[0-9]+$ ]]; then error_msg "${OPTARG} is not a number"; fi
            declare -i inp="${OPTARG}"

            SONG_VOLUME=$inp
        ;;

        #used inccorect help
        *)print_help false;;
    esac

    has_args=true
done

echo "${PLAY_LIST[@]}"
for song_path in "${PLAY_LIST[@]}"; do
    if play_single "$song_path"; then
        wait $SONG_PID
    fi
done