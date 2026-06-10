#!/bin/bash
# ============================================================
# Claude Code Setup - Linux (Ubuntu/Debian)
# ============================================================
# Installib täieliku Claude Code arenduskeskkonna:
# Claude Code CLI, Node.js, Git, Python,
# VS Code, GitHub CLI ja Obsidian.
#
# Käivita terminalist (töötab mistahes kataloogist):
#   bash ~/Documents/<workspace>/setup-linux.sh
#
# Veakäsitlus: skript JÄTKAB vea korral. Iga samm on
# isoleeritud - kui üks install ebaõnnestub (võrk, load,
# vigane pakett jne), ülejäänud sammud käivituvad ikkagi.
# Vea korral kuvatakse struktureeritud FAILURE blokk koos
# väljumiskoodiga, viimase 10 rea stderr väljundiga ja
# parandusnõuandega. Lõpus kuvatakse kõikide ebaõnnestunud
# sammude kokkuvõte.
# ============================================================

# MÄRKUS: `set -e` on tahtlikult VÄLJA lülitatud, et üks
# ebaõnnestumine ei katkestaks ülejäänud installimist.
set -u

# Ise-kaitse: lisa kasutaja-lokaalne bin PATH-i kohe alguses.
export PATH="$HOME/.local/bin:$PATH"

# Käivita skripti enda kataloogist.
script_path="${BASH_SOURCE[0]:-$0}"
if [ -z "$script_path" ] || [ "$script_path" = "/dev/stdin" ] || [ "$script_path" = "-" ]; then
    SCRIPT_DIR="$PWD"
else
    SCRIPT_DIR="$(cd "$(dirname "$script_path")" 2>/dev/null && pwd)"
    [ -z "$SCRIPT_DIR" ] && SCRIPT_DIR="$PWD"
fi
cd "$SCRIPT_DIR" || true

RESUME_CMD="bash \"$SCRIPT_DIR/setup-linux.sh\""

# Vaikimisi logimine. Kõik (stdout + stderr) logitakse faili $HOME-s.
LOG_FILE="$HOME/claude-starter-install.log"
( umask 077 && : > "$LOG_FILE" ) || true
chmod 600 "$LOG_FILE" 2>/dev/null || true
exec > >(tee "$LOG_FILE") 2>&1

FAILED_STEPS=()

# ------------------------------------------------------------
# Resume / kontrollpunkti olek
# ------------------------------------------------------------
SETUP_STATE_FILE="${ELNORA_SETUP_STATE_FILE:-$HOME/.claude-starter-setup-state}"
for _arg in "$@"; do
    case "$_arg" in
        --fresh|--restart)
            rm -f "$SETUP_STATE_FILE" 2>/dev/null || true
            echo "  (--fresh: kustutati salvestatud progress - alustatakse algusest.)"
            break
            ;;
    esac
done
( umask 077 && : >> "$SETUP_STATE_FILE" ) 2>/dev/null || touch "$SETUP_STATE_FILE" 2>/dev/null || true

is_done()   { grep -qxF "$1" "$SETUP_STATE_FILE" 2>/dev/null; }
mark_done() {
    is_done "$1" || printf '%s\n' "$1" >> "$SETUP_STATE_FILE" 2>/dev/null || \
        echo "  [WARN] Ei saanud kirjutada kontrollpunkti '$1' faili $SETUP_STATE_FILE - uuel käivitamisel korratakse seda sammu." >&2
}

# ------------------------------------------------------------
# remediation_hint "<sammu silt>"
# ------------------------------------------------------------
remediation_hint() {
    local label="$1"
    case "$label" in
        "Node.js"*)
            cat <<'EOF'
Proovi käsitsi:
  curl -fsSL https://deb.nodesource.com/setup_22.x | sudo -E bash -
  sudo apt-get install -y nodejs
Kontrolli uues terminalis:
  node --version       # peaks kuvama v22.x.x
  npm --version
Alternatiiv (nvm kaudu):
  curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.7/install.sh | bash
  source ~/.bashrc
  nvm install 22
  nvm use 22
EOF
            ;;
        "Git config"*)
            cat <<'EOF'
Sea väärtused käsitsi:
  git config --global user.name  "Sinu Täisnimi"
  git config --global user.email "sina@näide.ee"
  git config --global init.defaultBranch main
Kontrolli:
  git config --global --list | grep -E 'user\.|init\.'
EOF
            ;;
        "Python 3"*)
            cat <<'EOF'
Proovi käsitsi:
  sudo apt-get update
  sudo apt-get install -y python3.12 python3.12-venv python3-pip
  sudo update-alternatives --install /usr/bin/python3 python3 /usr/bin/python3.12 1
Kontrolli:
  python3 --version      # peaks kuvama "Python 3.12.x"
  which python3
EOF
            ;;
        "VS Code"*)
            cat <<'EOF'
Proovi käsitsi:
  sudo snap install code --classic
Või laadi alla .deb pakett:
  https://code.visualstudio.com/download
  sudo dpkg -i ~/Downloads/code_*.deb
  sudo apt-get install -f
Kui käsk 'code' ei tööta pärast installimist:
  which code
  # Peaks tagastama /snap/bin/code või /usr/bin/code
EOF
            ;;
        "Claude Code"*)
            cat <<'EOF'
Proovi käsitsi:
  curl -fsSL https://claude.ai/install.sh | bash
Või installi npm kaudu (vajab Node.js):
  npm install -g @anthropic-ai/claude-code
Dok: https://docs.claude.com/en/docs/claude-code/overview
Kontrolli uues terminalis:
  claude --version
EOF
            ;;
        "GitHub CLI"*)
            cat <<'EOF'
Proovi käsitsi:
  sudo mkdir -p -m 755 /etc/apt/keyrings
  wget -qO- https://cli.github.com/packages/githubcli-archive-keyring.gpg \
    | sudo tee /etc/apt/keyrings/githubcli-archive-keyring.gpg > /dev/null
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] \
    https://cli.github.com/packages stable main" \
    | sudo tee /etc/apt/sources.list.d/github-cli.list > /dev/null
  sudo apt-get update
  sudo apt-get install -y gh
Kontrolli:
  gh --version
Seejärel autendi:
  gh auth login       # vali GitHub.com, HTTPS, siis brauseri login
EOF
            ;;
        Git*)
            cat <<'EOF'
Proovi käsitsi:
  sudo apt-get update
  sudo apt-get install -y git
Kontrolli:
  git --version
  which git            # peaks olema /usr/bin/git
EOF
            ;;
        Obsidian*)
            cat <<'EOF'
Proovi käsitsi:
  sudo snap install obsidian --classic
Või laadi alla AppImage / .deb:
  https://obsidian.md/download
See samm on VALIKULINE - võid vahele jätta, kui ei plaani
kasutada teadmisbaasi. Miski muu selles seadistuses ei
sõltu Obsidianist.
EOF
            ;;
        "Projects folder"*)
            cat <<'EOF'
Proovi käsitsi:
  mkdir -p "$HOME/Documents/Projects"
Kui mkdir ebaõnnestub, kontrolli Documents kausta:
  ls -ld "$HOME/Documents"
See peaks eksisteerima ja kuuluma sinu kasutajale.
EOF
            ;;
        "apt update"*)
            cat <<'EOF'
Apt pakettide loendi uuendamine ebaõnnestus.
Kontrolli internetiühendust ja proovi:
  sudo apt-get update
Kui on võrguprobleem:
  ping -c 3 archive.ubuntu.com
Usaldusväärsuse viga? Proovi:
  sudo apt-get update --allow-insecure-repositories
EOF
            ;;
        *)
            echo "Konkreetsed nõuanded puuduvad - keri üles, et näha väljundit."
            ;;
    esac
}

# ------------------------------------------------------------
# run_step "<silt>" <käsk> [argumendid...]
# ------------------------------------------------------------
run_step() {
    local label="$1"; shift
    local errfile code
    errfile="$(mktemp 2>/dev/null)" || errfile="/tmp/claude-setup-err.$$"
    { "$@" 2>&1 | tee "$errfile" >&3; code=${PIPESTATUS[0]}; } 3>&1
    if [ "$code" -eq 0 ]; then
        rm -f "$errfile"
        return 0
    fi
    echo "" >&2
    echo "  +- FAILURE: $label" >&2
    echo "  | Väljumiskood: $code" >&2
    echo "  | Käsk:         $*" >&2
    if [ -s "$errfile" ]; then
        echo "  |" >&2
        echo "  | Väljund (viimased 10 rida):" >&2
        tail -n 10 "$errfile" 2>/dev/null | sed 's/^/  |   /' >&2
    fi
    echo "  |" >&2
    echo "  | Mida teha:" >&2
    remediation_hint "$label" | sed 's/^/  |   /' >&2
    echo "  +----------------------------------------------------------" >&2
    echo "" >&2
    FAILED_STEPS+=("$label (exit $code)")
    rm -f "$errfile"
    return "$code"
}

echo "==========================================="
echo "  Claude Code seadistus Linuxile"
echo "==========================================="
echo "  Log: $LOG_FILE"
echo ""

if [ -s "$SETUP_STATE_FILE" ]; then
    echo "  Jätkatakse eelmise käivituse kohalt - lõpetatud sammud jäetakse vahele."
    echo "  (Puhtalt alustamiseks:  $RESUME_CMD --fresh)"
    echo ""
fi

# --- Eeltingimus: sudo ligipääs ---
if ! sudo -n true 2>/dev/null; then
    echo "[pre] Selle skripti käivitamiseks on vaja sudo õigusi."
    echo "      Pakettide installimiseks küsitakse parooli."
    echo ""
    if ! sudo true; then
        echo "  [!] sudo autentimine ebaõnnestus. Proovi käsitsi: sudo -v" >&2
        exit 1
    fi
fi

# --- Agendi valik (vaikimisi claude) ---
ELNORA_AGENT="$(printf '%s' "${ELNORA_AGENT:-claude}" | tr '[:upper:]' '[:lower:]' | tr -d '[:space:]')"
case "$ELNORA_AGENT" in claude|codex|both) ;; *) ELNORA_AGENT="claude" ;; esac
if [ "$ELNORA_AGENT" = "both" ]; then
    ELNORA_HANDOFF_AGENT="$(printf '%s' "${ELNORA_HANDOFF_AGENT:-claude}" | tr '[:upper:]' '[:lower:]' | tr -d '[:space:]')"
    case "$ELNORA_HANDOFF_AGENT" in claude|codex) ;; *) ELNORA_HANDOFF_AGENT="claude" ;; esac
else
    ELNORA_HANDOFF_AGENT="$ELNORA_AGENT"
fi
agent_installed() { case "$ELNORA_AGENT" in "$1"|both) return 0 ;; *) return 1 ;; esac; }

# --- [0/9] apt paketihoidla uuendus ---
echo "[0/9] Uuendatakse apt paketihoidlaid..."
run_step "apt update" sudo apt-get update -qq && echo "  Valmis."

# --- [1/9] AI koodimisagent(id) ---
if agent_installed claude; then
    if ! command -v claude &> /dev/null; then
        echo "[1/9] Installitakse Claude Code..."
        echo "  Kasutatakse Anthropicu natiivset installerit (eeltingimused puuduvad)."
        if run_step "Claude Code" /bin/bash -c "set -o pipefail; curl -fsSL https://claude.ai/install.sh | bash"; then
            export PATH="$HOME/.local/bin:$PATH"
            echo "  Valmis. Versioon: $(claude --version 2>/dev/null || echo 'installitud - taaskäivita terminal')"
        fi
    else
        echo "[1/9] Claude Code on juba installitud: $(claude --version). Jäetakse vahele."
    fi
fi

_codex_needs_npm=0
if agent_installed codex; then
    if ! command -v codex &> /dev/null; then
        echo "[1/9] Installitakse Codex..."
        /bin/bash -c "set -o pipefail; curl -fsSL https://chatgpt.com/codex/install.sh | sh" >/dev/null 2>&1 || true
        export PATH="$HOME/.local/bin:$PATH"
        hash -r 2>/dev/null || true
        if command -v codex &> /dev/null; then
            echo "  Valmis. Versioon: $(codex --version 2>/dev/null || echo 'installitud - taaskäivita terminal')"
        else
            echo "  Natiivne installer pole saadaval - installitakse Codex npm kaudu pärast Node.js paigaldamist."
            _codex_needs_npm=1
        fi
    else
        echo "[1/9] Codex on juba installitud: $(codex --version). Jäetakse vahele."
    fi
fi

# Pärast installimist persist ~/.local/bin PATH-i
persist_local_bin_path() {
    local shell_profile="$HOME/.bashrc"
    [ "$(basename "${SHELL:-}")" = "zsh" ] && shell_profile="$HOME/.zshrc"
    local export_line='export PATH="$HOME/.local/bin:$PATH"'
    if ! grep -Fq "$export_line" "$shell_profile" 2>/dev/null; then
        {
            echo ""
            echo "# Lisatud setup-linux.sh poolt"
            echo "$export_line"
        } >> "$shell_profile"
        echo "  Salvestati ~/.local/bin PATH-i faili $shell_profile."
    fi
}
persist_local_bin_path

# --- [2/9] Node.js 22 LTS ---
node_major_ok=false
if command -v node &> /dev/null; then
    node_major="$(node --version 2>/dev/null | sed -E 's/^v([0-9]+).*/\1/')"
    if [ -n "$node_major" ] && [ "$node_major" -ge 22 ]; then
        node_major_ok=true
    fi
fi
if ! $node_major_ok; then
    echo "[2/9] Installitakse Node.js 22 LTS..."
    # NodeSource APT repo Node 22 jaoks
    if run_step "Node.js" /bin/bash -c "
        curl -fsSL https://deb.nodesource.com/setup_22.x | sudo -E bash - &&
        sudo apt-get install -y nodejs
    "; then
        hash -r 2>/dev/null || true
        echo "  Valmis. Versioon: $(node --version 2>/dev/null || echo 'installitud - taaskäivita terminal')"
    fi
else
    echo "[2/9] Node.js on juba installitud: $(node --version). Jäetakse vahele."
fi

# Codex npm tagavaravariант
if agent_installed codex && [ "${_codex_needs_npm:-0}" = "1" ] && ! command -v codex &> /dev/null; then
    if command -v npm &> /dev/null; then
        echo "[2/9] Installitakse Codex npm kaudu (natiivne installer polnud saadaval)..."
        if run_step "Codex (npm)" npm install -g @openai/codex; then
            hash -r 2>/dev/null || true
            echo "  Valmis. Versioon: $(codex --version 2>/dev/null || echo 'installitud - taaskäivita terminal')"
        fi
    else
        echo "[2/9] Codex pole installitud ja npm pole saadaval - installi käsitsi:"
        echo "      npm install -g @openai/codex"
        FAILED_STEPS+=("Codex (no native installer, no npm)")
    fi
fi

# --- [3/9] Git + kasutaja konfiguratsioon ---
if ! command -v git &> /dev/null; then
    echo "[3/9] Installitakse Git..."
    run_step "Git" sudo apt-get install -y git && echo "  Valmis. Versioon: $(git --version)"
else
    echo "[3/9] Git on juba installitud: $(git --version). Jäetakse vahele."
fi

if command -v git &> /dev/null; then
    GIT_NAME="$(git config --global user.name 2>/dev/null || true)"
    GIT_EMAIL="$(git config --global user.email 2>/dev/null || true)"
    if [ -z "$GIT_NAME" ]; then
        read -r -p "  Sisesta oma täisnimi git commitite jaoks: " input_name || input_name=""
        if [ -n "$input_name" ]; then
            if ! git config --global user.name "$input_name" 2>/dev/null; then
                echo "  [!] 'git config --global user.name' ebaõnnestus - käivita käsitsi:" >&2
                echo "      git config --global user.name \"$input_name\"" >&2
                FAILED_STEPS+=("Git config (user.name)")
            fi
        fi
    fi
    if [ -z "$GIT_EMAIL" ]; then
        read -r -p "  Sisesta oma e-post git commitite jaoks: " input_email || input_email=""
        if [ -n "$input_email" ]; then
            if ! git config --global user.email "$input_email" 2>/dev/null; then
                echo "  [!] 'git config --global user.email' ebaõnnestus - käivita käsitsi:" >&2
                echo "      git config --global user.email \"$input_email\"" >&2
                FAILED_STEPS+=("Git config (user.email)")
            fi
        fi
    fi
    echo "  git kasutaja: $(git config --global user.name 2>/dev/null || echo 'seadistamata') <$(git config --global user.email 2>/dev/null || echo 'seadistamata')>"
    if [ -z "$(git config --global init.defaultBranch 2>/dev/null || true)" ]; then
        git config --global init.defaultBranch main && echo "  git init.defaultBranch: main"
    fi
else
    echo "  [!] git pole saadaval - jäetakse git config vahele." >&2
fi

# --- [4/9] Python 3.12 ---
python_version_ok=false
if command -v python3 &> /dev/null; then
    if python3 -c 'import sys; sys.exit(0 if sys.version_info >= (3, 12) else 1)' 2>/dev/null; then
        python_version_ok=true
    fi
fi
if ! $python_version_ok; then
    echo "[4/9] Installitakse Python 3.12..."
    if run_step "Python 3.12" /bin/bash -c "
        sudo apt-get install -y software-properties-common &&
        sudo add-apt-repository -y ppa:deadsnakes/ppa &&
        sudo apt-get update -qq &&
        sudo apt-get install -y python3.12 python3.12-venv python3.12-distutils &&
        sudo update-alternatives --install /usr/bin/python3 python3 /usr/bin/python3.12 1
    "; then
        hash -r 2>/dev/null || true
        echo "  Valmis. Versioon: $(python3 --version 2>/dev/null || echo 'installitud - taaskäivita terminal')"
    fi
else
    echo "[4/9] Python on juba installitud: $(python3 --version). Jäetakse vahele."
fi

# --- [5/9] VS Code ---
if [ "${ELNORA_SKIP_OPTIONAL_INSTALLS:-}" = "1" ]; then
    echo "[5/9] VS Code: ELNORA_SKIP_OPTIONAL_INSTALLS=1 - jäetakse vahele."
elif ! command -v code &> /dev/null && [ ! -d "/snap/code" ]; then
    echo "[5/9] Installitakse VS Code..."
    # Proovi esmalt snap, seejärel apt repo
    if command -v snap &> /dev/null; then
        run_step "VS Code" sudo snap install code --classic && echo "  Valmis."
    else
        # apt repo meetod
        run_step "VS Code" /bin/bash -c "
            sudo apt-get install -y wget gpg apt-transport-https &&
            wget -qO- https://packages.microsoft.com/keys/microsoft.asc \
              | gpg --dearmor \
              | sudo tee /etc/apt/keyrings/packages.microsoft.gpg > /dev/null &&
            echo 'deb [arch=amd64,arm64,armhf signed-by=/etc/apt/keyrings/packages.microsoft.gpg] \
              https://packages.microsoft.com/repos/code stable main' \
              | sudo tee /etc/apt/sources.list.d/vscode.list > /dev/null &&
            sudo apt-get update -qq &&
            sudo apt-get install -y code
        " && echo "  Valmis."
    fi
else
    echo "[5/9] VS Code on juba installitud. Jäetakse vahele."
fi

# --- [6/9] GitHub CLI ---
if ! command -v gh &> /dev/null; then
    echo "[6/9] Installitakse GitHub CLI..."
    run_step "GitHub CLI" /bin/bash -c "
        sudo mkdir -p -m 755 /etc/apt/keyrings &&
        wget -qO- https://cli.github.com/packages/githubcli-archive-keyring.gpg \
          | sudo tee /etc/apt/keyrings/githubcli-archive-keyring.gpg > /dev/null &&
        sudo chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg &&
        echo \"deb [arch=\$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main\" \
          | sudo tee /etc/apt/sources.list.d/github-cli.list > /dev/null &&
        sudo apt-get update -qq &&
        sudo apt-get install -y gh
    " && echo "  Valmis. Versioon: $(gh --version 2>/dev/null | head -1)"
else
    echo "[6/9] GitHub CLI on juba installitud: $(gh --version | head -1). Jäetakse vahele."
fi

# --- [7/9] Obsidian (valikuline) ---
if [ "${ELNORA_SKIP_OPTIONAL_INSTALLS:-}" = "1" ]; then
    echo "[7/9] Obsidian: ELNORA_SKIP_OPTIONAL_INSTALLS=1 - jäetakse vahele."
elif ! command -v obsidian &> /dev/null && [ ! -d "/snap/obsidian" ]; then
    echo "[7/9] Installitakse Obsidian (valikuline)..."
    if command -v snap &> /dev/null; then
        run_step "Obsidian" sudo snap install obsidian --classic && echo "  Valmis."
    else
        echo "  [!] snap pole saadaval. Laadi Obsidian alla käsitsi:" >&2
        echo "      https://obsidian.md/download  (vali AppImage või .deb)" >&2
        FAILED_STEPS+=("Obsidian (snap unavailable)")
    fi
else
    echo "[7/9] Obsidian on juba installitud. Jäetakse vahele."
fi

# --- [8/9] Projects kaust ---
PROJECTS_DIR="$HOME/Documents/Projects"
if [ ! -d "$PROJECTS_DIR" ]; then
    echo "[8/9] Luuakse Projects kaust: $PROJECTS_DIR..."
    if mkdir_err="$(mkdir -p "$PROJECTS_DIR" 2>&1)"; then
        echo "  Valmis."
    else
        echo "" >&2
        echo "  +- FAILURE: Projects folder" >&2
        echo "  | Ei saanud luua $PROJECTS_DIR" >&2
        echo "  | mkdir ütles: ${mkdir_err:-(no output)}" >&2
        echo "  |" >&2
        echo "  | Mida teha:" >&2
        remediation_hint "Projects folder" | sed 's/^/  |   /' >&2
        echo "  +----------------------------------------------------------" >&2
        echo "" >&2
        FAILED_STEPS+=("Projects folder")
    fi
else
    echo "[8/9] Projects kaust on juba olemas. Jäetakse vahele."
fi

echo ""
echo "==========================================="
echo "  Installimise kokkuvõte"
echo "==========================================="
echo ""
hash -r 2>/dev/null || true

if [ -t 1 ]; then
    GREEN=$'\033[1;32m'
    RED=$'\033[1;31m'
    GRAY=$'\033[1;30m'
    NC=$'\033[0m'
else
    GREEN="" RED="" GRAY="" NC=""
fi
CHECK="+" CROSS="X" DASH="-"
SKIPPED_OPTIONAL="__SKIPPED_OPTIONAL"

print_status() {
    local label="$1" version="$2"
    if [ "$version" = "$SKIPPED_OPTIONAL" ]; then
        printf "  %s%s%s %-14s %sjäetud (valikuline, env flag)%s\n" "$GRAY" "$DASH" "$NC" "$label:" "$GRAY" "$NC"
    elif [ -z "$version" ] || [ "$version" = "not found" ]; then
        printf "  %s%s%s %-14s %sEI OLE INSTALLITUD%s\n" "$RED" "$CROSS" "$NC" "$label:" "$RED" "$NC"
    else
        printf "  %s%s%s %-14s %s%s%s\n" "$GREEN" "$CHECK" "$NC" "$label:" "$GREEN" "$version" "$NC"
    fi
}

vscode_version() {
    if command -v code &> /dev/null; then
        code --version 2>/dev/null | head -1
    elif [ -d "/snap/code" ]; then
        snap list code 2>/dev/null | awk 'NR==2{print "installed (snap " $2 ")"}' || echo "installitud (snap)"
    elif [ "${ELNORA_SKIP_OPTIONAL_INSTALLS:-}" = "1" ]; then
        echo "$SKIPPED_OPTIONAL"
    else
        echo ""
    fi
}

obsidian_version() {
    if command -v obsidian &> /dev/null; then
        obsidian --version 2>/dev/null || echo "installitud"
    elif [ -d "/snap/obsidian" ]; then
        snap list obsidian 2>/dev/null | awk 'NR==2{print "installed (snap " $2 ")"}' || echo "installitud (snap)"
    elif [ "${ELNORA_SKIP_OPTIONAL_INSTALLS:-}" = "1" ]; then
        echo "$SKIPPED_OPTIONAL"
    else
        echo ""
    fi
}

SUMMARY_LABELS=("Node.js" "Git" "Python" "VS Code")
SUMMARY_VALUES=(
    "$(node --version 2>/dev/null || true)"
    "$(git --version 2>/dev/null || true)"
    "$(python3 --version 2>/dev/null || true)"
    "$(vscode_version)"
)
if agent_installed claude; then
    SUMMARY_LABELS+=("Claude Code")
    SUMMARY_VALUES+=("$(claude --version 2>/dev/null || true)")
fi
if agent_installed codex; then
    SUMMARY_LABELS+=("Codex")
    SUMMARY_VALUES+=("$(codex --version 2>/dev/null || true)")
fi
SUMMARY_LABELS+=("GitHub CLI" "Obsidian")
SUMMARY_VALUES+=(
    "$(gh --version 2>/dev/null | head -1 || true)"
    "$(obsidian_version)"
)

for i in "${!SUMMARY_LABELS[@]}"; do
    print_status "${SUMMARY_LABELS[$i]}" "${SUMMARY_VALUES[$i]}"
done
echo ""

MISSING_COUNT=0 SKIPPED_OPTIONAL_COUNT=0
for v in "${SUMMARY_VALUES[@]}"; do
    if [ "$v" = "$SKIPPED_OPTIONAL" ]; then
        SKIPPED_OPTIONAL_COUNT=$((SKIPPED_OPTIONAL_COUNT + 1))
    elif [ -z "$v" ]; then
        MISSING_COUNT=$((MISSING_COUNT + 1))
    fi
done
REQUIRED_TOTAL=$(( ${#SUMMARY_VALUES[@]} - SKIPPED_OPTIONAL_COUNT ))
if [ "$MISSING_COUNT" -eq 0 ]; then
    if [ "$SKIPPED_OPTIONAL_COUNT" -gt 0 ]; then
        printf "  %sKõik %d vajalikku komponenti on installitud (%d valikulist jäeti vahele).%s\n" "$GREEN" "$REQUIRED_TOTAL" "$SKIPPED_OPTIONAL_COUNT" "$NC"
    else
        printf "  %sKõik %d komponenti on installitud.%s\n" "$GREEN" "$REQUIRED_TOTAL" "$NC"
    fi
else
    printf "  %s%d komponent(i) EI OLE installitud - vaata punaseid X ridu ja parandusnõuandeid allpool.%s\n" "$RED" "$MISSING_COUNT" "$NC"
fi
echo ""

if [ ${#FAILED_STEPS[@]} -gt 0 ]; then
    echo "==========================================="
    echo "  ${#FAILED_STEPS[@]} samm(u) ebaõnnestus - parandusnõuanded allpool"
    echo "==========================================="
    for step_entry in "${FAILED_STEPS[@]}"; do
        step_label="${step_entry% (*}"
        echo ""
        echo "-- $step_entry --"
        remediation_hint "$step_label"
    done
    echo ""
    echo "Pärast probleemide lahendamist käivita uuesti:  $RESUME_CMD"
    echo "Skript on idempotentne - juba installitud sammud jäetakse vahele."
    echo "==========================================="
    echo ""
fi

# PATH meeldetuletus
if [ -t 1 ]; then YELLOW=$'\033[1;33m'; Y_NC=$'\033[0m'; else YELLOW=""; Y_NC=""; fi
echo ""
printf "%s  +============================================================+%s\n" "$YELLOW" "$Y_NC"
printf "%s  |                                                            |%s\n" "$YELLOW" "$Y_NC"
printf "%s  |   TÄHTIS - uue PATH nägemiseks VS Code'is:                 |%s\n" "$YELLOW" "$Y_NC"
printf "%s  |                                                            |%s\n" "$YELLOW" "$Y_NC"
printf "%s  |   Sulge VS Code TÄIELIKULT ja ava uuesti. VS Code          |%s\n" "$YELLOW" "$Y_NC"
printf "%s  |   salvestab PATH käivitumisel ning ei näe uusi             |%s\n" "$YELLOW" "$Y_NC"
printf "%s  |   programme enne taaskäivitust.                            |%s\n" "$YELLOW" "$Y_NC"
printf "%s  |                                                            |%s\n" "$YELLOW" "$Y_NC"
printf "%s  |   Terminalis: ava lihtsalt uus terminal aken.             |%s\n" "$YELLOW" "$Y_NC"
printf "%s  |                                                            |%s\n" "$YELLOW" "$Y_NC"
printf "%s  +============================================================+%s\n" "$YELLOW" "$Y_NC"
echo ""
echo ""

echo "==========================================="
echo "  Teenuste autentimine"
echo "==========================================="
echo ""

if [ "${ELNORA_SKIP_HANDOFF:-}" = "1" ] || [ "${ELNORA_HANDOFF_MODE:-}" = "headless" ]; then
    echo "  (Jäetud vahele - mittinteraktiivne käivitus.)"
    echo ""
else
    if [ "$ELNORA_HANDOFF_AGENT" = "codex" ]; then
        echo "[1/2] Codex"
        if [ -n "${OPENAI_API_KEY:-}${CODEX_API_KEY:-}" ] && [ ! -f "${CODEX_HOME:-$HOME/.codex}/auth.json" ]; then
            if printf '%s' "${OPENAI_API_KEY:-$CODEX_API_KEY}" | codex login --with-api-key >/dev/null 2>&1; then
                echo "      OPENAI_API_KEY seadistatud - logitud sisse API võtmega."
                mark_done "auth-codex"
            else
                echo "      [HOIATUS] API võtmega sisselogimine ebaõnnestus - Codex küsib esmakäivitusel."
            fi
        elif [ -f "${CODEX_HOME:-$HOME/.codex}/auth.json" ]; then
            echo "      [OK] Juba sisse logitud."
            mark_done "auth-codex"
        else
            echo "      Pole sisse logitud. Brauser avaneb ChatGPT-sse sisselogimiseks."
            echo "      [J]ah / [j]äta vahele / [v]älju"
            printf "      > "
            read -r answer
            case "${answer:-J}" in
                [Jj]*|"")
                    if codex login; then
                        echo "      [OK] Sisse logitud."
                        mark_done "auth-codex"
                    else
                        echo "      [VIGA] Codex sisselogimine ei lõpetanud."
                        echo "         Käivita uuesti, kui valmis:  $RESUME_CMD"
                        exit 1
                    fi
                    ;;
                [Vv]*)
                    echo "      Väljuti. Käivita uuesti millal tahes:  $RESUME_CMD"
                    exit 0
                    ;;
                *)
                    echo "      Jäetud vahele."
                    exit 0
                    ;;
            esac
        fi
    else
        echo "[1/2] Claude Code"
        if [ -n "${ANTHROPIC_API_KEY:-}" ]; then
            echo "      ANTHROPIC_API_KEY seadistatud - kasutatakse API võtit, OAuth jäetakse vahele."
        elif claude auth status --json 2>/dev/null | grep -q '"loggedIn"[[:space:]]*:[[:space:]]*true'; then
            email=$(claude auth status --json 2>/dev/null | grep -o '"email"[[:space:]]*:[[:space:]]*"[^"]*"' | sed 's/.*"\([^"]*\)"$/\1/')
            echo "      [OK] Juba sisse logitud: ${email:-tundmatu}"
            mark_done "auth-claude"
        else
            echo "      Pole sisse logitud. Brauser avaneb sisselogimiseks."
            echo "      [J]ah / [j]äta vahele / [v]älju"
            printf "      > "
            read -r answer
            case "${answer:-J}" in
                [Jj]*|"")
                    if claude auth login --claudeai; then
                        if claude auth status --json 2>/dev/null | grep -q '"loggedIn"[[:space:]]*:[[:space:]]*true'; then
                            echo "      [OK] Sisse logitud."
                            mark_done "auth-claude"
                        else
                            echo "      [VIGA] Sisselogimine lõpetas, kuid pole ikkagi sisse logitud."
                            echo ""
                            echo "         See on kõige levinum koht, kus seadistus peatub."
                            echo "         Midagi pole kadunud. Kui valmis, käivita:"
                            echo ""
                            echo "             $RESUME_CMD"
                            echo ""
                            exit 1
                        fi
                    else
                        echo "      [VIGA] Claude sisselogimine ei lõpetanud."
                        echo ""
                        echo "         Käivita uuesti, kui valmis:  $RESUME_CMD"
                        echo ""
                        exit 1
                    fi
                    ;;
                [Vv]*)
                    echo ""
                    echo "  ============================================================"
                    echo "  Claude Code sisselogimine jäeti vahele."
                    echo "  Käivita uuesti, kui valmis:  $RESUME_CMD"
                    echo "  ============================================================"
                    echo ""
                    exit 0
                    ;;
                *)
                    echo "      Jäetud vahele."
                    exit 0
                    ;;
            esac
        fi
    fi

    if [ "$ELNORA_AGENT" = "both" ]; then
        if [ "$ELNORA_HANDOFF_AGENT" = "claude" ]; then
            echo "      Märkus: Codex on samuti installitud - logi sisse igal ajal: 'codex login'."
        else
            echo "      Märkus: Claude Code on samuti installitud - logi sisse: 'claude auth login --claudeai'."
        fi
    fi
    echo ""

    echo "[2/2] GitHub CLI"
    if [ -n "${GH_TOKEN:-}${GITHUB_TOKEN:-}" ]; then
        echo "      GH_TOKEN/GITHUB_TOKEN seadistatud - OAuth jäetakse vahele."
    elif gh auth status >/dev/null 2>&1; then
        gh_user=$(gh api user --jq .login 2>/dev/null || echo "tundmatu")
        echo "      [OK] Juba sisse logitud: $gh_user"
        mark_done "auth-github"
    else
        echo "      Pole sisse logitud. 2. faas vajab seda algusrepo loomiseks."
        echo "      [J]ah / [j]äta vahele"
        printf "      > "
        read -r answer
        case "${answer:-J}" in
            [Jj]*|"")
                if gh auth login --web --hostname github.com --git-protocol https; then
                    echo "      [OK] Sisse logitud."
                    mark_done "auth-github"
                else
                    echo "      [HOIATUS] Sisselogimine ei lõpetanud. 2. faas küsib uuesti."
                fi
                ;;
            *)
                echo "      [JÄETUD VAHELE] Hiljem:  gh auth login --web"
                ;;
        esac
    fi
    echo ""
fi

# Agendi seadistus
case "$ELNORA_HANDOFF_AGENT" in
    codex)
        AGENT_BIN="codex"; AGENT_NAME="Codex"
        AUTH_NOTE="Esmakäivitusel võib avaneda brauser ChatGPT (OpenAI) kontole sisselogimiseks."
        ;;
    *)
        AGENT_BIN="claude"; AGENT_NAME="Claude Code"
        AUTH_NOTE="Esmakäivitusel avatakse brauser Claude Pro/Max kontole sisselogimiseks."
        ;;
esac

echo "==========================================="
echo "  Kiire PATH märkus"
echo "==========================================="
echo ""
echo "  Käsk '$AGENT_BIN' asub ~/.local/bin/ kaustas."
echo "  - Terminalis, mis avati PÄRAST installimist: töötab automaatselt."
echo "  - Terminalis, mis avati ENNE installimist:"
echo "      source ~/.bashrc"
echo "    või ava lihtsalt uus terminal aken."
echo ""

echo "==========================================="
echo "  1. faas lõpetatud - antakse üle $AGENT_NAME-le"
echo "==========================================="
echo ""

# Agendi keel
AGENT_LANG="English"
LANG_PROMPT_SUFFIX=""
if [ "${ELNORA_SKIP_HANDOFF:-}" != "1" ] && [ "${ELNORA_HANDOFF_MODE:-}" != "headless" ] && [ -t 0 ]; then
    echo "  $AGENT_NAME saab sinuga suhelda mis tahes keeles."
    read -r -p "  Mis keeles peaks ta kasutama? [English] " _lang_input || _lang_input=""
    _lang_input="$(printf '%s' "$_lang_input" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"
    if [ -n "$_lang_input" ]; then
        AGENT_LANG="$_lang_input"
    fi
    echo ""
fi

if [ "$AGENT_LANG" != "English" ]; then
    if [ -f ".claude/settings.json" ] && command -v node >/dev/null 2>&1; then
        node -e '
const fs = require("fs");
const [p, lang] = process.argv.slice(1);
const j = JSON.parse(fs.readFileSync(p, "utf8"));
j.language = lang;
fs.writeFileSync(p, JSON.stringify(j, null, 2) + "\n");
' ".claude/settings.json" "$AGENT_LANG" 2>/dev/null && \
            echo "  Claude Code keel seadistatud: $AGENT_LANG"
    fi
    LANG_PROMPT_SUFFIX=" Kasutaja valis suhtluskeeleks $AGENT_LANG - räägi kasutajaga $AGENT_LANG-s alates esimesest sõnumist (kood, käsud ja failide sisu jäävad inglise keeles)."
fi

HANDOFF_PROMPT="Phase 1 of the Elnora AI Agent Hackathon Starter Kit install just completed. Please read INSTALL_FOR_AGENTS.md in this directory and finish Phase 2 setup. The Phase 1 install log is at ~/claude-starter-install.log.${LANG_PROMPT_SUFFIX}"

exec_handoff_agent() {
    # Linuxis kasuta /dev/tty otsest TTY reattach'i
    if ( : </dev/tty >/dev/tty ) 2>/dev/null; then
        exec "$AGENT_BIN" "$HANDOFF_PROMPT" </dev/tty >/dev/tty 2>&1
    fi
    exec "$AGENT_BIN" "$HANDOFF_PROMPT"
}

if command -v "$AGENT_BIN" >/dev/null 2>&1; then
    if [ "${ELNORA_SKIP_HANDOFF:-}" = "1" ]; then
        echo "ELNORA_SKIP_HANDOFF=1 seadistatud - $AGENT_NAME-le antaks üle 2. faasi promptiga. Jäetakse vahele."
        echo "  2. faasi prompt: $HANDOFF_PROMPT"
        exit 0
    fi

    if [ "${ELNORA_HANDOFF_MODE:-}" = "headless" ]; then
        TRANSCRIPT="${ELNORA_HANDOFF_TRANSCRIPT:-$HOME/handoff-transcript.jsonl}"
        if [ "$AGENT_BIN" = "codex" ]; then
            echo "ELNORA_HANDOFF_MODE=headless - käivitatakse codex exec (transcript: $TRANSCRIPT)"
            if [ -z "${CODEX_API_KEY:-}" ] && [ -n "${OPENAI_API_KEY:-}" ]; then
                export CODEX_API_KEY="$OPENAI_API_KEY"
            fi
            codex exec "$HANDOFF_PROMPT" --dangerously-bypass-approvals-and-sandbox 2>&1 \
              | tee "$TRANSCRIPT" > /dev/null
            rc=${PIPESTATUS[0]}
        else
            echo "ELNORA_HANDOFF_MODE=headless - käivitatakse claude -p (transcript: $TRANSCRIPT)"
            claude -p "$HANDOFF_PROMPT" \
                --permission-mode bypassPermissions \
                --output-format stream-json \
                --verbose \
                --max-turns 80 \
              | tee "$TRANSCRIPT" > /dev/null
            rc=${PIPESTATUS[0]}
        fi
        echo ""
        if [ -s "$TRANSCRIPT" ]; then
            echo "$AGENT_NAME käivitus lõppes koodiga $rc (transcript: $TRANSCRIPT, $(wc -l < "$TRANSCRIPT" | tr -d ' ') sündmust)"
        else
            echo "FAILED: $AGENT_NAME ei tootnud transkripti $TRANSCRIPT (exit $rc)" >&2
            [ "$rc" -eq 0 ] && rc=1
        fi
        exit "$rc"
    fi

    # Interaktiivne üleandmine
    if [ "${TERM_PROGRAM:-}" = "vscode" ]; then
        echo "Juba VS Code'is - käivitatakse $AGENT_NAME selles terminalis."
        echo "$AUTH_NOTE"
        echo ""
        exec_handoff_agent
    fi

    if command -v code >/dev/null 2>&1 && [ "${ELNORA_SKIP_VSCODE_HANDOFF:-}" != "1" ]; then
        VSCODE_DIR="$SCRIPT_DIR/.vscode"
        SENTINEL="$VSCODE_DIR/.handoff-pending"
        AGENT_SENTINEL="$VSCODE_DIR/.handoff-agent"
        if [ -d "$VSCODE_DIR" ] && [ -f "$VSCODE_DIR/run-handoff.sh" ]; then
            printf '%s' "$HANDOFF_PROMPT" > "$SENTINEL"
            printf '%s' "$AGENT_BIN" > "$AGENT_SENTINEL"
            chmod +x "$VSCODE_DIR/run-handoff.sh" 2>/dev/null || true

            WORKSPACE_FILE="$SCRIPT_DIR/$(basename "$SCRIPT_DIR").code-workspace"
            if [ ! -f "$WORKSPACE_FILE" ]; then
                cat > "$WORKSPACE_FILE" <<'JSON'
{
  "folders": [
    { "path": "." }
  ],
  "settings": {}
}
JSON
            fi

            echo "Avatakse VS Code - $AGENT_NAME jätkab seal 2. faasi seadistust."
            echo ""
            echo "VS Code kuvab kaks ühekordset dialoogi enne üleandmist. Klõpsa mõlemal:"
            echo "  1. 'Do you trust the authors of the files in this folder?'"
            echo "       -> Klõpsa 'Yes, I trust the authors'"
            echo "  2. 'This workspace has tasks ... Do you want to allow automatic tasks?'"
            echo "       -> Klõpsa 'Allow'"
            echo ""
            echo "Kui $AGENT_NAME ei käivitu automaatselt, ava terminal VS Code'is"
            echo "(Ctrl+\` või View > Terminal) ja käivita:"
            echo "    bash .vscode/run-handoff.sh"
            echo ""

            if code "$WORKSPACE_FILE" >/dev/null 2>&1; then
                exit 0
            fi
            echo "  [!] 'code' käsk ebaõnnestus - kasutatakse terminali üleandmist." >&2
            rm -f "$SENTINEL" "$AGENT_SENTINEL"
        fi
    fi

    echo "Käivitatakse $AGENT_NAME - see loeb INSTALL_FOR_AGENTS.md ja lõpetab seadistuse."
    echo "$AUTH_NOTE"
    echo ""
    exec_handoff_agent
fi

echo "  !  Käsk '$AGENT_BIN' ei leitud - $AGENT_NAME installimine võis ebaõnnestuda."
echo ""
echo "  Vaata parandusnõuandeid ülalpool. Pärast parandamist käivita:"
echo "      $RESUME_CMD"
echo ""

exit 0
