# The screen: a list you move through with the arrow keys, and what it runs. Plain bash, so it works on a blank install.
# Colour only says how something is: yellow needs a look, red is wrong. The rest is white and grey.
DIM=$'\e[90m' FG=$'\e[97m' OFF=$'\e[0m' EOL=$'\e[K\n'
tone() { case $1 in ok) printf '\e[32m' ;; warn) printf '\e[33m' ;; bad) printf '\e[31m' ;; *) printf '%s' "$DIM" ;; esac; }

# The text console has only the simplest signs, and maybe no second screen to go back from: there it is cleared instead
CUT='…' MOVE='↑↓ move'; [ "$TERM" = linux ] && CUT='~' MOVE='arrows move'
ui_on() { printf '\e[?1049h\e[?25l'; ui_alt=1; }  # a screen of its own, no cursor
ui_off() {  # only once: a second time would move the cursor
    [ -n "${ui_alt:-}" ] || return 0
    ui_alt=; printf '\e[?25h\e[?1049l'
    [ "$TERM" = linux ] && printf '\e[H\e[J'
    return 0
}

# Rows of the list: ui_row GROUP NAME NOTE TONE WHAT-ENTER-DOES [FUNCTION] [QUESTION] [WHAT IT MEANS]
# With a question, Enter asks it first. A checklist always asks.
ui_clear() { R_group=() R_name=() R_note=() R_tone=() R_verb=() R_run=() R_ask=() R_means=() R_on=(); }
ui_row() {
    R_group+=("$1"); R_name+=("$2"); R_note+=("$3"); R_tone+=("$4"); R_verb+=("$5")
    R_run+=("${6:-}"); R_ask+=("${7:-}"); R_means+=("${8:-}"); R_on+=("")
}

ui_key() {
    local k rest
    IFS= read -rsn1 k || { key=q; return; }
    if [ "$k" = $'\e' ]; then
        IFS= read -rsn2 -t 0.05 rest
        case $rest in '[A'|OA) key=up ;; '[B'|OB) key=down ;; '') key=q ;; *) key= ;; esac
        return
    fi
    case $k in '') key=enter ;; ' ') key=space ;; k) key=up ;; j) key=down ;; *) key=$k ;; esac
}

# ui_fold TEXT: at most two lines that fit the width
ui_fold() { fold -sw $((w - 4)) <<< "$1" | head -n 2 | while IFS= read -r line; do printf '  %s\e[K\n' "$line"; done; }

# ui_draw KIND HEAD...: KIND is pick or check, HEAD the lines above the list. Asks $question instead of showing the keys.
ui_draw() {
    local kind=$1 out= i h w room gaps=0 name_w=0 group_w=0 left note last= mark line; shift
    read -r h w < <(stty size 2>/dev/null); [ "${w:-0}" -gt 0 ] || { h=24 w=80; }
    for i in "${!R_name[@]}"; do
        [ ${#R_name[i]} -gt "$name_w" ] && name_w=${#R_name[i]}
        [ ${#R_group[i]} -gt "$group_w" ] && group_w=${#R_group[i]}
        [ "$i" -gt 0 ] && [ "${R_group[i]}" != "${R_group[i - 1]}" ] && gaps=$((gaps + 1))
    done
    [ "$w" -lt 60 ] && group_w=0  # a phone: no room for the group names
    [ "$group_w" -gt 0 ] && group_w=$((group_w + 2))
    for line in "$@"; do out+="  $line$EOL"; done
    out+=$EOL

    # Room for the rows, without the head and what is below. Too little for all: first the gaps go, then it scrolls.
    room=$((h - $# - 5)); [ "$w" -lt 60 ] && room=$((room - 1)); [ "$room" -lt 3 ] && room=3
    [ $((${#R_name[@]} + gaps)) -gt "$room" ] && gaps=0
    [ "$at" -lt "$top" ] && top=$at
    [ "$at" -ge $((top + room)) ] && top=$((at - room + 1))
    left=$((w - 2 - group_w - 2 - name_w - 3)); [ "$kind" = check ] && left=$((left - 4))
    [ "$left" -lt 1 ] && left=1
    for ((i = top; i < ${#R_name[@]} && i < top + room; i++)); do
        line=
        if [ "$i" = "$top" ] || [ "${R_group[i]}" != "$last" ]; then
            [ "$gaps" -gt 0 ] && [ "$i" -gt "$top" ] && out+=$EOL
            line=${R_group[i]} last=${R_group[i]}
        fi
        out+="  $DIM"
        [ "$group_w" -gt 0 ] && { printf -v line '%-*s' "$group_w" "$line"; out+=$line; }
        note=${R_note[i]}; [ ${#note} -gt "$left" ] && note="${note:0:left - 1}$CUT"
        printf -v line '%-*s' "$name_w" "${R_name[i]}"
        mark=; [ "$kind" = check ] && { mark='[ ] '; [ -n "${R_on[i]}" ] && mark='[x] '; }
        if [ "$i" = "$at" ]; then out+="$FG> $mark$line"; else out+="$OFF  $mark$line"; fi
        out+="  $(tone "${R_tone[i]}")$note$OFF$EOL"
    done

    out+=$EOL
    if [ -n "$question" ]; then
        out+="$FG$(ui_fold "$question")"$'\n'
        [ -n "$means" ] && out+="$DIM$(ui_fold "$means")"$'\n'
        line="y yes   n no"
    else
        # The whole note of the current row, when the list had to cut it
        [ ${#R_note[at]} -gt "$left" ] && out+="$DIM$(ui_fold "${R_note[at]}")"$'\n'
        if [ "$kind" = check ]; then line="space pick   a all   $([[ -n ${R_on[*]// /} ]] && echo "enter ${R_verb[0],}   ")q back"
        else line="enter ${R_verb[at],}   q ${back:-back}"; fi
        [ "$w" -ge 60 ] && line="$MOVE   $line"
    fi
    out+="  $DIM${line:0:w - 3}$OFF"
    printf '\e[H%s\e[J' "$out"
}

# ui_list KIND HEAD...: sets $at to the row picked, or R_on for a checklist. Fails when you go back.
ui_list() {
    local kind=$1 key i all top=0 question= means=
    [ "$kind" = check ] && at=0
    [ "${at:-0}" -lt ${#R_name[@]} ] || at=0
    trap 'ui_off; exit 130' INT
    while true; do
        ui_draw "$@"
        ui_key
        if [ -n "$question" ]; then
            case $key in y|Y) return 0 ;; n|N|q) question= ;; esac  # not Enter: pressed twice by accident it would say yes
            continue
        fi
        case $key in
            up) at=$(((at + ${#R_name[@]} - 1) % ${#R_name[@]})) ;;
            down) at=$(((at + 1) % ${#R_name[@]})) ;;
            q) return 1 ;;
            enter)
                if [ "$kind" = check ]; then
                    local n=0; all=; for i in "${!R_on[@]}"; do [ -n "${R_on[i]}" ] && n=$((n + 1)) all+=", ${R_name[i]}"; done
                    [ "$n" -gt 3 ] && all=", the $n you picked"
                    [ "$n" -gt 0 ] && question="${R_verb[0]} ${all:2}?" means=${R_means[0]}
                else
                    question=${R_ask[at]} means=${R_means[at]}
                    [ -n "$question" ] || return 0
                fi ;;
            space) [ "$kind" = check ] && if [ -n "${R_on[at]}" ]; then R_on[at]=; else R_on[at]=1; fi ;;
            a) [ "$kind" = check ] || continue
               all=1; for i in "${!R_on[@]}"; do [ -n "${R_on[i]}" ] || all=; done
               for i in "${!R_on[@]}"; do if [ -n "$all" ]; then R_on[i]=; else R_on[i]=1; fi; done ;;
        esac
    done
}

# ui_run NAME FUNCTION: runs it on the normal screen, so its output stays in your scrollback. Ctrl+C stops it, not the menu.
# A function that returns 9 was cancelled: straight back, nothing to read.
ui_run() {
    local code key
    ui_off
    printf '\n%s%s%s\n\n' "$FG" "$1" "$OFF"
    trap : INT
    (trap - INT EXIT; back=back; "$2"); code=$?
    trap - INT
    if [ "$code" != 9 ]; then
        if [ "$code" = 0 ]; then printf '\n%sDone.%s' "$(tone ok)" "$OFF"
        elif [ "$code" = 130 ]; then printf '\n%sStopped.%s' "$(tone warn)" "$OFF"
        else printf '\n%sThat did not work.%s' "$(tone bad)" "$OFF"; fi
        printf ' %sPress any key to go back.%s' "$DIM" "$OFF"
        read -rsn1 -t 0.1 _; ui_key; echo
    fi
    ui_on
}

# Asks for your password when something first needs it, then keeps it for as long as that takes
sudo() {
    command sudo -v || return 1
    if [ -z "${sudo_kept:-}" ]; then
        sudo_kept=1
        local me=$BASHPID
        (while kill -0 "$me"; do command sudo -n true; sleep 50; done) </dev/null >/dev/null 2>&1 &
    fi
    command sudo "$@"
}
