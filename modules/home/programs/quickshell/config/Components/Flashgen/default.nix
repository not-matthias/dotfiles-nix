{
  pkgs,
  cfg,
  hokumPackage,
}: let
  ttsEnabled =
    if cfg.tts.enable
    then "1"
    else "0";
  autoSpeak =
    if cfg.tts.autoSpeak
    then "1"
    else "0";
  script = pkgs.writeShellApplication {
    name = "flashgen-word-of-hour";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.curl
      hokumPackage
      pkgs.jq
      pkgs.libnotify
      pkgs.pipewire
      pkgs.util-linux
      pkgs.xdg-utils
    ];
    text = ''
      STUDY_URL="''${FLASHGEN_STUDY_URL:-${cfg.studyUrl}}"
      # Holds the token from Profile > Desktop widget in the study app.
      TOKEN_FILE="''${XDG_CONFIG_HOME:-$HOME/.config}/flashgen/token"
      # Small enough that each word comes back about once a day.
      WORD_LIMIT=10
      TTS_ENABLED=${ttsEnabled}
      TTS_AUTO_SPEAK=${autoSpeak}
      TTS_ENDPOINT="''${FLASHGEN_TTS_ENDPOINT:-${cfg.tts.endpoint}}"
      TTS_VOICE_ZH=${pkgs.lib.escapeShellArg cfg.tts.chineseVoice}
      TTS_VOICE_EN=${pkgs.lib.escapeShellArg cfg.tts.englishVoice}
      TTS_SPEED=${toString cfg.tts.speed}
      TTS_TIMEOUT_SECONDS=20
      TTS_SENTENCE_GAP_SECONDS=0.4
      STATE_DIR="''${XDG_STATE_HOME:-$HOME/.local/state}/flashgen"
      STATE_FILE="$STATE_DIR/word-of-hour.json"
      CACHE_DIR="''${XDG_CACHE_HOME:-$HOME/.cache}/flashgen"
      WORDS_FILE="$CACHE_DIR/learning-words.json"
      TTS_CACHE_DIR="$CACHE_DIR/tts"

      emit() {
        jq -cn --arg text "$1" --arg tooltip "$2" --arg class "$3" '{text: $text, tooltip: $tooltip, class: $class}'
      }

      # Reads a field of the word in $1 with the jq filter $2.
      field() {
        jq -r "$2" <<< "$1"
      }

      answer() {
        field "$1" '
          [.reading, (.definitions[:3] | join("; "))]
          + (if .sentence then ["", .sentence.text, .sentence.reading, .sentence.english] else [] end)
          | map(select(. != null)) | join("\n")'
      }

      # Synthesizes $2 with voice $3 / language $4 into $1 unless cached. Returns non-zero when Kokoro is unreachable.
      synthesize() {
        local out="$1" text="$2" voice="$3" lang="$4"
        [ -s "$out" ] && return 0
        mkdir -p "$TTS_CACHE_DIR"
        local body
        body="$(jq -cn --arg input "$text" --arg voice "$voice" --arg lang "$lang" --argjson speed "$TTS_SPEED" \
          '{model: "kokoro", input: $input, voice: $voice, lang_code: $lang, response_format: "wav", speed: $speed}')"
        curl --fail --silent --max-time "$TTS_TIMEOUT_SECONDS" \
          -H 'Content-Type: application/json' -d "$body" \
          -o "$out.tmp" "$TTS_ENDPOINT/v1/audio/speech" || { rm -f "$out.tmp"; return 1; }
        mv "$out.tmp" "$out"
      }

      audio_id() {
        field "$1" 'if .sentence then "sentence-\(.sentence.id)" else "word-\(.id)" end'
      }

      speak_chinese() {
        [ "$TTS_ENABLED" = 1 ] || return 0
        local wav
        wav="$TTS_CACHE_DIR/$(audio_id "$1")-zh.wav"
        synthesize "$wav" "$(field "$1" '.sentence.text // .headword')" "$TTS_VOICE_ZH" z || return 0
        pw-play "$wav"
      }

      speak_english() {
        [ "$TTS_ENABLED" = 1 ] || return 0
        local wav text
        text="$(field "$1" '.sentence.english // .definitions[0] // ""')"
        [ -n "$text" ] || return 0
        wav="$TTS_CACHE_DIR/$(audio_id "$1")-en.wav"
        synthesize "$wav" "$text" "$TTS_VOICE_EN" a || return 0
        pw-play "$wav"
      }

      speak_both() {
        speak_chinese "$1"
        sleep "$TTS_SENTENCE_GAP_SECONDS"
        speak_english "$1"
      }

      auto_speak_allowed() {
        local dnd_status
        [ "$TTS_ENABLED" = 1 ] && [ "$TTS_AUTO_SPEAK" = 1 ] \
          && dnd_status="$(hokum dnd)" && [ "$dnd_status" = off ]
      }

      # Detached hourly notification: the Chinese side first, the answer after Reveal.
      # The word comes from the caller because the state can move to the next hour before a click.
      announce() {
        local word="$1" title chosen play_action=()
        title="$(field "$word" .headword)"
        [ "$TTS_ENABLED" = 1 ] && play_action=(-A play=Play)

        if auto_speak_allowed; then
          speak_chinese "$word" &
        fi
        while true; do
          chosen="$(notify-send -a Flashgen -A reveal=Reveal "''${play_action[@]}" "$title" "$(field "$word" '.sentence.text // ""')")"
          wait
          [ "$chosen" = play ] || break
          speak_chinese "$word"
        done
        [ "$chosen" = reveal ] || return 0

        if auto_speak_allowed; then
          speak_english "$word" &
        fi
        chosen="$(notify-send -a Flashgen "''${play_action[@]}" "$title" "$(answer "$word")")"
        wait
        if [ "$chosen" = play ]; then
          speak_both "$word"
        fi
      }

      # Replaces the cached words only with a valid response, so the last list survives being offline.
      fetch_words() {
        [ -r "$TOKEN_FILE" ] || return 0
        mkdir -p "$CACHE_DIR"
        # Through a file descriptor, because arguments are visible to other processes.
        if curl --fail --silent --max-time 10 -H @<(printf 'Authorization: Bearer %s' "$(<"$TOKEN_FILE")") \
          --cookie study-language=zh -o "$WORDS_FILE.tmp" "$STUDY_URL/api/words/learning?limit=$WORD_LIMIT" \
          && jq -e '.words | type == "array"' "$WORDS_FILE.tmp" >/dev/null 2>&1; then
          mv "$WORDS_FILE.tmp" "$WORDS_FILE"
        else
          rm -f "$WORDS_FILE.tmp"
        fi
      }

      # Prints the next state: the word shown longest ago, with its next sentence.
      next_state() {
        jq -c --argjson state "$state" --argjson hour "$hour" '
          ($state.shown // {}) as $shown
          | .words
          | if length == 0 then empty else . end
          | to_entries
          | min_by([$shown[.value.key].hour // 0, .key]).value
          | ($shown[.key].count // 0) as $count
          | (.sentences | length) as $sentences
          | {
              hour: $hour,
              word: (del(.sentences) + {sentence: (if $sentences > 0 then .sentences[$count % $sentences] else null end)}),
              shown: (($shown | with_entries(select(.value.hour > $hour - 24 * 60)))
                + {(.key): {hour: $hour, count: ($count + 1)}})
            }' "$WORDS_FILE"
      }

      hour=$(($(date +%s) / 3600))
      state='{}'
      if [ -s "$STATE_FILE" ]; then
        state="$(jq -c . "$STATE_FILE" 2>/dev/null)" || state='{}'
      fi
      word="$(jq -c '.word // empty' <<< "$state")"

      case "''${1:-}" in
        "") ;;
        --announce)
          announce "$FLASHGEN_WORD"
          exit 0
          ;;
        --speak)
          [ -z "$word" ] || speak_both "$word"
          exit 0
          ;;
        --open)
          if [ -n "$word" ]; then
            xdg-open "$STUDY_URL/words/$(field "$word" .id)"
          else
            xdg-open "$STUDY_URL"
          fi
          exit 0
          ;;
        *)
          emit "" "Unknown Flashgen action: $1" "unavailable"
          exit 0
          ;;
      esac

      if [ -z "$word" ] || [ "$(jq .hour <<< "$state")" != "$hour" ]; then
        previous_word="$word"
        fetch_words
        if [ ! -s "$WORDS_FILE" ]; then
          emit "" "No Flashgen words: check $TOKEN_FILE and $STUDY_URL" "unavailable"
          exit 0
        fi
        state="$(next_state)"
        if [ -z "$state" ]; then
          emit "" "No words to learn" "unavailable"
          exit 0
        fi
        mkdir -p "$STATE_DIR"
        printf '%s\n' "$state" > "$STATE_FILE.tmp"
        mv "$STATE_FILE.tmp" "$STATE_FILE"
        word="$(jq -c .word <<< "$state")"

        if [ -n "$previous_word" ]; then
          FLASHGEN_WORD="$word" setsid -f "$0" --announce >/dev/null 2>&1 </dev/null || true
        fi
      fi

      emit \
        "$(field "$word" '[.headword, .sentence.text] | map(select(. != null)) | join(" · ")')" \
        "$(field "$word" '.headword + (if .level then " · HSK \(.level)" else "" end)')"$'\n'"$(answer "$word")" \
        "word"
    '';
  };
in {
  inherit script;
}
