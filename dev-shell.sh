#!/usr/bin/env bash
# FONCIER project prompt: a shell with JDK 21 or later selected, ready to build.
#
#   ./dev-shell.sh                     open an interactive bash or zsh
#   ./dev-shell.sh mvn clean package   run one command with the same environment
#
# Set FONCIER_JDK to choose a JDK installation, and FONCIER_SHELL (bash or
# zsh) to choose the shell. The default shell is $SHELL.

# Major version of the JDK in a directory, or nothing
jdk_major() {
    [ -n "$1" ] && [ -x "$1/bin/javac" ] &&
        "$1/bin/javac" -version 2>&1 | sed -n 's/^javac \([0-9]*\).*/\1/p'
}

is_suitable() {
    local major
    major=$(jdk_major "$1")
    [ -n "$major" ] && [ "$major" -ge 21 ]
}

find_jdk() {
    local dir major
    if [ -n "${FONCIER_JDK:-}" ]; then
        # An explicit choice is never silently replaced by another JDK
        is_suitable "$FONCIER_JDK" && printf '%s\n' "$FONCIER_JDK"
        return
    fi
    local candidates=("${JAVA_HOME:-}" /usr/lib/jvm/* "$HOME"/.sdkman/candidates/java/* "$HOME"/.jdks/*)
    if [ -x /usr/libexec/java_home ]; then # macOS
        candidates+=("$(/usr/libexec/java_home -v 21 2>/dev/null)")
    fi
    # Java 21 is the version this project is tested with
    for dir in "${candidates[@]}"; do
        [ "$(jdk_major "$dir")" = 21 ] && { printf '%s\n' "$dir"; return; }
    done
    for dir in "${candidates[@]}"; do
        is_suitable "$dir" && { printf '%s\n' "$dir"; return; }
    done
}

fail() {
    printf 'dev-shell: %s\n' "$1" >&2
    exit 1
}

root=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd) || exit 1
jdk=$(find_jdk)
[ -n "$jdk" ] || fail "no JDK 21 or later found. Install one, or set FONCIER_JDK to its directory."

export JAVA_HOME="$jdk"
export PATH="$JAVA_HOME/bin:$PATH"
export FONCIER_HOME="$root"

command -v mvn >/dev/null 2>&1 || echo "dev-shell: warning: mvn is not on the PATH" >&2

"$root/generate-keys.sh" || fail "could not create the development keys"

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
