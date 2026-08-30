#!/bin/bash
# -*- coding: utf-8, tab-width: 2 -*-

function refine_text_by_scripts () {
  local ARG=
  local HOW=()
  dbgp 8 D: $FUNCNAME: "before ($# args): ‹${TTS[text]}›"
  while [ "$#" -ge 1 ]; do
    ARG="$1"; shift
    [ -f "$ARG" ] || continue
    HOW=( "$ARG" )
    if [ -x "$ARG" ]; then
      case "$ARG" in
        */* ) ;;
        * ) HOW=( "./$ARG" );;
      esac
    else
      case "$ARG" in
        *.js ) HOW=( nodejs "$ARG" );;
        *.sed ) HOW=( sed -rf "$ARG" );;
        *.sh ) HOW=( bash "$ARG" );;
      esac
    fi
    DEBUGLEVEL=0 LANG=C grab_text --refine --maybe "${HOW[@]}"
    [ "${DEBUGLEVEL:-0}" -ge 10 ] ||
      while [[ "$ARG" == */*/*/* ]]; do ARG="…/${ARG#*/*/}"; done
    dbgp 8 D: $FUNCNAME: "after ‹$ARG›: ‹${TTS[text]}›"
  done
  return 0
}


function refine_text_by_scripts__langdirs () {
  [ -n "${TTS[lang]}" ] || TTS[lang]="$(pipe_text guess_text_lang)"
  [ -n "${TTS[lang]}" ] || return 4$(
    echo E: $FUNCNAME: 'Unable to detect input language!' >&2)
  local LIST=( "$@" ) ADD=() SCRIPTS=()
  local ARG=
  if [ "$*" == --guess ]; then
    ARG="${TTS[refine:default_dirs]}"
    [ -n "$ARG" ] || ARG="${TTS[cfgdir]}/refine/by_lang"
    case "$ARG" in
      '~'/* ) LIST=( "$HOME${ARG:1}" );;
      /* | .* ) LIST=( "$ARG" );;
      * ) readarray -t LIST < <(echo "${ARG//${ARG:0:1}/$'\n'}");;
    esac
  fi
  for ARG in "${LIST[@]}"; do
    [ -n "$ARG" ] || continue
    dbgp 2 D: $FUNCNAME: "Search for refinement instructions in '$ARG'"
    ADD=(
      find
      -L    # follow symlinks

      # NB: Order of directories here doesn't matter: Our combination of
      #     -printf and sort ensures ordering based primarily on filenames.
      "${ARG%/}/${TTS[lang]:-unknown}/"
      "${ARG%/}/common/"

      -maxdepth 1
      -type f
      '(' -false
        -o -name '*.js'
        -o -name '*.sed'
        -o -name '*.sh'
      ')'
      -printf '%f\t%p\n'
    )
    dbgp 16 D: $FUNCNAME: "Find command:$(printf -- ' ‹%s›' "${ADD[@]}")"
    readarray -t ADD < <("${ADD[@]}" | LANG=C sort -V | cut -sf 2-)
    dbgp 2 D: $FUNCNAME: "Found ${#ADD[@]}:$(printf -- '%s\n' "${ADD[@]}" |
      sed -re 's~^.+((/[^/]+){2})$~…\1~; s~^~ ~' | tr -d '\n')"
    SCRIPTS+=( "${ADD[@]}" )
  done
  "${FUNCNAME%__*}" "${SCRIPTS[@]}"
  return $?
}










return 0
