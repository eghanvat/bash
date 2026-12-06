#!/bin/bash

# Usage help
usage() {
  echo "Usage: $(basename "$0") [keyword]"
  echo "  Examples:"
  echo "    $(basename "$0") loop      # Search for loop syntax"
  echo "    $(basename "$0") if        # Search for if/else conditions"
  echo "    $(basename "$0") array     # Search for array operations"
  echo "    $(basename "$0")           # Show all Bash syntax snippets"
  exit 1
}

if [[ "$1" == "-h" || "$1" == "--help" ]]; then
  usage
fi

# Built-in Bash syntax database (separated by '---' blocks)
read -r -d '' SYNTAX_DB << 'DATA'
[VARIABLES & QUOTING]
  name="value"                  # Assign variable (NO spaces around '=')
  echo "$name"                  # Double quotes expand variables
  echo '$name'                  # Single quotes treat everything literally
  val=$(command)                # Command substitution (capture output)
  readonly CONST="fixed"        # Create a read-only constant
---
[IF / ELSE CONDITIONS]
  if [[ "$a" == "$b" ]]; then   # String equality (use == or !=)
    echo "Equal"
  elif [[ -f "$file" ]]; then   # File tests: -f (file), -d (dir), -e (exists), -z (empty string)
    echo "File exists"
  else
    echo "Fallback"
  fi
---
[NUMERIC COMPARISONS]
  if (( count > 5 )); then      # Arithmetic comparison (<, <=, >, >=, ==, !=)
    echo "Greater than 5"
  fi
  (( count++ ))                 # Increment number by 1
  sum=$(( a + b ))              # Basic math calculation
---
[LOOPS: FOR & WHILE]
  for item in a b c; do echo "$item"; done         # Loop over list
  for f in *.txt; do echo "$f"; done               # Loop over files
  for (( i=0; i<5; i++ )); do echo "$i"; done      # C-style counter loop
  while IFS= read -r line; do                      # Read file line-by-line safely
    echo "$line"
  done < "file.txt"
---
[CASE STATEMENT]
  case "$var" in
    start) echo "Starting" ;;
    stop|quit) echo "Stopping" ;;
    *) echo "Default fallback" ;;
  esac
---
[ARRAYS]
  arr=("one" "two" "three")     # Declare indexed array
  echo "${arr[0]}"              # First element
  echo "${arr[@]}"              # All elements
  echo "${#arr[@]}"             # Number of elements in array
  arr+=("four")                 # Append item to array
---
[STRING MANIPULATION & SPLITTING]
  str="path/to/file.txt"
  echo "${#str}"                # String length
  echo "${str:0:4}"             # Substring (offset 0, length 4 -> 'path')
  echo "${str#*/}"              # Remove shortest match from front ('to/file.txt')
  echo "${str##*/}"             # Remove longest match from front ('file.txt')
  echo "${str%.*}"              # Remove extension from back ('path/to/file')
  IFS='/' read -ra parts <<< "$str"   # Split string by '/' into array
---
[FUNCTIONS]
  my_func() {
    local arg1="$1"             # Local variable scoped to function
    echo "Hello $arg1"
    return 0                    # Exit status (0 = success, 1-255 = error)
  }
  my_func "World"               # Call function
---
[GETOPTS (FLAG PARSING)]
  while getopts ":f:v" opt; do
    case "$opt" in
      f) file="$OPTARG" ;;
      v) verbose=true ;;
      \?) echo "Invalid: -$OPTARG" >&2; exit 1 ;;
    esac
  done
  shift $((OPTIND - 1))
---
[REDIRECTION & PIPES]
  cmd > file.txt                # Overwrite file with stdout
  cmd >> file.txt               # Append stdout to file
  cmd 2> err.log                # Redirect stderr (errors) to file
  cmd &> all.log                # Redirect both stdout and stderr
  cmd 2>/dev/null               # Silence all error messages
  cmd1 | cmd2                   # Pipe stdout of cmd1 into stdin of cmd2
DATA

# If no search term is given, display the whole cheat sheet
if [[ -z "$1" ]]; then
  echo "$SYNTAX_DB"
  exit 0
fi

# Search block-by-block using awk (case-insensitive) and highlight matches with grep
echo "$SYNTAX_DB" | awk -v RS='---' -v IGNORECASE=1 -v pat="$1" '
  $0 ~ pat {
    gsub(/^\n+|\n+$/, "", $0)
    print $0 "\n----------------------------------------"
  }
' | grep --color=always -i -E "$1|$"
