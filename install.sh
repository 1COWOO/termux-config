#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail

REPO_RAW="https://raw.githubusercontent.com/1COWOO/termux-config/main"

# --- 1. 초기 패키지 업데이트 ---
echo "패키지 목록 갱신 및 시스템 업그레이드 중..."
apt update
apt full-upgrade -y

pkg update -y
pkg install -y curl dialog

# --- 2. 미러 선택 ---
echo "미러 선택 도구 다운로드 중..."
FASTEST_REPO="$PREFIX/bin/termux-fastest-repo"
curl -fL --retry 3 "$REPO_RAW/termux-fastest-repo" -o "$FASTEST_REPO"

# 현재 미러 스크립트의 잘못된 dialog 옵션과 HTTP 오류 검사를 보정
sed -i 's/ --and-widget//g' "$FASTEST_REPO"
sed -i 's/curl -s -L --connect-timeout/curl -fsSL --connect-timeout/' "$FASTEST_REPO"
chmod 700 "$FASTEST_REPO"

"$FASTEST_REPO"
pkg update -y
pkg upgrade -y

# --- 3. 기본 도구 및 빌드 의존성 ---
echo "필수 패키지 설치 중..."
pkg install -y \
  termux-auth openssh \
  fastfetch git neovim termux-api zip eza tur-repo glibc-repo \
  tree wget termux-services bat tmux zoxide yazi dust duf net-tools \
  tar procs python tealdeer zsh jq python-psutil \
  patch build-essential autoconf automake libtool pkg-config ncurses

pkg update -y
pkg install -y glibc-runner python3.11

# passwd는 termux-auth 설치 후 실행
echo "Termux 비밀번호 설정..."
passwd
chsh -s zsh

# --- 4. Python 도구 ---
PYTHON_TOOLS="$HOME/.local/venvs/termux-tools"
python3.11 -m venv "$PYTHON_TOOLS"
"$PYTHON_TOOLS/bin/python" -m pip install --upgrade pip
"$PYTHON_TOOLS/bin/python" -m pip install trash-cli thefuck
tldr --update

# --- 5. Oh My Zsh 및 플러그인 ---
rm -rf "$HOME/.oh-my-zsh"

OMZ_INSTALLER="$PREFIX/tmp/oh-my-zsh-install.sh"
curl -fL --retry 3 \
  "https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh" \
  -o "$OMZ_INSTALLER"
sh "$OMZ_INSTALLER" --unattended
rm -f "$OMZ_INSTALLER"

ZSH_CUSTOM_DIR="$HOME/.oh-my-zsh/custom"
mkdir -p "$ZSH_CUSTOM_DIR/plugins"

git clone --depth 1 \
  https://github.com/zsh-users/zsh-autosuggestions.git \
  "$ZSH_CUSTOM_DIR/plugins/zsh-autosuggestions"

git clone --depth 1 \
  https://github.com/zdharma-continuum/fast-syntax-highlighting.git \
  "$ZSH_CUSTOM_DIR/plugins/fast-syntax-highlighting"

# --- 6. Termux 색상, 글꼴 및 특수 키 ---
mkdir -p "$HOME/.termux"

cat > "$HOME/.termux/colors.properties" <<'COLORS'
foreground=#abb2bf
background=#282c34
cursor=#abb2bf

color0=#282c34
color1=#e06c75
color2=#98c379
color3=#e5c07b
color4=#61afef
color5=#c678dd
color6=#56b6c2
color7=#abb2bf

color8=#545862
color9=#e06c75
color10=#98c379
color11=#e5c07b
color12=#61afef
color13=#c678dd
color14=#56b6c2
color15=#c8ccd4

color16=#d19a66
color17=#be5046
color18=#353b45
color19=#3e4451
color20=#565c64
color21=#b6bdca
COLORS

curl -fL --retry 3 \
  "$REPO_RAW/font.ttf" \
  -o "$HOME/.termux/font.ttf"

cat > "$HOME/.termux/termux.properties" <<'PROPERTIES'
extra-keys = [['ESC','/','-','HOME','UP','END','PGUP'],['TAB','CTRL','ALT','LEFT','DOWN','RIGHT','PGDN']]
PROPERTIES

termux-reload-settings

# --- 7. Zsh 설정 ---
cat > "$HOME/.zshrc" <<'ZSH'
export PATH="$HOME/.local/venvs/termux-tools/bin:$PATH"
export ZSH="$HOME/.oh-my-zsh"

ZSH_THEME="robbyrussell"
plugins=(git zsh-autosuggestions fast-syntax-highlighting)

source "$ZSH/oh-my-zsh.sh"

setopt PROMPT_SUBST

function precmd() {
  local last_status=$?

  if [[ "$EUID" -eq 0 ]]; then
    USER_COLOR="%F{red}"
    SYMBOL="#"
  else
    USER_COLOR="%F{39}"
    SYMBOL="$"
  fi

  if [[ $last_status -eq 0 ]]; then
    SYMBOL_COLOR="%f"
  else
    SYMBOL_COLOR="%F{red}"
  fi

  ENDCHAR="${SYMBOL_COLOR}${SYMBOL}%f"
}

PROMPT='${USER_COLOR}kowoo%f@%F{208}kowoo-termux%f %F{39}%~%f ${ENDCHAR} '

alias ls='eza --icons --group-directories-first'
alias ll='ls -l --git'
alias la='ls -a'
alias l='ls --classify'
alias lt='ls --tree'
alias vi='nvim'

eval "$(TF_SHELL=zsh thefuck --alias)"
eval "$(zoxide init zsh)"

alias trash-list='TRASH_VOLUMES=$PWD trash-list'
alias trash-empty='TRASH_VOLUMES=$PWD trash-empty'
alias trash-put='TRASH_VOLUMES=$PWD trash-put'
alias trash-rm='TRASH_VOLUMES=$PWD trash-rm'
alias trash-restore='trash-restore --trash-dir=$HOME/.local/share/Trash'

export LS_COLORS="${LS_COLORS}:*.jar=32:*.dis=31:*.gz=38;5;208:*.xz=38;5;208:*.zip=38;5;208:di=38;5;220:fi=38;5;208:ln=38;5;208:ex=38;5;208:or=38;5;208:mi=38;5;208:so=38;5;208:pi=38;5;208:bd=38;5;208:cd=38;5;208:su=38;5;208:sg=38;5;208:tw=38;5;208:ow=38;5;208:st=38;5;208:ca=38;5;208"
ZSH

# --- 8. Tmux ---
cat > "$HOME/.tmux.conf" <<'TMUX'
set -g default-terminal "tmux-256color"
unbind C-b
set-option -g prefix C-a
bind-key C-a send-prefix
bind | split-window -h
bind - split-window -v
unbind '"'
unbind %
bind -n M-Left select-pane -L
bind -n M-Right select-pane -R
bind -n M-Up select-pane -U
bind -n M-Down select-pane -D
set -g mouse on
set -as terminal-features ",tmux-256color:RGB"
set-window-option -g mode-keys vi
TMUX

# --- 9. NvChad ---
echo "NvChad 설치 중..."
rm -rf "$HOME/.config/nvim" "$HOME/.local/share/nvim" "$HOME/.cache/nvim"
git clone --depth 1 https://github.com/NvChad/starter "$HOME/.config/nvim"

mkdir -p "$HOME/.config/nvim/lua"
cat > "$HOME/.config/nvim/lua/chadrc.lua" <<'LUA'
---@type ChadrcConfig
local M = {}
M.base46 = { theme = "onedark" }
M.ui = { theme_toggle = { "onedark", "one_light" } }
return M
LUA

nvim --headless "+Lazy! sync" +qa

# --- 10. Shizuku rish ---
echo "Shizuku rish 설치 중..."
curl -fL --retry 3 "$REPO_RAW/rish" \
  -o "$PREFIX/bin/rish.new"
curl -fL --retry 3 "$REPO_RAW/rish_shizuku.dex" \
  -o "$PREFIX/bin/rish_shizuku.dex.new"

chmod 700 "$PREFIX/bin/rish.new"
mv -f "$PREFIX/bin/rish.new" "$PREFIX/bin/rish"
mv -f "$PREFIX/bin/rish_shizuku.dex.new" "$PREFIX/bin/rish_shizuku.dex"

# --- 11. 패치된 htop 빌드 및 설치 ---
echo "htop 소스 다운로드 및 패치 중..."
HTOP_DIR="$HOME/htop"
git clone --depth 1 https://github.com/htop-dev/htop.git "$HTOP_DIR"

curl -fL --retry 3 "$REPO_RAW/android-shizuku-htop.patch" \
  -o "$HTOP_DIR/android-shizuku-htop.patch"

(
  cd "$HTOP_DIR" &&
  patch --dry-run -p1 < android-shizuku-htop.patch &&
  patch -p1 < android-shizuku-htop.patch &&
  ./autogen.sh &&
  ./configure --prefix="$PREFIX" &&
  make -j"$(nproc)" &&
  make install
) || {
  echo "htop 패치 또는 빌드 실패" >&2
  exit 1
}

# --- 12. Shizuku 통계 수집기 및 실행 명령 ---
cat > "$PREFIX/bin/start-htop" <<'HTOP'
#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail

if [[ -z "${TMUX:-}" ]]; then
  exec tmux new-session -A -s htop "$PREFIX/bin/start-htop"
fi

if ! rish -c id >/dev/null; then
  echo "Shizuku를 실행하고 Termux 권한을 허용한 뒤 다시 시도하세요." >&2
  exit 1
fi

rish -c 'while :; do
  cat /proc/stat > /data/local/tmp/stat
  cat /proc/uptime > /data/local/tmp/uptime
  cat /proc/loadavg > /data/local/tmp/loadavg
  sleep 1
done' </dev/null >/dev/null 2>&1 &

collector_pid=$!
cleanup() {
  kill "$collector_pid" 2>/dev/null || true
}
trap cleanup EXIT

htop
HTOP

chmod 700 "$PREFIX/bin/start-htop"

echo "===================================================="
echo "설정이 완료됐습니다."
echo "Shizuku를 실행하고 Termux 권한을 허용한 뒤 start-htop을 실행하세요."
echo "Termux:API 기능은 별도 Termux:API Android 앱도 필요합니다."
echo "===================================================="
