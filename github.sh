#!/bin/bash

# 1. Set global Git identity
git config --global user.name "eghanvat"
git config --global user.email "sujeetgha@gmail.com"

# 2. Generate passphrase-less SSH key (only if one doesn't already exist)
if [ ! -f "$HOME/.ssh/id_ed25519" ]; then
  mkdir -p "$HOME/.ssh"
  ssh-keygen -t ed25519 -C "sujeetgha@gmail.com" -f "$HOME/.ssh/id_ed25519" -N ""
fi

# Add GitHub to known_hosts silently so SSH never prompts "yes/no"
ssh-keyscan -H github.com >>"$HOME/.ssh/known_hosts" 2>/dev/null

# 3. Switch all repos inside Desktop/Code to SSH
BASE_DIR="$HOME/Desktop/Code"
if [ -d "$BASE_DIR" ]; then
  for dir in "$BASE_DIR"/*/; do
    if [ -d "$dir/.git" ]; then
      repo_name=$(basename "$dir")
      git -C "$dir" remote set-url origin "git@github.com:eghanvat/$repo_name.git"
    fi
  done
fi

# 4. Create the two-way sync auto_push.sh script with error-only desktop notifications
cat <<'EOF' >"$HOME/auto_push.sh"
#!/bin/bash

# Required so cron can send GUI notifications to your Xubuntu desktop session
export DISPLAY=:0
export DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$(id -u)/bus"

BASE_DIR="$HOME/Desktop/Code"

for dir in "$BASE_DIR"/*/; do
    if [ -d "$dir/.git" ]; then
        cd "$dir" || continue
        repo_name=$(basename "$dir")

        # Commit any local changes first
        if [[ -n $(git status --porcelain) ]]; then
            git add -A > /dev/null 2>&1
            git commit -m "Auto-commit: $(date '+%Y-%m-%d %H:%M:%S')" > /dev/null 2>&1
        fi

        # Pull latest changes from GitHub; notify if there is a conflict or error
        if ! git pull --rebase > /dev/null 2>&1; then
            notify-send -u critical "Git Sync Error: $repo_name" "Failed to pull/rebase changes. Check for merge conflicts."
            continue
        fi

        # Push local commits to GitHub; notify if push fails
        if ! git push > /dev/null 2>&1; then
            notify-send -u critical "Git Sync Error: $repo_name" "Failed to push changes to GitHub."
        fi
    fi
done
EOF

chmod +x "$HOME/auto_push.sh"

# 5. Add the 15-minute cron job (avoids duplicates if run multiple times)
CRON_JOB="*/15 * * * * /bin/bash $HOME/auto_push.sh >/dev/null 2>&1"
(
  crontab -l 2>/dev/null | grep -vF "$HOME/auto_push.sh"
  echo "$CRON_JOB"
) | crontab -

# 6. Output the SSH key for you to copy into GitHub
echo "=========================================================="
echo "SETUP COMPLETE! Copy the key below and add it to GitHub:"
echo "(Settings -> SSH and GPG keys -> New SSH key)"
echo "=========================================================="
cat "$HOME/.ssh/id_ed25519.pub"
echo "=========================================================="
