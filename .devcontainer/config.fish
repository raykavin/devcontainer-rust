# Linked to ~/.config/fish/conf.d/devcontainer.fish by make setup-shell

# Enable auto-cd
set -g fish_auto_cd 1

# Prompt (only when tide is installed: fisher install IlanCosman/tide@v6)
if status --is-interactive; and functions -q tide
    tide configure --auto
end

# Directory shortcuts
alias ..="cd .."
alias ...="cd ../.."
alias c="clear"

# Git
alias gst="git status"
alias gaa="git add ."
alias gc="git commit -m"
alias gp="git push"
alias gl="git log --oneline --graph --decorate"

# Rust
alias cb="cargo build"
alias cr="cargo run"
alias ct="cargo test"
alias ccl="cargo clippy --all-targets"

# Z (for fast navigation, only when z is installed: fisher install jethrokuan/z)
if functions -q z
    z add (pwd)
end
