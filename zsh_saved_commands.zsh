# --- Saved Commands Manager for zsh ---
: ${SAVED_CMDS_FILE:=$HOME/.saved_commands}

# Add a command (with timestamp)
savecmd() {
  mkdir -p "$(dirname "$SAVED_CMDS_FILE")"
  printf "%s\t%s\n" "$(date +%F\ %T)" "$*" >> "$SAVED_CMDS_FILE"
  echo "Saved: $*"
}

# Save your last executed command
save_last() {
  local last
  last="$(fc -ln -1)"
  [[ -n "$last" ]] && savecmd "$last" || echo "No last command."
}

# Command manager
sc() {
  local sub="${1:-list}"
  case "$sub" in
    add)
      shift
      [[ -z "$*" ]] && { echo "Usage: sc add <command>"; return 1; }
      savecmd "$*"
      ;;
    list)
      [[ -s "$SAVED_CMDS_FILE" ]] || { echo "No saved commands."; return 0; }
      nl -ba "$SAVED_CMDS_FILE" | awk -F'\t' '{printf "%4d  [%s]  %s\n",$1,$2,$3}'
      ;;
    run)
      shift; local n="${1:?Usage: sc run <number>}"
      local cmd; cmd="$(awk -F'\t' -v n="$n" 'NR==n{print $2}' "$SAVED_CMDS_FILE")"
      [[ -z "$cmd" ]] && { echo "No entry #$n"; return 1; }
      echo "+ $cmd"
      eval "$cmd"
      ;;
    copy)
      shift; local n="${1:?Usage: sc copy <number>}"
      local cmd
      cmd="$(awk -F'\t' -v n="$n" 'NR==n{print $2}' "$SAVED_CMDS_FILE")"
      if [[ -n "$cmd" ]]; then
        echo -n "$cmd" | pbcopy
        echo "Copied to clipboard: $cmd"
      else
        echo "No entry #$n"
      fi
      ;;
    rm)
      shift
      [[ $# -eq 0 ]] && { echo "Usage: sc rm <number>|<pattern>"; return 1; }
      if [[ "$1" =~ ^[0-9]+$ ]]; then
        # remove by number
        awk -F'\t' -v n="$1" 'NR!=n' "$SAVED_CMDS_FILE" > "$SAVED_CMDS_FILE.tmp" && mv "$SAVED_CMDS_FILE.tmp" "$SAVED_CMDS_FILE"
        echo "Removed #$1"
      else
        # remove by pattern match
        grep -v "$1" "$SAVED_CMDS_FILE" > "$SAVED_CMDS_FILE.tmp" && mv "$SAVED_CMDS_FILE.tmp" "$SAVED_CMDS_FILE"
        echo "Removed commands matching: $1"
      fi
      ;;
    clear)
      : > "$SAVED_CMDS_FILE"; echo "Cleared all saved commands."
      ;;
    fzf)
      command -v fzf >/dev/null || { echo "fzf not installed (brew install fzf)"; return 1; }
      local pick line num cmd
      pick="$(nl -ba "$SAVED_CMDS_FILE" | fzf --no-sort --tac --height=60% --preview 'echo {2..}')" || return
      num="${pick%%[^0-9]*}"
      cmd="$(awk -F'\t' -v n="$num" 'NR==n{print $2}' "$SAVED_CMDS_FILE")"
      echo "+ $cmd"
      eval "$cmd"
      ;;
    *)
      echo "Usage: sc {add|list|run N|copy N|rm N|clear|fzf}"; return 1;;
  esac
}

# Tab-completion for sc
_sc_completion() {
  local -a subcmds; subcmds=(add list run copy rm clear fzf)
  if (( CURRENT == 2 )); then
    compadd -- $subcmds
  else
    case ${words[2]} in
      run|copy|rm)
        local count; count=$(wc -l < "$SAVED_CMDS_FILE" 2>/dev/null || echo 0)
        compadd -- $(seq 1 $count)
        ;;
    esac
  fi
}
compdef _sc_completion sc