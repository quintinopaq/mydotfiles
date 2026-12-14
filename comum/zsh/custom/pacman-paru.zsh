# ==============================================================================
#  ENHANCED PACMAN & PARU EXPERIENCE (fzf + bat + expac + pacseek)
#  Loaded automatically by Oh My Zsh from ~/.oh-my-zsh/custom/
# ==============================================================================

# Shared fzf runner styled with Catppuccin Mocha accents & transparent bg
_pac_fzf() {
  fzf \
    --ansi \
    --height=85% \
    --layout=reverse \
    --border=rounded \
    --margin=1,2 \
    --padding=0,1 \
    --info=inline-right \
    --pointer='❯' \
    --marker='✓' \
    --preview-window='right:55%:wrap:border-left' \
    --bind='ctrl-/:toggle-preview,shift-up:preview-up,shift-down:preview-down,ctrl-u:preview-half-page-up,ctrl-d:preview-half-page-down' \
    --color='bg+:#313244,bg:-1,spinner:#f5e0dc,hl:#f38ba8,fg:#cdd6f4,header:#89b4fa,info:#cba6f7,pointer:#f5e0dc,marker:#a6e3a1,fg+:#cdd6f4,prompt:#cba6f7,hl+:#f38ba8,border:#585b70,label:#89b4fa' \
    "$@"
}

# ------------------------------------------------------------------------------
# pi [query] — Fuzzy install from Official Repos (press Ctrl-A to include AUR)
# ------------------------------------------------------------------------------
pi() {
  local selected pkgs
  selected=$(
    pacman -Sl --color=always |
      _pac_fzf \
        --multi \
        --query="$*" \
        --prompt='Install (Repo) ❯ ' \
        --border-label=' Pacman / Paru Install ' \
        --header='Tab: select  |  Enter: install  |  Ctrl-A: Repo+AUR  |  Ctrl-/: preview' \
        --preview='case {1} in aur) paru -Sii --color=always {2} ;; *) pacman -Sii --color=always {1}/{2} ;; esac' \
        --bind='ctrl-a:change-prompt(Install (Repo+AUR) ❯ )+reload(paru -Sl --color=always)'
  ) || return

  pkgs=(${(f)"$(print -r -- "$selected" | awk '{print ($1 == "aur") ? $2 : $1"/"$2}')"})
  (( ${#pkgs} )) && paru -S --needed "${pkgs[@]}"
}

# ------------------------------------------------------------------------------
# pia [query] — Fuzzy install across Official Repos + AUR
# ------------------------------------------------------------------------------
pia() {
  local selected pkgs
  selected=$(
    paru -Sl --color=always |
      _pac_fzf \
        --multi \
        --query="$*" \
        --prompt='Install (Repo+AUR) ❯ ' \
        --border-label=' Paru Repo + AUR Install ' \
        --header='Tab: select  |  Enter: install  |  Ctrl-R: Repo only  |  Ctrl-/: preview' \
        --preview='case {1} in aur) paru -Sii --color=always {2} ;; *) pacman -Sii --color=always {1}/{2} ;; esac' \
        --bind='ctrl-r:change-prompt(Install (Repo) ❯ )+reload(pacman -Sl --color=always)'
  ) || return

  pkgs=(${(f)"$(print -r -- "$selected" | awk '{print ($1 == "aur") ? $2 : $1"/"$2}')"})
  (( ${#pkgs} )) && paru -S --needed "${pkgs[@]}"
}

# ------------------------------------------------------------------------------
# prm [query] — Fuzzy remove installed packages (pacman -Rns)
# ------------------------------------------------------------------------------
prm() {
  local selected pkgs
  selected=$(
    pacman -Qe --color=always |
      _pac_fzf \
        --multi \
        --query="$*" \
        --prompt='Remove (Explicit) ❯ ' \
        --border-label=' Remove Packages (pacman -Rns) ' \
        --header='Tab: select  |  Ctrl-E: explicit  |  Ctrl-F: AUR/foreign  |  Ctrl-A: all' \
        --preview='pacman -Qii --color=always {1}; echo ""; echo "── Required By ──"; pactree -cr {1} 2>/dev/null' \
        --bind='ctrl-e:change-prompt(Remove (Explicit) ❯ )+reload(pacman -Qe --color=always)' \
        --bind='ctrl-f:change-prompt(Remove (AUR/Foreign) ❯ )+reload(pacman -Qm --color=always)' \
        --bind='ctrl-a:change-prompt(Remove (All) ❯ )+reload(pacman -Q --color=always)'
  ) || return

  pkgs=(${(f)"$(print -r -- "$selected" | awk '{print $1}')"})
  (( ${#pkgs} )) && sudo-rs pacman -Rns "${pkgs[@]}"
}

# ------------------------------------------------------------------------------
# pq [query] — Fuzzy inspect installed packages (info, files, dependency trees)
# ------------------------------------------------------------------------------
pq() {
  local selected pkg
  selected=$(
    pacman -Q --color=always |
      _pac_fzf \
        --query="$*" \
        --prompt='Inspect ❯ ' \
        --border-label=' Installed Packages ' \
        --header='Ctrl-I: info  |  Ctrl-L: files  |  Ctrl-T: deps  |  Ctrl-R: rev-deps  |  Ctrl-F: AUR' \
        --preview='pacman -Qii --color=always {1}' \
        --bind='ctrl-i:change-preview(pacman -Qii --color=always {1})' \
        --bind='ctrl-l:change-preview(pacman -Ql --color=always {1})' \
        --bind='ctrl-t:change-preview(pactree -c {1})' \
        --bind='ctrl-r:change-preview(pactree -cr {1})' \
        --bind='ctrl-f:change-prompt(Inspect (AUR) ❯ )+reload(pacman -Qm --color=always)' \
        --bind='ctrl-a:change-prompt(Inspect (All) ❯ )+reload(pacman -Q --color=always)'
  ) || return

  pkg=$(print -r -- "$selected" | awk '{print $1}')
  [[ -n "$pkg" ]] && pacman -Qii --color=always "$pkg"
}

# ------------------------------------------------------------------------------
# pu — Full system upgrade (Official Repos + AUR + News + bat PKGBUILD review)
# ------------------------------------------------------------------------------
alias pu='paru'

# ------------------------------------------------------------------------------
# pseek — Full-screen TUI for Official Repos + AUR
# ------------------------------------------------------------------------------
alias pseek='pacseek'

# ------------------------------------------------------------------------------
# pnews — Latest Arch Linux News
# ------------------------------------------------------------------------------
alias pnews='paru -Pw'

# ------------------------------------------------------------------------------
# pcheck — Check pending Official + AUR updates without modifying sync DB
# ------------------------------------------------------------------------------
pcheck() {
  local repo_updates aur_updates repo_count aur_count

  print -P "%F{blue}::%f Checking official repositories..."
  repo_updates=$(checkupdates 2>/dev/null)
  repo_count=$([[ -n "$repo_updates" ]] && print -r -- "$repo_updates" | wc -l || echo 0)

  print -P "%F{magenta}::%f Checking AUR..."
  aur_updates=$(paru -Qua 2>/dev/null)
  aur_count=$([[ -n "$aur_updates" ]] && print -r -- "$aur_updates" | wc -l || echo 0)

  echo ""
  if (( repo_count > 0 )); then
    print -P "%B%F{blue}Official Updates ($repo_count):%f%b"
    print -r -- "$repo_updates" | awk '{printf "  \033[1;37m%-30s\033[0m \033[31m%-20s\033[0m \033[33m->\033[0m \033[32m%s\033[0m\n", $1, $2, $4}'
    echo ""
  else
    print -P "%F{green}✓%f Official repositories are up to date."
  fi

  if (( aur_count > 0 )); then
    print -P "%B%F{magenta}AUR Updates ($aur_count):%f%b"
    print -r -- "$aur_updates" | awk '{printf "  \033[1;37m%-30s\033[0m \033[31m%-20s\033[0m \033[33m->\033[0m \033[32m%s\033[0m\n", $1, $2, $4}'
    echo ""
  else
    print -P "%F{green}✓%f AUR packages are up to date."
  fi
}

# ------------------------------------------------------------------------------
# pclean — Clean orphan packages, pacman cache (keep 2), and paru build cache
# ------------------------------------------------------------------------------
pclean() {
  local orphans
  orphans=(${(f)"$(pacman -Qdtq 2>/dev/null)"})

  if (( ${#orphans} > 0 )); then
    print -P "%B%F{yellow}Orphan packages (${#orphans}):%f%b"
    print -l "  ${^orphans}"
    echo ""
    if read -q "?Remove orphan packages with pacman -Rns? [y/N] "; then
      echo ""
      sudo-rs pacman -Rns "${orphans[@]}"
    else
      echo ""
    fi
  else
    print -P "%F{green}✓%f No orphan packages found."
  fi

  echo ""
  print -P "%F{blue}::%f Cleaning pacman cache (keeping 2 latest versions)..."
  sudo-rs paccache -rk2
  sudo-rs paccache -ruk0

  echo ""
  print -P "%F{magenta}::%f Cleaning paru build cache..."
  paru -Sc
}

# ------------------------------------------------------------------------------
# plog [query] — Fuzzy colorized pacman transaction history (/var/log/pacman.log)
# ------------------------------------------------------------------------------
plog() {
  grep -aE '\[ALPM\] (installed|upgraded|removed|downgraded)' /var/log/pacman.log |
    tac |
    awk '
      {
        ts = substr($1, 2, 16)
        gsub("T", " ", ts)
        act = $3
        pkg = $4
        rest = ""
        for (i = 5; i <= NF; i++) rest = rest (i == 5 ? "" : " ") $i
        color = "\033[37m"
        if (act == "installed")  color = "\033[32m"
        if (act == "upgraded")   color = "\033[34m"
        if (act == "removed")    color = "\033[31m"
        if (act == "downgraded") color = "\033[33m"
        printf "\033[90m%s\033[0m  %s%-10s\033[0m  \033[1m%-28s\033[0m  \033[36m%s\033[0m\n", ts, color, act, pkg, rest
      }
    ' |
    _pac_fzf \
      --no-sort \
      --query="$*" \
      --prompt='History ❯ ' \
      --border-label=' Pacman Transaction Log (Newest First) ' \
      --header='Type to filter by package, date, or action (installed/upgraded/removed)' \
      --preview='pacman -Qi --color=always {4} 2>/dev/null || pacman -Si --color=always {4} 2>/dev/null || echo "Package not currently in local or sync DB"' >/dev/null
}

# ------------------------------------------------------------------------------
# pbig [count] — Biggest installed packages (fuzzy browser, or top N if given)
# ------------------------------------------------------------------------------
pbig() {
  local list
  if (( $+commands[expac] )); then
    list=$(expac -H M '%011m\t%n\t%v' | sort -rn | awk -F'\t' '{printf "\033[33m%11s\033[0m  \033[1m%-32s\033[0m  \033[36m%s\033[0m\n", $1, $2, $3}')
  else
    list=$(pacman -Qi | awk '/^Name/{n=$3} /^Installed Size/{print $4, $5, n}' | sort -hr)
  fi

  if [[ -n "$1" && "$1" == <-> ]]; then
    print -r -- "$list" | head -n "$1"
  else
    print -r -- "$list" |
      _pac_fzf \
        --no-sort \
        --query="$*" \
        --prompt='Biggest ❯ ' \
        --border-label=' Installed Packages by Size ' \
        --header='Sorted largest to smallest  |  Ctrl-/: toggle preview' \
        --preview='pacman -Qii --color=always {3}' >/dev/null
  fi
}

# ------------------------------------------------------------------------------
# precent [count] — Most recently installed/upgraded packages
# ------------------------------------------------------------------------------
precent() {
  local list
  if (( $+commands[expac] )); then
    list=$(expac --timefmt='%Y-%m-%d %H:%M' '%l\t%n\t%v' | sort -r | awk -F'\t' '{printf "\033[90m%s\033[0m  \033[1m%-32s\033[0m  \033[36m%s\033[0m\n", $1, $2, $3}')
  else
    plog "$@"
    return
  fi

  if [[ -n "$1" && "$1" == <-> ]]; then
    print -r -- "$list" | head -n "$1"
  else
    print -r -- "$list" |
      _pac_fzf \
        --no-sort \
        --query="$*" \
        --prompt='Recent ❯ ' \
        --border-label=' Most Recently Installed / Updated ' \
        --header='Newest first  |  Ctrl-/: toggle preview' \
        --preview='pacman -Qii --color=always {3}' >/dev/null
  fi
}

# ------------------------------------------------------------------------------
# pmirrors [country_code] — Rank & save fastest HTTPS mirrors via rate-mirrors
# ------------------------------------------------------------------------------
pmirrors() {
  local country="${1:-BR}"
  local tmpfile
  tmpfile=$(mktemp /tmp/mirrorlist.XXXXXX) || return 1

  {
    print -P "%F{blue}::%f Ranking fastest Arch mirrors with rate-mirrors (entry: ${country})..."
    if rate-mirrors \
      --entry-country "$country" \
      --protocol https \
      --top-mirrors-number-to-retest 10 \
      --max-mirrors-to-output 15 \
      --disable-untested-fallback \
      --save "$tmpfile" \
      arch --max-delay 43200; then
      sudo-rs cp /etc/pacman.d/mirrorlist /etc/pacman.d/mirrorlist.bak 2>/dev/null
      if sudo-rs install -m 644 "$tmpfile" /etc/pacman.d/mirrorlist; then
        print -P "%F{green}✓%f Updated /etc/pacman.d/mirrorlist (backup at /etc/pacman.d/mirrorlist.bak). Top 5 mirrors:"
        grep '^Server' /etc/pacman.d/mirrorlist | head -n 5
      fi
    else
      print -P "%F{red}✗%f Failed to rank mirrors. /etc/pacman.d/mirrorlist was not modified."
      return 1
    fi
  } always {
    rm -f "$tmpfile"
  }
}

# ------------------------------------------------------------------------------
# phelp — Cheat-sheet for pacman & paru helpers
# ------------------------------------------------------------------------------
phelp() {
  print -P "
%B%F{magenta}Pacman & Paru Helpers%f%b
  %F{cyan}pi [query]%f         Fuzzy install from Official Repos (Ctrl-A for Repo+AUR)
  %F{cyan}pia [query]%f        Fuzzy install from Official Repos + AUR
  %F{cyan}prm [query]%f        Fuzzy remove packages (Ctrl-E explicit / Ctrl-F AUR / Ctrl-A all)
  %F{cyan}pq [query]%f         Fuzzy inspect installed packages (info, files, dep trees)
  %F{cyan}pseek%f              Full-screen TUI for Official Repos + AUR (pacseek)

%B%F{magenta}Maintenance & Insights%f%b
  %F{cyan}pu%f                 Full system upgrade (paru: Repos + AUR + News + bat review)
  %F{cyan}pcheck%f             Check pending Official + AUR updates (read-only)
  %F{cyan}pclean%f             Remove orphans + trim pacman & paru caches
  %F{cyan}plog [query]%f       Fuzzy colorized pacman transaction history
  %F{cyan}pbig [N]%f           Browse biggest installed packages (or print top N)
  %F{cyan}precent [N]%f        Browse most recently installed/updated packages (or top N)
  %F{cyan}pnews%f              Show latest Arch Linux News
  %F{cyan}pmirrors [cc]%f      Rank & save fastest HTTPS mirrors via rate-mirrors (default: BR)
"
}
