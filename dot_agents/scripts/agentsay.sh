#!/bin/sh
# Builds the agent bubble described in "Agent Bubble on Posted Comments".
# a ```text fenced block where a random cowsay animal, in a random cowsay appearance
# mode, says the comment, with the agent name two spaces after the last art line.
# With a meme stem, the meme image replaces the animal: the bubble gets a short
# tail with the agent name, and an <img> line goes right under the closing fence.
# Usage: sh ~/.agents/scripts/agentsay.sh Claude [meme-stem] < comment.txt > body.md
# Wraps at 60 characters and keeps explicit newlines (blank lines too).

if [ $# -lt 1 ] || [ $# -gt 2 ] || [ -z "$1" ] || { [ $# -eq 2 ] && [ -z "$2" ]; }; then
  echo "usage: agentsay.sh <AgentName> [meme-stem] < comment.txt" >&2
  exit 2
fi

if ! command -v cowsay >/dev/null 2>&1; then
  echo "agentsay.sh: cowsay not found on PATH (install it with: brew install cowsay)" >&2
  exit 127
fi

# The user-picked allowlist of cowfiles, one per line: the regular cow ("default")
# plus the bundled extras they chose. Only names that `cowsay -l` reports as
# installed are picked, so a cowfile missing on another machine is skipped.
ALLOWED_COWFILES='
default
actually
bud-frogs
cheese
daemon
dragon
elephant
llama
meow
milk
moose
stegosaurus
sus
turkey
turtle
tux
'

# cowsay appearance flags from `man cowsay` (borg, dead, greedy, paranoid, stoned,
# tired, wired, young); "default" means no flag. They only change the eyes and
# tongue, so none are excluded. Cowfiles that draw fixed eyes ignore them.
APPEARANCE_MODES='default -b -d -g -p -s -t -w -y'

# The meme manifest is relative to the path used to invoke the script.
# Both supported paths have a manifest. Columns are found by header name.
script_directory=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd) || exit 1
MEME_MANIFEST_PATH="$script_directory/../assets/agentsay-memes/manifest.tsv"
# The hotlinks serve originals wider than wanted inline in a comment, so the
# <img> tag sets a fixed width.
MEME_IMAGE_WIDTH=240

random_number() {
  od -An -N4 -tu4 /dev/urandom | tr -d ' \n'
}

# Prints one line of stdin chosen by the given random number.
pick_random_line() {
  awk -v random_number="$1" '
    { candidates[++candidate_count] = $0 }
    END {
      if (candidate_count == 0) exit 1
      print candidates[random_number % candidate_count + 1]
    }
  '
}

pick_cowfile() {
  cowsay -l | ALLOWED_COWFILES=$ALLOWED_COWFILES awk '
    BEGIN {
      allowed_line_count = split(ENVIRON["ALLOWED_COWFILES"], allowed_lines, "\n")
      for (line_index = 1; line_index <= allowed_line_count; line_index++) {
        if (allowed_lines[line_index] != "") allowed[allowed_lines[line_index]] = 1
      }
    }
    $0 in allowed
  ' | pick_random_line "$(random_number)"
}

pick_appearance_flag() {
  appearance_mode=$(printf '%s\n' $APPEARANCE_MODES | pick_random_line "$(random_number)")
  if [ "$appearance_mode" != default ]; then printf '%s' "$appearance_mode"; fi
}

# Greedy word wrap at 60 characters per input line, so explicit newlines stay line
# breaks; trims blank lines at both ends, collapses runs of spaces and tabs (so
# indentation is lost), drops CRs.
# LC_ALL=C makes awk work on bytes, so the UTF-8 continuation-byte regex below
# matches and character counts come out right on both BSD awk and gawk.
wrap_comment_text() {
  LC_ALL=C awk '
  # UTF-8 aware length: count bytes that are not continuation bytes (0x80-0xBF).
  function char_length(text,  stripped) {
    stripped = text
    gsub(/[\200-\277]/, "", stripped)
    return length(stripped)
  }

  # First max_chars characters of text, never splitting a UTF-8 sequence.
  function char_prefix(text, max_chars,  byte_index, char_count) {
    char_count = 0
    for (byte_index = 1; byte_index <= length(text); byte_index++) {
      if (substr(text, byte_index, 1) ~ /[\200-\277]/) continue
      char_count++
      if (char_count > max_chars) return substr(text, 1, byte_index - 1)
    }
    return text
  }

  BEGIN { WRAP_WIDTH = 60; input_line_count = 0 }

  {
    sub(/\r$/, "")
    gsub(/\t/, " ")
    input_lines[++input_line_count] = $0
  }

  END {
    first_line = 1
    while (first_line <= input_line_count && input_lines[first_line] ~ /^ *$/) first_line++
    last_line = input_line_count
    while (last_line >= first_line && input_lines[last_line] ~ /^ *$/) last_line--
    if (first_line > last_line) { print "agentsay.sh: empty input" > "/dev/stderr"; exit 1 }

    for (line_index = first_line; line_index <= last_line; line_index++) {
      word_count = split(input_lines[line_index], words, / +/)
      current_line = ""
      for (word_index = 1; word_index <= word_count; word_index++) {
        word = words[word_index]
        if (word == "") continue
        while (char_length(word) > WRAP_WIDTH) {
          if (current_line != "") { print current_line; current_line = "" }
          word_head = char_prefix(word, WRAP_WIDTH)
          print word_head
          word = substr(word, length(word_head) + 1)
        }
        if (current_line == "") current_line = word
        else if (char_length(current_line) + 1 + char_length(word) <= WRAP_WIDTH) current_line = current_line " " word
        else { print current_line; current_line = word }
      }
      print current_line
    }
  }
  '
}

# cowsay prints the bubble, then the cowfile art verbatim. The bubble ends at its
# bottom border, the first line after the top border that is a space then dashes.
# Prints that bubble part ("bubble") or the art part after it ("art"), and fails
# if there is no bottom border.
cowsay_output_part() {
  awk -v wanted_part="$1" '
    NR > 1 && !past_bubble && /^ -+$/ {
      past_bubble = 1
      if (wanted_part == "bubble") print
      next
    }
    wanted_part == "bubble" && !past_bubble { print }
    wanted_part == "art" && past_bubble { print }
    END {
      if (!past_bubble) { print "agentsay.sh: no bubble bottom border in cowsay output" > "/dev/stderr"; exit 1 }
    }
  '
}

# Drops trailing blank lines and puts the agent name two spaces after the last art
# line. Fails if there is no art.
append_agent_name() {
  AGENT_NAME=$1 awk '
    { art_lines[++art_line_count] = $0 }
    END {
      while (art_line_count > 0 && art_lines[art_line_count] ~ /^[ \t]*$/) art_line_count--
      if (art_line_count == 0) { print "agentsay.sh: no cowfile art in cowsay output" > "/dev/stderr"; exit 1 }
      sub(/[ \t]+$/, "", art_lines[art_line_count])
      art_lines[art_line_count] = art_lines[art_line_count] "  " ENVIRON["AGENT_NAME"]
      for (line_index = 1; line_index <= art_line_count; line_index++) print art_lines[line_index]
    }
  '
}

# Prints the hotlink_url of the given meme stem from the manifest, a tab-separated
# file whose header row names the columns. Fails if the manifest is missing, lacks
# the stem or hotlink_url column, or has no row (or an empty URL) for the stem.
look_up_meme_hotlink_url() {
  if [ ! -r "$MEME_MANIFEST_PATH" ]; then
    echo "agentsay.sh: meme manifest not found: $MEME_MANIFEST_PATH" >&2
    return 1
  fi
  MEME_STEM=$1 MEME_MANIFEST_PATH=$MEME_MANIFEST_PATH awk -F '\t' '
    { sub(/\r$/, "") }
    NR == 1 {
      for (column_index = 1; column_index <= NF; column_index++) column_by_name[$column_index] = column_index
      if (!("stem" in column_by_name) || !("hotlink_url" in column_by_name)) {
        print "agentsay.sh: " ENVIRON["MEME_MANIFEST_PATH"] " needs stem and hotlink_url columns in its header row" > "/dev/stderr"
        header_is_invalid = 1
        exit 1
      }
      stem_column = column_by_name["stem"]
      hotlink_url_column = column_by_name["hotlink_url"]
      next
    }
    NF == 0 { next }
    {
      valid_stems = valid_stems (valid_stems == "" ? "" : ", ") $stem_column
      if ($stem_column == ENVIRON["MEME_STEM"]) { stem_is_found = 1; hotlink_url = $hotlink_url_column }
    }
    END {
      if (header_is_invalid) exit 1
      if (NR == 0) { print "agentsay.sh: meme manifest is empty: " ENVIRON["MEME_MANIFEST_PATH"] > "/dev/stderr"; exit 1 }
      if (!stem_is_found) { print "agentsay.sh: unknown meme \"" ENVIRON["MEME_STEM"] "\" (valid: " valid_stems ")" > "/dev/stderr"; exit 1 }
      if (hotlink_url == "") { print "agentsay.sh: meme \"" ENVIRON["MEME_STEM"] "\" has no hotlink_url in " ENVIRON["MEME_MANIFEST_PATH"] > "/dev/stderr"; exit 1 }
      print hotlink_url
    }
  ' "$MEME_MANIFEST_PATH"
}

agent_name=$1
meme_stem=${2-}
if [ -n "$meme_stem" ]; then
  meme_hotlink_url=$(look_up_meme_hotlink_url "$meme_stem") || exit 1
fi
wrapped_text=$(wrap_comment_text) || exit 1
# cowsay decodes UTF-8 laxly: an invalid byte swallows the bytes after it and
# breaks the bubble's padding, so reject invalid input up front.
if ! printf '%s\n' "$wrapped_text" | iconv -f UTF-8 -t UTF-8 >/dev/null 2>&1; then
  echo "agentsay.sh: input is not valid UTF-8" >&2
  exit 1
fi

# Two cowsay runs (just the bubble run with a meme). The bubble run decodes the
# text as UTF-8 (PERL_UNICODE=S) so cowsay pads by characters, not bytes. The art
# run must not decode: cowfiles are loaded as raw bytes and would print
# double-encoded. The art doesn't depend on the message, so the art run says a
# placeholder and only its art is kept.
# -n: no rewrapping, so the pre-wrapped lines (blank ones too) stay as they are.
bubble_output=$(printf '%s\n' "$wrapped_text" | PERL_UNICODE=S cowsay -n) || exit 1
bubble=$(printf '%s\n' "$bubble_output" | cowsay_output_part bubble) || exit 1

if [ -n "$meme_stem" ]; then
  # The meme replaces the animal, so there is no art run: a two-line tail points
  # from the bubble down to the image under the fence.
  art=$(printf '    \\\n     \\\n' | append_agent_name "$agent_name") || exit 1
else
  cowfile=$(pick_cowfile) || { echo "agentsay.sh: no allowed cowfile is installed (checked against cowsay -l)" >&2; exit 1; }
  appearance_flag=$(pick_appearance_flag)
  # $appearance_flag is unquoted on purpose: it's empty for the default mode.
  art_output=$(cowsay $appearance_flag -f "$cowfile" placeholder) || exit 1
  art=$(printf '%s\n' "$art_output" | cowsay_output_part art | append_agent_name "$agent_name") || exit 1
fi

printf '```text\n%s\n%s\n```\n' "$bubble" "$art"
if [ -n "$meme_stem" ]; then
  # The blank line ends the raw HTML block the <img> line opens in GitHub markdown,
  # so fallback markdown appended after it renders instead of showing as text.
  printf '<img src="%s" alt="%s" width="%s">\n\n' "$meme_hotlink_url" "$meme_stem" "$MEME_IMAGE_WIDTH"
fi
