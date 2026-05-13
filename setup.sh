#!/bin/bash
# ============================================================
# mk1405-vibe setup script
# Run on each participant's laptop during Block 1 of the masterclass.
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/andrewcigan/workshopvibe/main/setup.sh \
#     | VERCEL_TOKEN="..." SUPABASE_URL="..." SUPABASE_KEY="..." STARTER_URL="..." bash
#
# Or with all values in shell environment, just:
#   curl ... | bash
# ============================================================

set -e

echo "==============================================="
echo "  MK1405-VIBE — Setup для мастер-класса 14.05"
echo "==============================================="

# ------------------------------------------------------------
# 1. CHECK ENV VARS (passed from caller / environment)
# ------------------------------------------------------------

if [ -z "${VERCEL_TOKEN}" ] || [ -z "${SUPABASE_URL}" ] || [ -z "${SUPABASE_KEY}" ] || [ -z "${STARTER_URL}" ]; then
  echo ""
  echo "ERROR: Не переданы все ключи."
  echo ""
  echo "Запусти так:"
  echo ""
  echo "  curl -fsSL https://raw.githubusercontent.com/andrewcigan/workshopvibe/main/setup.sh | \\"
  echo "    VERCEL_TOKEN='vcp_...' \\"
  echo "    SUPABASE_URL='https://....supabase.co' \\"
  echo "    SUPABASE_KEY='sb_publishable_...' \\"
  echo "    STARTER_URL='https://...drive.google.com/...zip' \\"
  echo "    bash"
  echo ""
  exit 1
fi

# ------------------------------------------------------------
# 2. CREATE ENV VARS IN ~/.zshrc
# ------------------------------------------------------------

echo ""
echo "[1/5] Записываю секреты в ~/.zshrc..."

# Remove any old MK1405 env vars
sed -i.bak '/# MK1405-VIBE BEGIN/,/# MK1405-VIBE END/d' ~/.zshrc 2>/dev/null || true

cat >> ~/.zshrc <<EOF

# MK1405-VIBE BEGIN — masterclass env vars (auto-set, do not edit)
export VERCEL_TOKEN="${VERCEL_TOKEN}"
export SUPABASE_URL="${SUPABASE_URL}"
export SUPABASE_KEY="${SUPABASE_KEY}"
export NEXT_PUBLIC_SUPABASE_URL="${SUPABASE_URL}"
export NEXT_PUBLIC_SUPABASE_KEY="${SUPABASE_KEY}"
# MK1405-VIBE END
EOF

# Also apply for current shell
export VERCEL_TOKEN
export SUPABASE_URL
export SUPABASE_KEY
export NEXT_PUBLIC_SUPABASE_URL="${SUPABASE_URL}"
export NEXT_PUBLIC_SUPABASE_KEY="${SUPABASE_KEY}"

echo "      OK"

# ------------------------------------------------------------
# 3. DOWNLOAD STARTER FROM GOOGLE DRIVE
# ------------------------------------------------------------

echo ""
echo "[2/5] Скачиваю стартер (около 80 МБ, потерпи)..."

mkdir -p ~/Desktop
cd ~/Desktop

if [ -d "mk1405-starter" ]; then
  echo "      mk1405-starter уже существует, удаляю старую версию..."
  rm -rf mk1405-starter
fi

# Download from Google Drive (need to handle Google's confirmation page for large files)
STARTER_FILE_ID=$(echo "${STARTER_URL}" | grep -oE 'id=[a-zA-Z0-9_-]+' | cut -d= -f2)
if [ -z "${STARTER_FILE_ID}" ]; then
  # Maybe direct URL
  curl -fsSL "${STARTER_URL}" -o mk1405-starter.zip
else
  # Google Drive direct download
  curl -fsSL "https://docs.google.com/uc?export=download&id=${STARTER_FILE_ID}&confirm=yes" \
    -o mk1405-starter.zip
fi

if [ ! -f mk1405-starter.zip ] || [ "$(wc -c < mk1405-starter.zip)" -lt 1000000 ]; then
  echo "ERROR: Стартер не скачался или повреждён. Проверь STARTER_URL."
  exit 1
fi

echo "      OK ($(du -h mk1405-starter.zip | cut -f1))"

# ------------------------------------------------------------
# 4. UNPACK STARTER
# ------------------------------------------------------------

echo ""
echo "[3/5] Распаковываю стартер..."

unzip -q mk1405-starter.zip
rm mk1405-starter.zip

if [ ! -d "mk1405-starter" ]; then
  # Maybe the zip contained the folder under a different name
  EXTRACTED=$(ls -d */ | head -1 | sed 's:/$::')
  if [ -d "${EXTRACTED}" ] && [ "${EXTRACTED}" != "mk1405-starter" ]; then
    mv "${EXTRACTED}" mk1405-starter
  else
    echo "ERROR: Распакованная папка не найдена."
    exit 1
  fi
fi

cd mk1405-starter
if [ ! -d "node_modules" ]; then
  echo "      ВНИМАНИЕ: node_modules не найден в стартере. Запускаю npm install (5-10 мин)..."
  npm install --silent
fi

echo "      OK"

# ------------------------------------------------------------
# 5. INSTALL CLAUDE PLUGIN
# ------------------------------------------------------------

echo ""
echo "[4/5] Устанавливаю плагин mk1405-vibe в Claude Code..."

# Try CLI first (newer Claude Code versions)
if command -v claude >/dev/null 2>&1; then
  claude plugin marketplace add andrewcigan/workshopvibe 2>/dev/null || \
    echo "      (marketplace уже добавлен или добавлю в Claude Code вручную)"
  claude plugin install mk1405-vibe@workshopvibe 2>/dev/null || \
    echo "      (плагин уже установлен или ставится вручную)"
else
  echo "      claude CLI не найден — установи плагин вручную в Claude Code:"
  echo "      /plugin marketplace add andrewcigan/workshopvibe"
  echo "      /plugin install mk1405-vibe@workshopvibe"
fi

echo "      OK"

# ------------------------------------------------------------
# 6. VERIFY
# ------------------------------------------------------------

echo ""
echo "[5/5] Проверяю установку..."

ERRORS=0

if [ -z "${VERCEL_TOKEN}" ]; then
  echo "      ✗ VERCEL_TOKEN не установлен"
  ERRORS=$((ERRORS+1))
fi

if [ -z "${SUPABASE_URL}" ]; then
  echo "      ✗ SUPABASE_URL не установлен"
  ERRORS=$((ERRORS+1))
fi

if [ ! -d ~/Desktop/mk1405-starter ]; then
  echo "      ✗ Стартер не на месте"
  ERRORS=$((ERRORS+1))
fi

if [ ! -d ~/Desktop/mk1405-starter/node_modules ]; then
  echo "      ✗ node_modules не установлены"
  ERRORS=$((ERRORS+1))
fi

if [ "${ERRORS}" -eq 0 ]; then
  echo "      ✓ Всё установлено."
  echo ""
  echo "==============================================="
  echo "  Готово к Блоку 4."
  echo "  Запусти новое окно Terminal (чтобы env vars подтянулись),"
  echo "  потом открой Claude Code."
  echo "==============================================="
else
  echo ""
  echo "ERROR: ${ERRORS} проблем. Позови техническую помощь."
  exit 1
fi
