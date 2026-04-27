#
# rigel.zsh-theme — Rigel ZSH Prompt Theme
# License: MIT (inherits from the repository's LICENSE)
#
# Standalone ZSH prompt theme functionally inspired by Powerlevel10k but
# colored exclusively from the Rigel palette (estilo/palettes/rigel.yml).
# No runtime dependency on any third-party prompt framework.
#

emulate -L zsh

# ---------------------------------------------------------------------------
# ZSH version gate
# ---------------------------------------------------------------------------

autoload -Uz is-at-least
if ! is-at-least 5.8; then
    print -u2 "rigel.zsh-theme: requires ZSH 5.8+, found $ZSH_VERSION"
    return 0
fi

zmodload zsh/datetime 2>/dev/null
zmodload zsh/system   2>/dev/null

# ---------------------------------------------------------------------------
# Rigel palette
# Every distinct hex below is sourced from estilo/palettes/rigel.yml.
# ---------------------------------------------------------------------------

typeset -gA RIGEL_PALETTE=(
    success            '#7fc06e'
    error              '#c43060'
    warning            '#f08e48'
    accent             '#1c8db2'
    muted              '#517f8d'
    dir                '#1c8db2'
    git_clean          '#7fc06e'
    git_dirty          '#f08e48'
    git_loading        '#517f8d'
    host               '#c694ff'
    runtime            '#00cccc'
    time               '#517f8d'
    prompt_symbol_ok   '#7fc06e'
    prompt_symbol_err  '#c43060'
)

# Precomputed hex → xterm 256 approximation table. Covers every hex used by
# RIGEL_PALETTE plus the canonical foreground / background entries.
typeset -gA __rigel_hex_to_256=(
    '#7fc06e' 114
    '#c43060' 161
    '#f08e48' 215
    '#1c8db2' 31
    '#517f8d' 66
    '#c694ff' 141
    '#00cccc' 44
    '#e6e6dc' 254
    '#002635' 235
    '#001a25' 234
    '#194b5e' 23
    '#77929e' 109
    '#b7cff9' 153
    '#9cf087' 120
    '#ff5a67' 203
    '#ffcc1b' 220
)

# ---------------------------------------------------------------------------
# Color-mode detection + color emitters
# ---------------------------------------------------------------------------

typeset -g __rigel_color_mode=

__rigel_detect_color_mode() {
    local requested="${RIGEL_COLOR_MODE:-auto}"
    case "$requested" in
        truecolor|256) __rigel_color_mode=$requested; return 0 ;;
        auto) ;;
        *)
            print -u2 "rigel.zsh-theme: invalid RIGEL_COLOR_MODE=$requested, using auto"
            ;;
    esac

    if [[ -n ${COLORTERM-} ]]; then
        case "$COLORTERM" in
            truecolor|24bit) __rigel_color_mode=truecolor; return 0 ;;
        esac
    fi
    case "${TERM-}" in
        *-direct|*-truecolor) __rigel_color_mode=truecolor; return 0 ;;
    esac
    local n
    n=$(tput colors 2>/dev/null) || n=8
    if (( n >= 256 )); then
        __rigel_color_mode=256
    else
        __rigel_color_mode=256
    fi
}

# Decompose "#RRGGBB" into the integers __rigel_rgb_{r,g,b}.
typeset -gi __rigel_rgb_r=0 __rigel_rgb_g=0 __rigel_rgb_b=0
__rigel_hex_to_rgb() {
    local hex="${1#\#}"
    __rigel_rgb_r=$((16#${hex[1,2]}))
    __rigel_rgb_g=$((16#${hex[3,4]}))
    __rigel_rgb_b=$((16#${hex[5,6]}))
}

# Emit foreground color escape wrapped in %{ %} so prompt-width math is correct.
# Arg: palette role key (resolved via RIGEL_PALETTE).
__rigel_fg() {
    local hex="${RIGEL_PALETTE[$1]-}"
    [[ -z $hex ]] && return 0
    if [[ $__rigel_color_mode == truecolor ]]; then
        __rigel_hex_to_rgb "$hex"
        print -n -- "%{"$'\e'"[38;2;${__rigel_rgb_r};${__rigel_rgb_g};${__rigel_rgb_b}m%}"
    else
        local idx="${__rigel_hex_to_256[$hex]:-7}"
        print -n -- "%{"$'\e'"[38;5;${idx}m%}"
    fi
}

__rigel_bg() {
    local hex="${RIGEL_PALETTE[$1]-}"
    [[ -z $hex ]] && return 0
    if [[ $__rigel_color_mode == truecolor ]]; then
        __rigel_hex_to_rgb "$hex"
        print -n -- "%{"$'\e'"[48;2;${__rigel_rgb_r};${__rigel_rgb_g};${__rigel_rgb_b}m%}"
    else
        local idx="${__rigel_hex_to_256[$hex]:-0}"
        print -n -- "%{"$'\e'"[48;5;${idx}m%}"
    fi
}

__rigel_reset() { print -n -- "%{"$'\e'"[0m%}"; }


# ---------------------------------------------------------------------------
# Glyph mode lookup
# ---------------------------------------------------------------------------

typeset -gA __rigel_glyphs_nerd=(
    branch        $'\ue0a0'
    prompt        $'\u276f'
    git_clean     $'\u2714'
    git_dirty     $'\u00b1'
    git_loading   $'\u2026'
    git_ahead     $'\u2191'
    git_behind    $'\u2193'
    git_staged    $'\u271a'
    git_untracked $'\u003f'
    error         $'\u2718'
    elapsed       $'\u23f1'
    runtime       $'\u2b22'
    venv          $'\ue73c'
    jobs          $'\u2630'
    host          $'\uf108'
    clock         $'\u23f0'
    home          $'\u2302'
    sep           $'\u2502'
)

typeset -gA __rigel_glyphs_ascii=(
    branch        'git:'
    prompt        '>'
    git_clean     'OK'
    git_dirty     '*'
    git_loading   '..'
    git_ahead     '^'
    git_behind    'v'
    git_staged    '+'
    git_untracked '?'
    error         'x'
    elapsed       ''
    runtime       ''
    venv          ''
    jobs          '%'
    host          '@'
    clock         ''
    home          '~'
    sep           '|'
)

__rigel_glyph() {
    local key="$1"
    if [[ ${RIGEL_GLYPH_MODE:-nerd} == ascii ]]; then
        print -n -- "${__rigel_glyphs_ascii[$key]-}"
    else
        print -n -- "${__rigel_glyphs_nerd[$key]-}"
    fi
}

# ---------------------------------------------------------------------------
# Configuration defaults + validation
# ---------------------------------------------------------------------------

__rigel_normalize_bool() {
    local var=$1 default=$2
    local val=${(P)var}
    case "$val" in
        1|true|TRUE|yes|on)   typeset -g $var=1 ;;
        0|false|FALSE|no|off) typeset -g $var=0 ;;
        *)
            print -u2 "rigel.zsh-theme: invalid $var=$val, using $default"
            typeset -g $var=$default
            ;;
    esac
}

__rigel_normalize_uint() {
    local var=$1
    local val=${(P)var}
    if [[ $val != <-> ]]; then
        print -u2 "rigel.zsh-theme: invalid $var=$val, must be non-negative integer"
        typeset -g $var=0
    fi
}

__rigel_apply_defaults() {
    : ${RIGEL_LAYOUT_MODE:=single}
    : ${RIGEL_GLYPH_MODE:=nerd}
    : ${RIGEL_COLOR_MODE:=auto}
    : ${RIGEL_TRANSIENT_PROMPT:=1}
    : ${RIGEL_DIR_TRUNCATE_LENGTH:=0}
    : ${RIGEL_ELAPSED_THRESHOLD_SEC:=3}
    : ${RIGEL_GIT_LOADING_GLYPH_MS:=100}
    : ${RIGEL_GIT_CACHE_TTL_SEC:=30}
    : ${RIGEL_CLOCK_FORMAT:='%H:%M'}
    : ${RIGEL_SEGMENT_HOST:=auto}
    : ${RIGEL_SEGMENT_DIR:=1}
    : ${RIGEL_SEGMENT_GIT:=1}
    : ${RIGEL_SEGMENT_RUNTIME_NODE:=1}
    : ${RIGEL_SEGMENT_VENV:=1}
    : ${RIGEL_SEGMENT_JOBS:=1}
    : ${RIGEL_SEGMENT_EXIT_STATUS:=1}
    : ${RIGEL_SEGMENT_ELAPSED:=1}
    : ${RIGEL_SEGMENT_CLOCK:=0}

    case "$RIGEL_LAYOUT_MODE" in
        single|two-line) ;;
        *) print -u2 "rigel.zsh-theme: invalid RIGEL_LAYOUT_MODE=$RIGEL_LAYOUT_MODE, using 'single'"
           RIGEL_LAYOUT_MODE=single ;;
    esac
    case "$RIGEL_GLYPH_MODE" in
        nerd|ascii) ;;
        *) print -u2 "rigel.zsh-theme: invalid RIGEL_GLYPH_MODE=$RIGEL_GLYPH_MODE, using 'nerd'"
           RIGEL_GLYPH_MODE=nerd ;;
    esac
    case "$RIGEL_COLOR_MODE" in
        auto|truecolor|256) ;;
        *) print -u2 "rigel.zsh-theme: invalid RIGEL_COLOR_MODE=$RIGEL_COLOR_MODE, using 'auto'"
           RIGEL_COLOR_MODE=auto ;;
    esac
    case "$RIGEL_SEGMENT_HOST" in
        auto) ;;
        1|true|TRUE|yes|on)    RIGEL_SEGMENT_HOST=1 ;;
        0|false|FALSE|no|off)  RIGEL_SEGMENT_HOST=0 ;;
        *) print -u2 "rigel.zsh-theme: invalid RIGEL_SEGMENT_HOST=$RIGEL_SEGMENT_HOST, using 'auto'"
           RIGEL_SEGMENT_HOST=auto ;;
    esac

    __rigel_normalize_bool RIGEL_TRANSIENT_PROMPT 1
    local v
    for v in DIR GIT RUNTIME_NODE VENV JOBS EXIT_STATUS ELAPSED CLOCK; do
        __rigel_normalize_bool "RIGEL_SEGMENT_${v}" 1
    done
    for v in RIGEL_DIR_TRUNCATE_LENGTH RIGEL_ELAPSED_THRESHOLD_SEC RIGEL_GIT_LOADING_GLYPH_MS RIGEL_GIT_CACHE_TTL_SEC; do
        __rigel_normalize_uint "$v"
    done
}


# ---------------------------------------------------------------------------
# Prompt segment registry
# ---------------------------------------------------------------------------

typeset -gA __rigel_seg_predicate
typeset -gA __rigel_seg_render
typeset -gA __rigel_seg_palette
typeset -gA __rigel_seg_glyph
typeset -ga __rigel_left_segments=()
typeset -ga __rigel_right_segments=()

# __rigel_register_segment <name> <side> <predicate> <render> <palette_role> <glyph_key>
__rigel_register_segment() {
    local name=$1 side=$2 predicate=$3 render=$4 palette_role=$5 glyph_key=$6
    __rigel_seg_predicate[$name]=$predicate
    __rigel_seg_render[$name]=$render
    __rigel_seg_palette[$name]=$palette_role
    __rigel_seg_glyph[$name]=$glyph_key
    case "$side" in
        left)
            (( ${__rigel_left_segments[(I)$name]} )) || __rigel_left_segments+=("$name")
            ;;
        right)
            (( ${__rigel_right_segments[(I)$name]} )) || __rigel_right_segments+=("$name")
            ;;
        *)
            print -u2 "rigel.zsh-theme: __rigel_register_segment: invalid side '$side' for '$name'"
            return 1
            ;;
    esac
}

# Resolve RIGEL_SEGMENT_<NAME> for a segment, returning 0 when the segment
# should render and 1 otherwise. Honors the 'auto' value used by 'host'.
__rigel_segment_enabled() {
    local name=$1
    local var="RIGEL_SEGMENT_${(U)name}"
    local val=${(P)var-1}
    case "$val" in
        0) return 1 ;;
        auto) [[ -n ${SSH_CONNECTION-} ]] ;;
        *) return 0 ;;
    esac
}

# ---------------------------------------------------------------------------
# Hooks + command timing
# ---------------------------------------------------------------------------

autoload -Uz add-zsh-hook

typeset -g  __rigel_cmd_started_at=
typeset -g  __rigel_last_exit=0
typeset -gF __rigel_cmd_elapsed=0

__rigel_preexec() {
    __rigel_cmd_started_at=$EPOCHREALTIME
}

__rigel_precmd() {
    __rigel_last_exit=$?
    if [[ -n $__rigel_cmd_started_at ]]; then
        __rigel_cmd_elapsed=$(( EPOCHREALTIME - __rigel_cmd_started_at ))
        __rigel_cmd_started_at=
    else
        __rigel_cmd_elapsed=0
    fi
    __rigel_apply_defaults
    __rigel_detect_color_mode
    # Side-effecting per-segment setup runs in the parent shell so cache
    # updates persist; segment render functions stay pure (they execute in
    # $(...) subshells and cannot mutate global state).
    __rigel_git_precmd
    __rigel_build_prompt
}

__rigel_chpwd() {
    # Invalidate per-prompt caches and cancel any in-flight git computation
    # for the previous work-tree.
    __rigel_git_worktree_checked=0
    __rigel_git_worktree_root=
    __rigel_git_cancel_async 2>/dev/null
    __rigel_node_pkg_checked=0
    __rigel_node_pkg_root=
    __rigel_node_version=
}

# ---------------------------------------------------------------------------
# Prompt builder, RPROMPT auto-suppression, two-line layout
# ---------------------------------------------------------------------------

# Compute visible width of a prompt string, ignoring %{...%} escape regions.
__rigel_visible_len() {
    local s=${1-}
    local result= i=1 n=${#s}
    while (( i <= n )); do
        if [[ ${s[i]} == '%' && ${s[i+1]} == '{' ]]; then
            i=$(( i + 2 ))
            while (( i <= n )); do
                if [[ ${s[i]} == '%' && ${s[i+1]} == '}' ]]; then
                    i=$(( i + 2 ))
                    break
                fi
                i=$(( i + 1 ))
            done
        else
            result+=${s[i]}
            i=$(( i + 1 ))
        fi
    done
    print -n -- ${#result}
}

__rigel_render_side() {
    local side=$1
    local segment frag
    local -a list
    if [[ $side == left ]]; then
        list=("${__rigel_left_segments[@]}")
    else
        list=("${__rigel_right_segments[@]}")
    fi
    local out=
    for segment in "${list[@]}"; do
        # prompt_char is rendered separately by __rigel_build_prompt so the
        # two-line layout can place a newline before it.
        [[ $segment == prompt_char ]] && continue
        __rigel_segment_enabled "$segment" || continue
        if "${__rigel_seg_predicate[$segment]}"; then
            frag=$("${__rigel_seg_render[$segment]}")
            [[ -z $frag ]] && continue
            [[ -n $out ]] && out+=' '
            out+=$frag
        fi
    done
    print -rn -- "$out"
}

# Render the prompt-character segment standalone — used both as an in-line
# segment (single-line) and as the line-2 prompt (two-line + transient).
__rigel_render_prompt_char() {
    local role=prompt_symbol_ok
    (( __rigel_last_exit != 0 )) && role=prompt_symbol_err
    print -n -- "$(__rigel_fg "$role")$(__rigel_glyph prompt)$(__rigel_reset)"
}

__rigel_build_prompt() {
    local left right
    left=$(__rigel_render_side left)
    right=$(__rigel_render_side right)

    # Auto-suppress RPROMPT when the line would overflow.
    local cols=${COLUMNS:-80}
    local lvis rvis
    lvis=$(__rigel_visible_len "$left")
    rvis=$(__rigel_visible_len "$right")
    if (( cols - lvis - 4 < rvis )); then
        right=
    fi

    local pchar
    pchar=$(__rigel_render_prompt_char)

    if [[ $RIGEL_LAYOUT_MODE == two-line ]]; then
        # Newline before the input prompt; RPROMPT stays on line 1.
        if [[ -n $left ]]; then
            PROMPT="${left}"$'\n'"${pchar} "
        else
            PROMPT="${pchar} "
        fi
    else
        if [[ -n $left ]]; then
            PROMPT="${left} ${pchar} "
        else
            PROMPT="${pchar} "
        fi
    fi
    RPROMPT="${right}"
}


# ---------------------------------------------------------------------------
# Transient prompt
# ---------------------------------------------------------------------------

__rigel_transient_widget() {
    if [[ ${RIGEL_TRANSIENT_PROMPT:-1} == 1 ]]; then
        PROMPT="$(__rigel_render_prompt_char) "
        RPROMPT=
        zle && zle reset-prompt
    fi
}

zle -N zle-line-finish __rigel_transient_widget 2>/dev/null

# ===========================================================================
# Core segments
# ===========================================================================

# dir segment --------------------------------------------------------------

__rigel_predicate_dir() { return 0 }

__rigel_render_dir() {
    local color reset glyph
    color=$(__rigel_fg dir)
    reset=$(__rigel_reset)
    local truncate=${RIGEL_DIR_TRUNCATE_LENGTH:-0}
    local pwd_format
    if (( truncate > 0 )); then
        # Keep at most N path components (zsh prompt escape).
        pwd_format="%${truncate}~"
    else
        pwd_format='%~'
    fi
    print -n -- "${color}${pwd_format}${reset}"
}

# exit_status segment ------------------------------------------------------

__rigel_predicate_exit_status() {
    (( __rigel_last_exit != 0 ))
}

__rigel_render_exit_status() {
    local color reset glyph
    color=$(__rigel_fg error)
    reset=$(__rigel_reset)
    glyph=$(__rigel_glyph error)
    if [[ -n $glyph ]]; then
        print -n -- "${color}${glyph} ${__rigel_last_exit}${reset}"
    else
        print -n -- "${color}${__rigel_last_exit}${reset}"
    fi
}

# prompt_char segment ------------------------------------------------------
# Rendered specially by __rigel_build_prompt to support two-line layout.

__rigel_predicate_prompt_char() { return 0 }


# Git state cache ----------------------------------------------------------
# Cache entries are pipe-delimited records:
#   <branch>|<dirty>|<ahead>|<behind>|<staged>|<untracked>|<computed_at>|<computing>
# Special branch values: DETACHED, REBASING, MERGING, CHERRY-PICK, BISECTING.

typeset -gA __rigel_git_cache

__rigel_git_state_get() {
    print -n -- "${__rigel_git_cache[$1]-}"
}

__rigel_git_state_set() {
    __rigel_git_cache[$1]=$2
}

# Per-prompt cached repo membership (cleared on chpwd).
typeset -g __rigel_git_worktree_root=
typeset -g __rigel_git_worktree_checked=0

__rigel_git_locate_worktree() {
    if (( __rigel_git_worktree_checked )); then
        return $(( ${#__rigel_git_worktree_root} == 0 ))
    fi
    __rigel_git_worktree_checked=1
    __rigel_git_worktree_root=
    # Pure-zsh stat walk-up so this fast check doesn't itself invoke `git`,
    # which may be wrapped/slow on test fixtures or large monorepos.
    local dir=$PWD
    while [[ -n $dir && $dir != / ]]; do
        if [[ -d $dir/.git || -f $dir/.git ]]; then
            __rigel_git_worktree_root=$dir
            break
        fi
        dir=${dir:h}
    done
    [[ -n $__rigel_git_worktree_root ]]
}

# Async git computation ----------------------------------------------------

typeset -g  __rigel_git_async_fd=
typeset -g  __rigel_git_async_pid=
typeset -g  __rigel_git_async_worktree=
typeset -gF __rigel_git_async_started_at=0

# Synchronous git status worker — invoked inside the forked subshell.
__rigel_git_compute_sync() {
    local worktree=$1
    cd -q -- "$worktree" 2>/dev/null || return 0
    local git_dir branch=
    git_dir=$(command git rev-parse --git-dir 2>/dev/null) || return 0
    if   [[ -d "$git_dir/rebase-merge" || -d "$git_dir/rebase-apply" ]]; then branch=REBASING
    elif [[ -f "$git_dir/MERGE_HEAD" ]];        then branch=MERGING
    elif [[ -f "$git_dir/CHERRY_PICK_HEAD" ]];  then branch=CHERRY-PICK
    elif [[ -f "$git_dir/BISECT_LOG" ]];        then branch=BISECTING
    fi
    if [[ -z $branch ]]; then
        branch=$(command git symbolic-ref --short HEAD 2>/dev/null) || \
        branch=$(command git rev-parse --short HEAD 2>/dev/null) || branch=
        if [[ -z $(command git symbolic-ref HEAD 2>/dev/null) && -n $branch ]]; then
            branch="DETACHED:$branch"
        fi
    fi
    local dirty=0 ahead=0 behind=0 staged=0 untracked=0
    local line
    while IFS= read -r line; do
        case "$line" in
            '# branch.ab '*)
                local rest=${line#'# branch.ab '}
                ahead=${${rest%% *}#+}
                behind=${${rest##* }#-}
                ;;
            '? '*) untracked=1; dirty=1 ;;
            '1 '*|'2 '*)
                dirty=1
                local fields=("${(@s: :)line}")
                local xy=${fields[2]}
                [[ ${xy[1]} != '.' ]] && staged=1
                ;;
            'u '*) dirty=1; staged=1 ;;
        esac
    done < <(command git status --porcelain=v2 --branch 2>/dev/null)
    print -r -- "${branch}|${dirty}|${ahead}|${behind}|${staged}|${untracked}|${EPOCHREALTIME}|0"
}

__rigel_git_cancel_async() {
    if [[ -n $__rigel_git_async_fd ]]; then
        zle -F $__rigel_git_async_fd 2>/dev/null
        exec {__rigel_git_async_fd}<&- 2>/dev/null
        __rigel_git_async_fd=
    fi
    if [[ -n $__rigel_git_async_pid ]]; then
        kill $__rigel_git_async_pid 2>/dev/null
        __rigel_git_async_pid=
    fi
    __rigel_git_async_worktree=
}

__rigel_git_compute_async() {
    local worktree=$1
    __rigel_git_cancel_async

    # Mark the cache entry as computing while keeping any prior value.
    # Record format: branch|dirty|ahead|behind|staged|untracked|computed_at|computing
    local prior="${__rigel_git_cache[$worktree]-}"
    if [[ -n $prior ]]; then
        __rigel_git_cache[$worktree]="${prior%|*}|1"
    else
        __rigel_git_cache[$worktree]="|0|0|0|0|0||1"
    fi

    local fd
    exec {fd}< <(__rigel_git_compute_sync "$worktree" 2>/dev/null)
    __rigel_git_async_fd=$fd
    __rigel_git_async_worktree=$worktree
    __rigel_git_async_started_at=$EPOCHREALTIME

    if [[ -o interactive ]] || [[ -n ${__RIGEL_NO_SYNC_DRAIN-} ]]; then
        # Real prompts: register the ZLE fd handler and let the editor drain
        # the pipe. The __RIGEL_NO_SYNC_DRAIN escape hatch lets the contract
        # tests observe the in-flight "computing" state.
        zle -F $fd __rigel_git_on_ready 2>/dev/null
        return 0
    fi
    # Non-interactive context (e.g. test harness): drain synchronously so the
    # cache is populated before the prompt is rendered.
    __rigel_git_on_ready $fd
}

# Async-result handler -----------------------------------------------------

__rigel_git_on_ready() {
    local fd=$1
    local record=
    IFS= read -r record <&$fd
    exec {fd}<&- 2>/dev/null
    zle -F $fd 2>/dev/null
    if [[ $fd == $__rigel_git_async_fd ]]; then
        __rigel_git_async_fd=
        __rigel_git_async_pid=
    fi
    if [[ -n $record && -n $__rigel_git_async_worktree ]]; then
        __rigel_git_cache[$__rigel_git_async_worktree]=$record
    fi
    __rigel_git_async_worktree=
    zle -I 2>/dev/null && zle reset-prompt 2>/dev/null
}

# git segment --------------------------------------------------------------

# Per-prompt setup: locate the worktree, decide whether to refresh the cache,
# and spawn an async git status if needed. Runs in the parent shell from
# __rigel_precmd so cache updates persist.
__rigel_git_precmd() {
    __rigel_git_locate_worktree || return 0
    local root=$__rigel_git_worktree_root
    local entry=${__rigel_git_cache[$root]-}
    local now=$EPOCHREALTIME
    local ttl=${RIGEL_GIT_CACHE_TTL_SEC:-30}

    local needs_refresh=0
    if [[ -z $entry ]]; then
        needs_refresh=1
    else
        # Re-parse just the computed_at field (7th, before computing flag).
        local rest=$entry
        rest=${rest#*|}; rest=${rest#*|}; rest=${rest#*|}
        rest=${rest#*|}; rest=${rest#*|}; rest=${rest#*|}
        local computed_at=${rest%%|*}
        : ${computed_at:=0}
        if (( ttl > 0 )) && (( now - computed_at > ttl )); then
            needs_refresh=1
        fi
    fi
    if (( needs_refresh )) && [[ -z $__rigel_git_async_fd ]]; then
        __rigel_git_compute_async "$root"
    fi
}

__rigel_predicate_git() {
    [[ -n $__rigel_git_worktree_root ]]
}

__rigel_render_git() {
    local root=$__rigel_git_worktree_root
    [[ -z $root ]] && return 0

    local entry=${__rigel_git_cache[$root]-}
    [[ -z $entry ]] && return 0

    # Peel fields one at a time so empty leading fields (e.g. unknown branch
    # in the "computing" marker) survive parsing.
    local rest=$entry
    local branch=${rest%%|*};      rest=${rest#*|}
    local dirty=${rest%%|*};       rest=${rest#*|}
    local ahead=${rest%%|*};       rest=${rest#*|}
    local behind=${rest%%|*};      rest=${rest#*|}
    local staged=${rest%%|*};      rest=${rest#*|}
    local untracked=${rest%%|*};   rest=${rest#*|}
    local computed_at=${rest%%|*}; rest=${rest#*|}
    local computing=$rest
    : ${dirty:=0} ${ahead:=0} ${behind:=0} ${staged:=0} ${untracked:=0} ${computed_at:=0} ${computing:=0}

    local color reset glyph branch_glyph
    reset=$(__rigel_reset)
    branch_glyph=$(__rigel_glyph branch)

    # Special states keep their loud color (warning/orange).
    case "$branch" in
        REBASING|MERGING|CHERRY-PICK|BISECTING)
            color=$(__rigel_fg warning)
            print -n -- "${color}${branch_glyph} ${branch}${reset}"
            return 0
            ;;
        DETACHED:*)
            color=$(__rigel_fg warning)
            print -n -- "${color}${branch_glyph} DETACHED@${branch#DETACHED:}${reset}"
            return 0
            ;;
    esac

    # No cached branch yet — show loading indicator only after the threshold.
    if [[ -z $branch ]]; then
        local elapsed_ms=$(( (EPOCHREALTIME - __rigel_git_async_started_at) * 1000 ))
        if (( elapsed_ms < ${RIGEL_GIT_LOADING_GLYPH_MS:-100} )); then
            return 0
        fi
        color=$(__rigel_fg git_loading)
        glyph=$(__rigel_glyph git_loading)
        print -n -- "${color}${branch_glyph} ${glyph}${reset}"
        return 0
    fi

    if (( dirty )); then
        color=$(__rigel_fg git_dirty)
        glyph=$(__rigel_glyph git_dirty)
    else
        color=$(__rigel_fg git_clean)
        glyph=$(__rigel_glyph git_clean)
    fi

    local extras=
    if (( computing )); then
        extras+=" $(__rigel_fg git_loading)$(__rigel_glyph git_loading)${color}"
    fi
    if (( ahead > 0 )); then
        extras+=" $(__rigel_glyph git_ahead)${ahead}"
    fi
    if (( behind > 0 )); then
        extras+=" $(__rigel_glyph git_behind)${behind}"
    fi
    if (( staged )); then
        extras+=" $(__rigel_glyph git_staged)"
    fi

    print -n -- "${color}${branch_glyph} ${branch} ${glyph}${extras}${reset}"
}



# ===========================================================================
# Contextual segments
# ===========================================================================

# elapsed segment ----------------------------------------------------------

__rigel_predicate_elapsed() {
    local threshold=${RIGEL_ELAPSED_THRESHOLD_SEC:-3}
    (( threshold > 0 )) && (( __rigel_cmd_elapsed >= threshold ))
}

__rigel_format_elapsed() {
    # Truncate any fractional component without relying on zsh/mathfunc.
    local secs=$1
    local total=${secs%.*}
    : ${total:=0}
    if (( total < 60 )); then
        print -n -- "${total}s"
    elif (( total < 3600 )); then
        print -n -- "$(( total / 60 ))m$(( total % 60 ))s"
    else
        print -n -- "$(( total / 3600 ))h$(( (total % 3600) / 60 ))m"
    fi
}

__rigel_render_elapsed() {
    local color reset glyph
    color=$(__rigel_fg time)
    reset=$(__rigel_reset)
    glyph=$(__rigel_glyph elapsed)
    local val
    val=$(__rigel_format_elapsed "$__rigel_cmd_elapsed")
    if [[ -n $glyph ]]; then
        print -n -- "${color}${glyph} ${val}${reset}"
    else
        print -n -- "${color}${val}${reset}"
    fi
}

# host segment -------------------------------------------------------------

__rigel_predicate_host() { return 0 }

__rigel_render_host() {
    local color reset glyph
    color=$(__rigel_fg host)
    reset=$(__rigel_reset)
    glyph=$(__rigel_glyph host)
    if [[ -n $glyph ]]; then
        print -n -- "${color}${glyph} %n@%m${reset}"
    else
        print -n -- "${color}%n@%m${reset}"
    fi
}

# runtime_node segment -----------------------------------------------------

typeset -g __rigel_node_pkg_root=
typeset -g __rigel_node_pkg_checked=0
typeset -g __rigel_node_version=

__rigel_predicate_runtime_node() {
    if (( ! __rigel_node_pkg_checked )); then
        __rigel_node_pkg_checked=1
        __rigel_node_pkg_root=
        __rigel_node_version=
        local dir=$PWD
        while [[ -n $dir && $dir != / ]]; do
            if [[ -f $dir/package.json ]]; then
                __rigel_node_pkg_root=$dir
                break
            fi
            dir=${dir:h}
        done
        if [[ -n $__rigel_node_pkg_root ]] && (( $+commands[node] )); then
            __rigel_node_version=$(command node --version 2>/dev/null) || __rigel_node_version=
        fi
    fi
    [[ -n $__rigel_node_pkg_root && -n $__rigel_node_version ]]
}

__rigel_render_runtime_node() {
    local color=$(__rigel_fg runtime) reset=$(__rigel_reset)
    local glyph=$(__rigel_glyph runtime)
    if [[ -n $glyph ]]; then
        print -n -- "${color}${glyph} ${__rigel_node_version}${reset}"
    else
        print -n -- "${color}node ${__rigel_node_version}${reset}"
    fi
}

# clock / jobs / venv segments ---------------------------------------------

__rigel_predicate_clock() { return 0 }

__rigel_render_clock() {
    local color reset glyph
    color=$(__rigel_fg time)
    reset=$(__rigel_reset)
    glyph=$(__rigel_glyph clock)
    local stamp
    stamp=$(strftime "${RIGEL_CLOCK_FORMAT:-%H:%M}" "${EPOCHSECONDS}" 2>/dev/null) || stamp=
    [[ -z $stamp ]] && return 0
    if [[ -n $glyph ]]; then
        print -n -- "${color}${glyph} ${stamp}${reset}"
    else
        print -n -- "${color}${stamp}${reset}"
    fi
}

__rigel_predicate_jobs() {
    local n=${(%):-%j}
    (( n > 0 ))
}

__rigel_render_jobs() {
    local color reset glyph
    color=$(__rigel_fg muted)
    reset=$(__rigel_reset)
    glyph=$(__rigel_glyph jobs)
    print -n -- "${color}${glyph} %j${reset}"
}

__rigel_predicate_venv() {
    [[ -n ${VIRTUAL_ENV-} ]]
}

__rigel_render_venv() {
    local color reset glyph name
    color=$(__rigel_fg runtime)
    reset=$(__rigel_reset)
    glyph=$(__rigel_glyph venv)
    name=${VIRTUAL_ENV:t}
    if [[ -n $glyph ]]; then
        print -n -- "${color}${glyph} ${name}${reset}"
    else
        print -n -- "${color}venv:${name}${reset}"
    fi
}



# ---------------------------------------------------------------------------
# Initialization — runs once at theme-source time
# ---------------------------------------------------------------------------

# Idempotent: if the theme is sourced twice in the same shell, drop existing
# hook wiring before re-adding so we don't fire each hook multiple times.
add-zsh-hook -d preexec __rigel_preexec 2>/dev/null
add-zsh-hook -d precmd  __rigel_precmd  2>/dev/null
add-zsh-hook -d chpwd   __rigel_chpwd   2>/dev/null

__rigel_apply_defaults
__rigel_detect_color_mode

# Register all segments. Left side renders in order; prompt_char must be last
# so __rigel_render_side's special-case (skip during loop) keeps it placed at
# the logical end of the segment list.
__rigel_register_segment host         left  __rigel_predicate_host         __rigel_render_host         host             host
__rigel_register_segment dir          left  __rigel_predicate_dir          __rigel_render_dir          dir              home
__rigel_register_segment git          left  __rigel_predicate_git          __rigel_render_git          git_clean        branch
__rigel_register_segment runtime_node left  __rigel_predicate_runtime_node __rigel_render_runtime_node runtime          runtime
__rigel_register_segment venv         left  __rigel_predicate_venv         __rigel_render_venv         runtime          venv
__rigel_register_segment jobs         left  __rigel_predicate_jobs         __rigel_render_jobs         muted            jobs
__rigel_register_segment exit_status  left  __rigel_predicate_exit_status  __rigel_render_exit_status  error            error
__rigel_register_segment prompt_char  left  __rigel_predicate_prompt_char  __rigel_render_prompt_char  prompt_symbol_ok prompt
__rigel_register_segment elapsed      right __rigel_predicate_elapsed      __rigel_render_elapsed      time             elapsed
__rigel_register_segment clock        right __rigel_predicate_clock        __rigel_render_clock        time             clock

add-zsh-hook preexec __rigel_preexec
add-zsh-hook precmd  __rigel_precmd
add-zsh-hook chpwd   __rigel_chpwd

setopt PROMPT_SUBST
typeset -g __RIGEL_LOADED=1
