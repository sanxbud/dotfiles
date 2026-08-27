#!/usr/bin/env bash
set -euo pipefail

USER_NAME="${SUDO_USER:-$USER}"
HOME_DIR="$(eval echo "~${USER_NAME}")"
DOTFILES_DIR="${HOME_DIR}/.dotfiles"

echo "== ubuntu dotfiles setup =="
echo "User: ${USER_NAME}"
echo "Home: ${HOME_DIR}"
echo "Dotfiles: ${DOTFILES_DIR}"
echo

if [[ ! -d "${DOTFILES_DIR}" ]]; then
  echo "ERROR: dotfiles directory not found at ${DOTFILES_DIR}"
  echo "Put your dotfiles there (or edit DOTFILES_DIR in this script)."
  exit 1
fi

# ---- machine-specific prompt name ----
DEFAULT_SYSTEM_NAME="ark"

echo
echo "Choose prompt name:"
read -r -p "System name [${DEFAULT_SYSTEM_NAME}]: " SYSTEM_NAME

SYSTEM_NAME="${SYSTEM_NAME:-$DEFAULT_SYSTEM_NAME}"

mkdir -p "${HOME_DIR}/.config/ark"
printf '%s\n' "${SYSTEM_NAME}" > "${HOME_DIR}/.config/ark/system-name"

echo "Prompt name: ${SYSTEM_NAME}"
echo

# ---- packages your zsh/nvim setup expects ----
echo "Installing apt packages..."
sudo apt update
sudo apt install -y \
  zsh tmux git curl stow unzip build-essential ca-certificates \
  fzf ripgrep fd-find bat eza \
  zoxide \
  git-delta

# Ubuntu calls bat "batcat" - your config uses delta and eza; bat is optional
# (If you want "bat" command too, you can symlink it)
if command -v batcat >/dev/null 2>&1 && ! command -v bat >/dev/null 2>&1; then
  sudo ln -sf "$(command -v batcat)" /usr/local/bin/bat || true
fi

echo
echo "Installing Neovim..."

sudo apt install -y snapd

# Make snap commands available immediately in this installer
export PATH="/snap/bin:$PATH"

if snap list nvim >/dev/null 2>&1; then
  echo "Neovim snap already installed - refreshing..."
  sudo snap refresh nvim
else
  sudo snap install nvim --classic
fi

echo "Neovim version:"
/snap/bin/nvim --version | head -n 1

# ---- oh-my-zsh (clone only - does not touch your .zshrc) ----
echo
echo "Installing oh-my-zsh (no .zshrc modifications)..."
if [[ ! -d "${HOME_DIR}/.oh-my-zsh" ]]; then
  git clone --depth=1 https://github.com/ohmyzsh/ohmyzsh.git "${HOME_DIR}/.oh-my-zsh"
fi

echo "Installing oh-my-zsh plugins..."
mkdir -p "${HOME_DIR}/.oh-my-zsh/custom/plugins"

if [[ ! -d "${HOME_DIR}/.oh-my-zsh/custom/plugins/zsh-autosuggestions" ]]; then
  git clone --depth=1 https://github.com/zsh-users/zsh-autosuggestions \
    "${HOME_DIR}/.oh-my-zsh/custom/plugins/zsh-autosuggestions"
fi

if [[ ! -d "${HOME_DIR}/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting" ]]; then
  git clone --depth=1 https://github.com/zsh-users/zsh-syntax-highlighting \
    "${HOME_DIR}/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting"
fi

# ---- backups to avoid stow conflicts ----
echo
TS="$(date +%Y%m%d_%H%M%S)"
BACKUP_DIR="${HOME_DIR}/.dotfiles_backup_${TS}"
mkdir -p "${BACKUP_DIR}"

backup_if_exists () {
  local path="$1"
  if [[ -e "${path}" && ! -L "${path}" ]]; then
    echo "Backing up ${path} -> ${BACKUP_DIR}/"
    mv "${path}" "${BACKUP_DIR}/"
  fi
}

backup_if_exists "${HOME_DIR}/.zshrc"
backup_if_exists "${HOME_DIR}/.aliases"
backup_if_exists "${HOME_DIR}/.tmux.conf"

# If you already have an nvim dir, move it out of the way so stow can link cleanly
if [[ -d "${HOME_DIR}/.config/nvim" && ! -L "${HOME_DIR}/.config/nvim" ]]; then
  echo "Backing up ${HOME_DIR}/.config/nvim -> ${BACKUP_DIR}/nvim"
  mkdir -p "${BACKUP_DIR}/.config"
  mv "${HOME_DIR}/.config/nvim" "${BACKUP_DIR}/.config/nvim"
fi

# ---- stow (WSL-safe: nvim, zsh, tmux, scripts only) ----
echo
echo "Stowing dotfiles (WSL-safe selection)..."
mkdir -p "${HOME_DIR}/.config/nvim"
mkdir -p "${HOME_DIR}/scripts"

stow --dir="${DOTFILES_DIR}/nvim"    --target="${HOME_DIR}/.config/nvim" .
stow --dir="${DOTFILES_DIR}/zsh"     --target="${HOME_DIR}" .
stow --dir="${DOTFILES_DIR}/tmux"    --target="${HOME_DIR}" .
stow --dir="${DOTFILES_DIR}/scripts" --target="${HOME_DIR}/scripts" .

# ---- make zsh default (after dotfiles are in place) ----
echo
echo "Setting zsh as default shell (may prompt depending on your setup)..."
if command -v zsh >/dev/null 2>&1; then
  sudo chsh -s "$(command -v zsh)" "${USER_NAME}" || true
fi

echo
echo "Done."
echo "- Your backups (if any) are in: ${BACKUP_DIR}"
echo "- Open a new terminal (or log out/in) to start zsh."
echo "- Run: nvim  (Lazy should now bootstrap and install plugins)"

