#!/bin/bash
# OpenClaw Full Setup Script
# Created: 2026-02-03
# Run this to fix all blockers

set -e

echo "🔧 OpenClaw Setup Script"
echo "========================"
echo ""

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# ============================================
# 1. XCODE SETUP
# ============================================
echo "📱 Step 1: Checking Xcode..."

if [ -d "/Applications/Xcode.app" ]; then
    echo -e "${GREEN}✓${NC} Xcode found"
    
    # Check if it's the active developer directory
    CURRENT_PATH=$(xcode-select -p 2>/dev/null || echo "")
    if [ "$CURRENT_PATH" != "/Applications/Xcode.app/Contents/Developer" ]; then
        echo "  Setting Xcode as active developer directory..."
        sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
        echo -e "${GREEN}✓${NC} Xcode activated"
    else
        echo -e "${GREEN}✓${NC} Xcode already active"
    fi
    
    # Accept license if needed
    if ! xcodebuild -license check 2>/dev/null; then
        echo "  Accepting Xcode license..."
        sudo xcodebuild -license accept
        echo -e "${GREEN}✓${NC} License accepted"
    fi
else
    echo -e "${YELLOW}⚠${NC} Xcode NOT installed"
    echo "  Install from: Mac App Store"
    echo "  Or download from: https://developer.apple.com/download/all/"
    echo "  (Requires ~10GB free space, ~30 min download)"
    echo ""
    echo "  After installing, re-run this script"
fi

echo ""

# ============================================
# 2. WHATSAPP (wacli) SETUP
# ============================================
echo "💬 Step 2: Checking WhatsApp (wacli)..."

if command -v wacli &> /dev/null; then
    echo -e "${GREEN}✓${NC} wacli installed"
    
    # Check if authenticated
    if wacli doctor 2>&1 | grep -q "authenticated"; then
        echo -e "${GREEN}✓${NC} Already authenticated"
    else
        echo -e "${YELLOW}⚠${NC} Not authenticated"
        echo "  Run: wacli auth"
        echo "  Then scan the QR code with WhatsApp on your phone"
        echo ""
        read -p "  Start authentication now? (y/n): " START_AUTH
        if [ "$START_AUTH" = "y" ]; then
            wacli auth
        fi
    fi
else
    echo -e "${YELLOW}⚠${NC} wacli not installed"
    echo "  Installing via Homebrew..."
    brew install steipete/tap/wacli
    echo -e "${GREEN}✓${NC} wacli installed"
    echo ""
    echo "  Next: Run 'wacli auth' and scan QR code"
fi

echo ""

# ============================================
# 3. API KEYS SETUP
# ============================================
echo "🔑 Step 3: Configuring API Keys..."
echo ""
echo "  You'll need API keys from:"
echo "  - OpenAI: https://platform.openai.com/api-keys"
echo "  - Anthropic: https://console.anthropic.com/"
echo "  - Google: https://aistudio.google.com/app/apikey"
echo ""

# OpenAI
echo -n "  OpenAI API key (sk-...): "
read -s OPENAI_KEY
echo ""
if [ -n "$OPENAI_KEY" ]; then
    openclaw agents add openai --key "$OPENAI_KEY"
    echo -e "  ${GREEN}✓${NC} OpenAI configured"
else
    echo -e "  ${YELLOW}⚠${NC} Skipped"
fi

# Anthropic
echo -n "  Anthropic API key (sk-ant-...): "
read -s ANTHROPIC_KEY
echo ""
if [ -n "$ANTHROPIC_KEY" ]; then
    openclaw agents add anthropic --key "$ANTHROPIC_KEY"
    echo -e "  ${GREEN}✓${NC} Anthropic configured"
else
    echo -e "  ${YELLOW}⚠${NC} Skipped"
fi

# Google
echo -n "  Google API key: "
read -s GOOGLE_KEY
echo ""
if [ -n "$GOOGLE_KEY" ]; then
    openclaw agents add google --key "$GOOGLE_KEY"
    echo -e "  ${GREEN}✓${NC} Google configured"
else
    echo -e "  ${YELLOW}⚠${NC} Skipped"
fi

echo ""
echo "========================"
echo -e "${GREEN}Setup complete!${NC}"
echo ""
echo "Next steps:"
echo "1. If Xcode wasn't installed, install it and re-run this script"
echo "2. Run 'wacli sync --follow' to keep WhatsApp connected"
echo "3. Test API keys with: openclaw agents list"
