#!/bin/bash

#CONSTANTS
    Version=2.0.0
    Author='Jamal Awojide'

    #coloring
        Color_Off='\033[0m'       
        UWhite='\033[4;37m'  
        UYellow='\033[4;33m' 
        URed='\033[4;31m' 
        On_White='\033[47m'
        Green='\033[0;32m'  

    #file paths
        BUMP_MANAGE_FOLDER=~/Music/Bump/
        PLAYLISTS_SAVE=~/Music/Bump/bump_playlists.json
        PLAYLISTS_FOLDER=~/Music/Bump/bump_playlists/
        TEMP_FILE_PATH=/tmp/bump_temp.txt

#Playback variables
PID_SAVE="cur_playing.txt"
SONG_PID=
SONG_VOLUME=100
PLAYLIST=()
SHUFFLE=false
WINDOW_VIEW=true


#init
if [[ ! -e $BUMP_MANAGE_FOLDER ]]; then mkdir $BUMP_MANAGE_FOLDER; fi
if [[ ! -e $PLAYLISTS_FOLDER ]]; then mkdir $PLAYLISTS_FOLDER; fi
if [[ ! -e $PLAYLISTS_SAVE ]]; then
    touch $PLAYLISTS_SAVE
    echo "{\"playlists\":[]}" > $PLAYLISTS_SAVE; fi



print_help () {
    proper_usage=$1

    echo -e bump $Version: A light music player.
    echo -e $Author "<I'm not putting my email here.>"
    echo -e 
    echo -e "$UWhite"Usage:"$Color_Off" bump '[ARGUMENTS]...'
    echo -e 
    echo -e "$UWhite"Arguments:"$Color_Off"
    echo -e "$Green -h$Color_Off"
    echo -e "   Show this help information."
    echo -e "$Green -p$Color_Off $UYellow<MUSIC PATH>$Color_Off"
    echo -e "   Plays music from the given path."
    echo -e "   Can be used in conjunction to play temporary playlists."
    echo -e "$Green -v$Color_Off $UYellow<VOLUME>$Color_Off"
    echo -e "   Sets the volume of the music."
    echo -e "$Green -d$Color_Off"
    echo -e "   Stops ffplay window from opening."
    echo -e "   Won't allow for playback control, aside from Ctrl+C to stop playing."
    echo -e "$Green -s$Color_Off"
    echo -e "   Shuffles playlist."
    echo -e "$Green -c$Color_Off $UYellow<NAME>$Color_Off"
    echo -e "   Creates a new playlist."
    echo -e "$Green -f$Color_Off $UYellow<NAME>$Color_Off"
    echo -e "   Deletes a playlist."
    echo -e "$Green -a$Color_Off $UYellow<PLAYLIST>$Color_Off"
    echo -e "   Adds a music file to playlist."
    echo -e "$Green -r$Color_Off $UYellow<PLAYLIST>$Color_Off"
    echo -e "   Removes a music file to playlist."
    echo -e "$Green -k$Color_Off $UYellow<PLAYLIST>$Color_Off"
    echo -e "   Lists the music in a playlist."
    echo -e "$Green -l$Color_Off $UYellow<PLAYLIST>$Color_Off"
    echo -e "   Plays the music in a playlist."

    if $proper_usage; then exit 0
    else exit 1; fi
}

stop_current_playing () {
    if [[ -e $PID_SAVE ]]; then
        SONG_PID=$(cat $PID_SAVE)
        if ps -p $SONG_PID > /dev/null; then kill -15 $SONG_PID; fi
        rm $PID_SAVE; fi
}

play_single () {
    song_path=$1

    extension="${song_path##*.}"

    stop_current_playing

    if [[ ! -e "$song_path" || $extension != @(mp3|mp4|wav|ogg|flac|opus) ]]; then error_msg_no_exit "$song_path is not a audio file"; return 1; fi

    if $WINDOW_VIEW; then ffplay "$song_path" -loglevel quiet -nostats -autoexit -volume $SONG_VOLUME &
    else ffplay "$song_path" -loglevel quiet -nostats -autoexit -nodisp -volume $SONG_VOLUME & fi

    SONG_PID=$!

    song_name=$(basename "$song_path")

    info="Now Playing: $song_name"

    extra_length=''
    for ((i=0; i<${#info}; i++)); do extra_length+='─'; done

    echo -e ╭───$extra_length────╮
    echo -e │   $info"     "       │
    echo -e │   $extra_length"   > "       │
    echo -e ╰───$extra_length────╯

    echo $! > $PID_SAVE
}

play_list () {
    playlist_name=$1

    stop_current_playing
    
    path=$PLAYLISTS_FOLDER"$playlist_name.json"

    if [[ ! -e $path ]]; then
        error_msg_no_exit "$playlist_name playlist doesn't exist."
        return 1; fi

    PLAYLIST=()

    declare -i num_mus=$(jq '.music|length' $path)
    for ((i=0; i<$num_mus; i++)); do
        mus_name=$(jq --arg jq_i "$i" '.music[$jq_i|tonumber]' $path)
        mus_name="$(echo "$mus_name" | tr -d '"')"
        PLAYLIST+=("$mus_name")
    done 
}

create_playlist () {
    playlist_name=$1
    path=$PLAYLISTS_FOLDER$playlist_name".json"

    if [[ ! -e $path ]]; then touch $path; echo "{\"music\":[]}" > $path
    else
        error_msg_no_exit "$playlist_name is already a playlist name."
        return 1; fi

    echo $(jq --arg jq_name "$playlist_name"\
    '.playlists += [{"name": $jq_name }]'\
    $PLAYLISTS_SAVE) > "$TEMP_FILE_PATH"

    cat "$TEMP_FILE_PATH" > "$PLAYLISTS_SAVE"
    rm "$TEMP_FILE_PATH"

    info="$UWhite$playlist_name$Color_Off has been created!"

    extra_length=''
    for ((i=0; i<${#info}; i++)); do extra_length+='─'; done

    echo -e "$padding"╭───$extra_length────╮
    echo -e "$padding"│   $info"     "       │
    echo -e "$padding"╰───$extra_length────╯
}

delete_playlist () {
    playlist_name=$1

    path=$PLAYLISTS_FOLDER$playlist_name".json"

    if [[ -e $path ]]; then rm $path
    else
        error_msg_no_exit "$playlist_name doesn't exist."
        return 1; fi
    
    declare -i number_of_playlists=$(jq '.playlists|length' $PLAYLISTS_SAVE)
    declare -i removal_index=0

    found=false
    for ((i=0; i<$number_of_playlists; i++)); do
        name_check=$(jq --arg jq_i "$i" '.playlists[$jq_i|tonumber].name' $PLAYLISTS_SAVE)
        name_check="$(echo "$name_check" | tr -d '"')"

        if [[ $name_check == $playlist_name ]]; then removal_index=$i; found=true; fi
    done

    if $found; then
        echo $(jq --arg jq_i "$removal_index"\
        'del(.playlists[$jq_i|tonumber])'\
        $PLAYLISTS_SAVE) > "$TEMP_FILE_PATH"

        cat "$TEMP_FILE_PATH" > "$PLAYLISTS_SAVE"
        rm "$TEMP_FILE_PATH";
    else
        error_msg_no_exit "$playlist_name doesn't exist."
        return 1; fi

    info="$UWhite$playlist_name$Color_Off has been deleted!"

    extra_length=''
    for ((i=0; i<${#info}; i++)); do extra_length+='─'; done

    echo -e "$padding"╭───$extra_length────╮
    echo -e "$padding"│   $info"     "       │
    echo -e "$padding"╰───$extra_length────╯
}

add_to_playlist () {
    song_path=$1
    song_str=$song_path

    if [[ "${song_path:0:1}" != "/" ]]; then song_path=$(pwd)/$song_path; fi
    playlist=$2

    found=false
    declare -i num_lists=$(jq '.playlists|length' $PLAYLISTS_SAVE)
    for ((i=0; i<$num_lists; i++)); do
        list_name=$(jq --arg jq_i "$i" '.playlists[$jq_i|tonumber].name' $PLAYLISTS_SAVE)
        list_name="$(echo "$list_name" | tr -d '"')"
        if [[ "$list_name" == "$playlist" ]]; then
            found=true; fi
    done

    if ! $found; then
        error_msg_no_exit "$playlist doesn't exist."
        return 1; fi

    echo $(jq --arg jq_path "$song_path"\
    '.music += [$jq_path]'\
    $PLAYLISTS_FOLDER"$playlist.json") > "$TEMP_FILE_PATH"

    cat "$TEMP_FILE_PATH" > $PLAYLISTS_FOLDER"$playlist.json"
    rm "$TEMP_FILE_PATH"

    info="$UWhite$song_str$Color_Off has been added to $playlist!"

    extra_length=''
    for ((i=0; i<${#info}; i++)); do extra_length+='─'; done

    echo -e "$padding"╭───$extra_length────╮
    echo -e "$padding"│   $info"     "       │
    echo -e "$padding"╰───$extra_length────╯
}

remove_from_playlist () {
    song_path=$1
    playlist=$2

    found_list=false
    declare -i num_lists=$(jq '.playlists|length' $PLAYLISTS_SAVE)
    for ((i=0; i<$num_lists; i++)); do
        list_name=$(jq --arg jq_i "$i" '.playlists[$jq_i|tonumber].name' $PLAYLISTS_SAVE)
        list_name="$(echo "$list_name" | tr -d '"')"
        if [[ "$list_name" == "$playlist" ]]; then
            found_list=true; fi
    done

    if ! $found_list; then
        error_msg_no_exit "$playlist doesn't exist."
        return 1; fi

    found=false
    rem_index=0
    declare -i num_mus=$(jq '.music|length' $PLAYLISTS_FOLDER"$playlist.json")
    for ((i=0; i<$num_mus; i++)); do
        mus_name=$(jq --arg jq_i "$i" '.music[$jq_i|tonumber]' $PLAYLISTS_FOLDER"$playlist.json")
        mus_name="$(echo "$mus_name" | tr -d '"')"
        mus_name=$(basename "$mus_name")
        if [[ "$mus_name" == "$song_path" ]]; then
            found=true
            rem_index=$i; fi
    done

    if $found; then
        echo $(jq --arg jq_i "$rem_index"\
        'del(.music[$jq_i|tonumber])'\
        $PLAYLISTS_FOLDER"$playlist.json") > "$TEMP_FILE_PATH"

        cat "$TEMP_FILE_PATH" > $PLAYLISTS_FOLDER"$playlist.json"
        rm "$TEMP_FILE_PATH"
    else error_msg_no_exit "can't delete, $song_path doesn't exist."; fi

    info="$UWhite$song_path$Color_Off has been removed from $playlist!"

    extra_length=''
    for ((i=0; i<${#info}; i++)); do extra_length+='─'; done

    echo -e "$padding"╭───$extra_length────╮
    echo -e "$padding"│   $info"     "       │
    echo -e "$padding"╰───$extra_length────╯
}

view_playlist () {
    playlist=$1

    path=$PLAYLISTS_FOLDER"$playlist.json"

    if [[ ! -e $path ]]; then 
        error_msg_no_exit "$playlist doesn't exist."
        return 1; fi

    files_list=()

    declare -i num_mus=$(jq '.music|length' $PLAYLISTS_FOLDER"$playlist.json")
    for ((i=0; i<$num_mus; i++)); do
        mus_name=$(jq --arg jq_i "$i" '.music[$jq_i|tonumber]' $PLAYLISTS_FOLDER"$playlist.json")
        mus_name="$(echo "$mus_name" | tr -d '"')"
        mus_name=$(basename "$mus_name")

        files_list+=("$mus_name")
    done

    echo -e ╭───────────────
    for index in ${!files_list[@]}; do
        echo -e "│ [$index]  ${files_list[$index]}"; done
    echo -e ╰───────────────
}

error_msg () {
    message=$1

    echo -e "$URed"Bump"$Color_Off": "$message"
    exit 1
}

error_msg_no_exit () {
    message=$1

    echo -e "$URed"Bump"$Color_Off": "$message"
}

while getopts 'hc:f:a:r:k:l:dsp:v:' flag; do
    case "${flag}" in
        #help
        h)print_help true;;

        #create playlist
        c)create_playlist "${OPTARG}";;

        #delete playlist
        f)delete_playlist "${OPTARG}";;

        #add song to playlist
        a)
            playlist_adding="${OPTARG}"
            read -e -p "path to music file: " song
            add_to_playlist "$song" $playlist_adding
        ;;

        #remove song from playlist
        r)
            playlist_remove="${OPTARG}"
            read -e -p "music file name: " song
            remove_from_playlist "$song" $playlist_remove
        ;;

        #view playlist
        k)
           playlist_view="${OPTARG}" 
           view_playlist $playlist_view
        ;;

        #play playlist
        l)play_list "${OPTARG}" ;;

        #disable widow view
        d)WINDOW_VIEW=false;;

        #shuffle playlist
        s)SHUFFLE=true;;

        #play single song 
        p)PLAYLIST+=("${OPTARG}");;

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


if $SHUFFLE; then
    BFS=$IFS; IFS=$'\n'
    PLAYLIST=( $(shuf -e "${PLAYLIST[@]}") )
    IFS=$BFS; fi

for song_path in "${PLAYLIST[@]}"; do
    if play_single "$song_path"; then wait $SONG_PID; fi; done

if [[ -e $PID_SAVE ]]; then rm $PID_SAVE; fi