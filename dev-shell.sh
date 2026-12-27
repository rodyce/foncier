#!/usr/bin/env bash
# FONCIER project prompt: a shell with JDK 8 selected, ready to build.
#
#   ./dev-shell.sh                     open an interactive bash or zsh
#   ./dev-shell.sh mvn clean package   run one command with the same environment
#
# Set FONCIER_JDK8 to choose a JDK 8 installation, and FONCIER_SHELL (bash or
# zsh) to choose the shell. The default shell is $SHELL.

is_jdk8() {
    [ -n "$1" ] && [ -x "$1/bin/javac" ] &&
        "$1/bin/javac" -version 2>&1 | grep -q '^javac 1\.8\.'
}

find_jdk8() {
    local dir
    if [ -n "${FONCIER_JDK8:-}" ]; then
        # An explicit choice is never silently replaced by another JDK
        is_jdk8 "$FONCIER_JDK8" && printf '%s\n' "$FONCIER_JDK8"
        return
    fi
    if [ -x /usr/libexec/java_home ]; then # macOS
        dir=$(/usr/libexec/java_home -v 1.8 2>/dev/null)
        is_jdk8 "$dir" && { printf '%s\n' "$dir"; return; }
    fi
    for dir in "${JAVA_HOME:-}" \
        /usr/lib/jvm/java-8-openjdk* \
        /usr/lib/jvm/java-1.8* \
        /usr/lib/jvm/*-8 /usr/lib/jvm/*-8-* /usr/lib/jvm/*-8.* \
        "$HOME"/.sdkman/candidates/java/8* \
        "$HOME"/.jdks/*1.8*; do
        is_jdk8 "$dir" && { printf '%s\n' "$dir"; return; }
    done
}

fail() {
    printf 'dev-shell: %s\n' "$1" >&2
    exit 1
}

root=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd) || exit 1
jdk=$(find_jdk8)
[ -n "$jdk" ] || fail "no JDK 8 found. Install one, or set FONCIER_JDK8 to its directory."

export JAVA_HOME="$jdk"
export PATH="$JAVA_HOME/bin:$PATH"
export FONCIER_HOME="$root"

command -v mvn >/dev/null 2>&1 || echo "dev-shell: warning: mvn is not on the PATH" >&2

if [ $# -gt 0 ]; then
    exec "$@"
fi

shell=${FONCIER_SHELL:-${SHELL:-bash}}
tmp=$(mktemp -d "${TMPDIR:-/tmp}/foncier-shell.XXXXXX") || exit 1

banner='echo "FONCIER shell: JAVA_HOME=$JAVA_HOME"
echo "Build with: mvn clean package -DskipTests    (leave with: exit)"
cd "$FONCIER_HOME"'

# The user's own startup files run first, so that they cannot override the JDK.
reapply="export JAVA_HOME=$(printf '%q' "$JAVA_HOME")"'
export PATH="$JAVA_HOME/bin:$PATH"'

case $(basename "$shell") in
zsh)
    export FONCIER_ZDOTDIR="${ZDOTDIR:-$HOME}"
    export FONCIER_TMP="$tmp"
    cat >"$tmp/.zshenv" <<'EOF'
[ -f "$FONCIER_ZDOTDIR/.zshenv" ] && source "$FONCIER_ZDOTDIR/.zshenv"
EOF
    cat >"$tmp/.zshrc" <<EOF
ZDOTDIR="\$FONCIER_ZDOTDIR"
[ -f "\$ZDOTDIR/.zshrc" ] && source "\$ZDOTDIR/.zshrc"
rm -rf -- "\$FONCIER_TMP"
unset FONCIER_TMP FONCIER_ZDOTDIR
$reapply
$banner
if (( \$+functions[p10k] )); then
    # Powerlevel10k redraws the prompt itself, so the marker has to be a segment
    prompt_foncier() { p10k segment -f 208 -t '(foncier)'; }
    typeset -ga POWERLEVEL9K_LEFT_PROMPT_ELEMENTS
    POWERLEVEL9K_LEFT_PROMPT_ELEMENTS=(foncier \$POWERLEVEL9K_LEFT_PROMPT_ELEMENTS)
    p10k reload
else
    # A hook, so that themes which rebuild the prompt keep the marker
    _foncier_prompt() { [[ \$PROMPT == *'(foncier)'* ]] || PROMPT="(foncier) \$PROMPT"; }
    autoload -Uz add-zsh-hook && add-zsh-hook precmd _foncier_prompt
fi
EOF
    ZDOTDIR="$tmp" exec "$shell" -i
    ;;
bash)
    cat >"$tmp/bashrc" <<EOF
[ -f "\$HOME/.bashrc" ] && source "\$HOME/.bashrc"
rm -rf -- $(printf '%q' "$tmp")
$reapply
$banner
PS1="(foncier) \$PS1"
EOF
    exec "$shell" --rcfile "$tmp/bashrc" -i
    ;;
*)
    rm -rf -- "$tmp"
    echo "dev-shell: $(basename "$shell") is not supported, using bash" >&2
    FONCIER_SHELL=bash exec "$root/dev-shell.sh"
    ;;
esac
