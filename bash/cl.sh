#!/bin/bash

# Default settings
prefix=""
search_term=""
output_file=""
sections="1,8"
include_all=false

# Help message
usage() {
  echo "Usage: $(basename "$0") [-p prefix] [-s keyword] [-o file] [-n sections] [-a]"
  echo "  -p <prefix>    Starting letter or prefix (e.g., b, bt, git)"
  echo "  -s <keyword>   Filter descriptions by keyword (highlighted in color)"
  echo "  -o <file>      Save output to a file (also prints to screen)"
  echo "  -n <sections>  Man sections: single (1), list (1,8), range (1-8), or all (default: 1,8)"
  echo "  -a             Include commands that have no man page"
  echo "  -h             Show this help message"
  exit 1
}

# Validate and expand -n section formats into a comma-separated list
parse_sections() {
  local input="$1"

  if [[ "$input" == "all" ]]; then
    echo "1,2,3,4,5,6,7,8"
  elif [[ "$input" =~ ^([1-8])-([1-8])$ ]]; then
    local start="${BASH_REMATCH[1]}"
    local end="${BASH_REMATCH[2]}"
    if ((start > end)); then
      echo "Error: Invalid range '$input'. Start ($start) cannot be greater than end ($end)." >&2
      return 1
    fi
    seq -s, "$start" "$end"
  elif [[ "$input" =~ ^[1-8](,[1-8])*$ ]]; then
    echo "$input"
  else
    echo "Error: Invalid section '$input'. Use 1-8, 1,5,8, or 'all'." >&2
    return 1
  fi
}

# Parse command-line flags using getopts
while getopts ":p:s:o:n:ah" opt; do
  case "$opt" in
  p) prefix="$OPTARG" ;;
  s) search_term="$OPTARG" ;;
  o) output_file="$OPTARG" ;;
  n)
    sections=$(parse_sections "$OPTARG") || exit 1
    ;;
  a) include_all=true ;;
  h) usage ;;
  \?)
    echo "Invalid option: -$OPTARG" >&2
    usage
    ;;
  :)
    echo "Option -$OPTARG requires an argument." >&2
    usage
    ;;
  esac
done

shift $((OPTIND - 1))

# Allow passing prefix as a plain positional argument if -p wasn't used
if [[ -z "$prefix" && -n "$1" ]]; then
  prefix="$1"
fi

# Generate command list with descriptions
fetch_commands() {
  if [[ "$include_all" == true ]]; then
    compgen -c "$prefix" | sort -u | while read -r cmd; do
      desc=$(whatis -s "$sections" "$cmd" 2>/dev/null | head -n 1)
      echo "${desc:-$cmd - [No man page]}"
    done
  else
    compgen -c "$prefix" | sort -u | xargs -r whatis -s "$sections" 2>/dev/null
  fi
}

# Run lookup and apply optional keyword filter + file output
results=$(fetch_commands)

if [[ -n "$output_file" ]]; then
  # Save clean plain text (without color codes) to file
  if [[ -n "$search_term" ]]; then
    echo "$results" | grep --color=always -i "$search_term" >"$output_file"
  else
    echo "$results" >"$output_file"
  fi
  echo "Saved to: $output_file"
fi

# Print to terminal with color highlighting if searching
if [[ -n "$search_term" ]]; then
  echo "$results" | grep --color=always -i "$search_term"
else
  echo "$results"
fi
