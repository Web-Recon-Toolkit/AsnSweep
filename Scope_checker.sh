#!/usr/bin/env bash

# Terminal Colors
RED="\033[0;31m"
GREEN="\033[0;32m"
BLUE="\033[0;34m"
YELLOW="\033[1;33m"
CYAN="\033[96m" # Added for Banner
RESET="\033[0m"

# ================================
# Banner Function
# ================================
print_banner() {
    echo -e "${CYAN}"
    cat << "EOF"
           Tool By
         ____ ___ _  _ _  _    _    ____
        |  _ \_ _| |/ / |/ /  / \  |  _ \
        | |_) | || ' /| ' /  / _ \ | |_) |
        |  __/| || . \| . \ / ___ \|  __/
        |_|  |___|_|\_\_|\_/_/   \_\_|
EOF
    echo -e "${RESET}"
}

# Print the banner
print_banner

IP_LIST=""
TARGET_DOMAIN=""
DOMAIN_FILE=""

# Parse flags (-i for IP list, -d for single domain, -f for domain file)
while [[ "$#" -gt 0 ]]; do
    case $1 in
        -i|--input) IP_LIST="$2"; shift ;;
        -d|--domain) TARGET_DOMAIN="$2"; shift ;;
        -f|--domain-file) DOMAIN_FILE="$2"; shift ;;
        *) 
            echo -e "${RED}[-] Unknown parameter: $1${RESET}"
            exit 1 
            ;;
    esac
    shift
done

if [[ -z "$IP_LIST" ]] || ( [[ -z "$TARGET_DOMAIN" ]] && [[ -z "$DOMAIN_FILE" ]] ); then
    echo -e "${YELLOW}Scope Hunter Pro - Bulletproof IP/Subdomain Filter${RESET}"
    echo -e "${RED}Usage: $0 -i <raw_ips.txt> (-d <target_domain.com> | -f <domains_list.txt>)${RESET}"
    exit 1
fi

# 1. Dependency Check (Fails gracefully if tools are missing)
for tool in tlsx dnsx awk grep sed tr sort; do
    if ! command -v $tool &> /dev/null; then
        echo -e "${RED}[-] Error: Required tool '$tool' is not installed or not in PATH.${RESET}"
        exit 1
    fi
done

if [[ ! -f "$IP_LIST" ]]; then
    echo -e "${RED}[-] Error: Input file '$IP_LIST' not found!${RESET}"
    exit 1
fi

# Build dynamic regex patterns based on whether -d or -f was provided
COMBINED_REGEX=""
SUB_REGEX=""

if [[ -n "$TARGET_DOMAIN" ]]; then
    echo -e "${BLUE}[*] Target Domain: ${TARGET_DOMAIN}${RESET}"
    ESC_DOM="${TARGET_DOMAIN//./\.}"
    COMBINED_REGEX="(\.|^)${ESC_DOM}( |,|\]|$)"
    SUB_REGEX="(?:[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?\.)+${ESC_DOM}|${ESC_DOM}"
else
    if [[ ! -f "$DOMAIN_FILE" ]]; then
        echo -e "${RED}[-] Error: Domain file '$DOMAIN_FILE' not found!${RESET}"
        exit 1
    fi
    echo -e "${BLUE}[*] Target Domain List: ${DOMAIN_FILE}${RESET}"
    
    DOMAINS_REGEX_PART=""
    SUB_PARTS=""
    while IFS= read -r dom; do
        [[ -z "$dom" || "$dom" =~ ^# ]] && continue
        esc="${dom//./\.}"
        if [[ -z "$DOMAINS_REGEX_PART" ]]; then
            DOMAINS_REGEX_PART="${esc}"
            SUB_PARTS="(?:[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?\.)+${esc}|${esc}"
        else
            DOMAINS_REGEX_PART="${DOMAINS_REGEX_PART}|${esc}"
            SUB_PARTS="${SUB_PARTS}|(?:[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?\.)+${esc}|${esc}"
        fi
    done < "$DOMAIN_FILE"

    COMBINED_REGEX="(\.|^)(${DOMAINS_REGEX_PART})( |,|\]|$)"
    SUB_REGEX="${SUB_PARTS}"
fi

echo -e "${BLUE}[*] Starting TLS/SSL Certificate Extraction (tlsx)...${RESET}"

# Run tlsx logic
tlsx -l "$IP_LIST" -san -sa=true -cn -c 100 -silent -nc -retry 5 | grep -iE "$COMBINED_REGEX" > tlsx_raw.txt

echo -e "${BLUE}[*] Starting Reverse DNS Lookup (dnsx)...${RESET}"
# Run dnsx logic[cite: 1]
dnsx -l "$IP_LIST" -ptr -silent -nc -t 50 | grep -iE "$COMBINED_REGEX" > dnsx_raw.txt

echo -e "${YELLOW}[!] Processing and Filtering Results...${RESET}"

# --- Extracting Clean IPs ---[cite: 1]
> temp_ips.txt
if [[ -s tlsx_raw.txt ]]; then
    awk '{print $1}' tlsx_raw.txt | sed -e 's/:[0-9]*$//' -e 's/^\[//' -e 's/\]$//' >> temp_ips.txt
fi
if [[ -s dnsx_raw.txt ]]; then
    awk '{print $1}' dnsx_raw.txt >> temp_ips.txt
fi

# Prevent sort from hanging on empty inputs[cite: 1]
if [[ -s temp_ips.txt ]]; then
    sort -u temp_ips.txt > clean_inscope_ips.txt
else
    > clean_inscope_ips.txt
fi

# --- Extracting Hidden Subdomains ---[cite: 1]
> hidden_subdomains.txt
if [[ -s tlsx_raw.txt || -s dnsx_raw.txt ]]; then
    # OPTIMIZATION: Removed unnecessary 'cat' (Useless Use of Cat) and fed files directly to grep
    grep -hoP "$SUB_REGEX" tlsx_raw.txt dnsx_raw.txt 2>/dev/null | \
        tr '[:upper:]' '[:lower:]' | \
        sort -u > hidden_subdomains.txt
fi

# Clean up temporary files[cite: 1]
rm -f tlsx_raw.txt dnsx_raw.txt temp_ips.txt

# Output Results[cite: 1]
IP_COUNT=$(wc -l < clean_inscope_ips.txt 2>/dev/null || echo "0")
SUB_COUNT=$(wc -l < hidden_subdomains.txt 2>/dev/null || echo "0")

echo -e "\n${GREEN}[✔] Recon Completed Successfully!${RESET}"
echo -e "${GREEN}[+] In-Scope IPs Saved to: clean_inscope_ips.txt (Total: ${IP_COUNT})${RESET}"
echo -e "${GREEN}[+] Hidden Subdomains Saved to: hidden_subdomains.txt (Total: ${SUB_COUNT})${RESET}"
