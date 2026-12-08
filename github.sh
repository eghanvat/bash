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

# 3. Switch any existing repos inside Desktop/Code to SSH
BASE_DIR="$HOME/Desktop/Code"
mkdir -p "$BASE_DIR"
for dir in "$BASE_DIR"/*/; do
  if [ -d "$dir/.git" ]; then
    repo_name=$(basename "$dir")
    git -C "$dir" remote set-url origin "git@github.com:eghanvat/$repo_name.git"
  fi
done

# 4. Create the bulletproof auto_push.sh script
cat <<'EOF' >"$HOME/auto_push.sh"
#!/bin/bash

# Random delay (0-30s) so multiple machines don't collide at the exact same millisecond
sleep $((RANDOM % 30))

export DISPLAY=:0
export DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$(id -u)/bus"
export GIT_SSH_COMMAND="ssh -i $HOME/.ssh/id_ed25519 -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new"

BASE_DIR="$HOME/Desktop/Code"

for dir in "$BASE_DIR"/*/; do
    if [ -d "$dir/.git" ]; then
        cd "$dir" || continue
        repo_name=$(basename "$dir")

        # Clean up any leftover stuck rebase or merge
        git rebase --abort > /dev/null 2>&1
        git merge --abort > /dev/null 2>&1

        # Commit any local changes
        if [[ -n $(git status --porcelain) ]]; then
            git add -A > /dev/null 2>&1
            git commit -m "Auto-commit: $(date '+%Y-%m-%d %H:%M:%S')" > /dev/null 2>&1
        fi

        # Pull latest changes
        if git rev-parse --abbrev-ref --symbolic-full-name @{u} > /dev/null 2>&1; then
            ERR=$(git pull --no-rebase --no-edit 2>&1)
            if [ $? -ne 0 ]; then
                echo "[$(date)] $repo_name pull error: $ERR" >> "$HOME/git_sync.log"
                notify-send "Git Sync Error: $repo_name" "$ERR"
                continue
            fi
        fi

        # Push changes (with one automatic pull+retry if another machine pushed simultaneously)
        ERR=$(git push -u origin HEAD 2>&1)
        if [ $? -ne 0 ]; then
            git pull --no-rebase --no-edit > /dev/null 2>&1
            ERR=$(git push -u origin HEAD 2>&1)
            if [ $? -ne 0 ]; then
                echo "[$(date)] $repo_name push error: $ERR" >> "$HOME/git_sync.log"
                notify-send "Git Sync Error: $repo_name" "$ERR"
            fi
        fi
    fi
done
EOF

chmod +x "$HOME/auto_push.sh"

# 5. Add the 15-minute cron job (removes any existing duplicates first)
CRON_JOB="*/15 * * * * /bin/bash $HOME/auto_push.sh >/dev/null 2>&1"
(
  crontab -l 2>/dev/null | grep -vF "auto_push.sh"
  echo "$CRON_JOB"
) | crontab -

# 6. Output the SSH key for you to copy into GitHub
echo "=========================================================="
echo "SETUP COMPLETE! Copy the key below and add it to GitHub:"
echo "(Settings -> SSH and GPG keys -> New SSH key)"
echo "=========================================================="
cat "$HOME/.ssh/id_ed25519.pub"
echo "=========================================================="
