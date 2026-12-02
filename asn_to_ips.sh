#!/bin/bash
set -o pipefail

# ================================
# Color Variables
# ================================
C='\033[96m'  # Cyan (Banner aur Highlight ke liye)
G='\033[92m'  # Green (Success messages ke liye)
Y='\033[93m'  # Yellow (Processing/Wait messages ke liye)
R='\033[91m'  # Red (Errors ke liye)
NC='\033[0m'  # No Color (Reset karne ke liye)

# ================================
# Banner Function
# ================================
print_banner() {
    echo -e "${C}"
    cat << "EOF"
           Tool By
         ____ ___ _  _ _  _    _    ____
        |  _ \_ _| |/ / |/ /  / \  |  _ \
        | |_) | || ' /| ' /  / _ \ | |_) |
        |  __/| || . \| . \ / ___ \|  __/
        |_|  |___|_|\_\_|\_/_/   \_\_|
EOF
    echo -e "${NC}"
}

# Print the banner
print_banner

# Default output file
OUTPUT_FILE="all_ips.txt"
ORG_NAME=""

# Argument parsing using getopts
while getopts "o:f:h" opt; do
  case $opt in
    o) ORG_NAME="$OPTARG" ;;
    f) OUTPUT_FILE="$OPTARG" ;;
    h) echo -e "${Y}Usage: $0 -o <Organization_Name> [-f <Output_File>]${NC}"
       exit 0 ;;
    *) echo -e "${R}[!] Invalid option.${NC}"
       echo -e "${Y}Usage: $0 -o <Organization_Name> [-f <Output_File>]${NC}"
       exit 1 ;;
  esac
done

# Check if Organization name is provided (Mandatory)
if [ -z "$ORG_NAME" ]; then
    echo -e "${R}[!] Error: Organization name is mandatory.${NC}"
    echo -e "${Y}[i] Usage: $0 -o <Organization_Name> [-f <Output_File>]${NC}"
    exit 1
fi

for tool in amass metabigor mapcidr; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo -e "${R}[-] Missing dependency: $tool${NC}"
        echo -e "${Y}[i] Install the missing tool using the README instructions.${NC}"
        exit 1
    fi
done

# Showing target info in colors
echo -e "${G}[+] Target Organization :${NC} ${C}$ORG_NAME${NC}"
echo -e "${G}[+] Output File         :${NC} ${C}$OUTPUT_FILE${NC}"
echo -e "${Y}[*] Fetching ASNs and CIDRs from Amass & Metabigor... Please wait.${NC}"

# Create a temporary file for intermediate results
TEMP_FILE=$(mktemp)

# Run amass and metabigor in parallel, extract IPs/CIDRs, and save to TEMP_FILE
{ amass intel -org "$ORG_NAME" & echo "$ORG_NAME" | metabigor net --org & wait; } | \
grep -oE '[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+(/[0-9]+)?' | sort -u > "$TEMP_FILE"

# Check if the temporary file has data (If no IPs were found)
if [ ! -s "$TEMP_FILE" ]; then
    echo -e "${R}[!] No IPs or CIDRs found for organization '$ORG_NAME'. Exiting.${NC}"
    rm -f "$TEMP_FILE"
    exit 1
fi

echo -e "${Y}[*] Parsing through mapcidr...${NC}"

# Run mapcidr on the temporary file and save final sorted output
if ! mapcidr -cl "$TEMP_FILE" -silent | sort -u > "$OUTPUT_FILE"; then
    echo -e "${R}[-] Error: Failed to process IP ranges with mapcidr.${NC}"
    rm -f "$TEMP_FILE"
    exit 1
fi

# Clean up temporary file
rm -f "$TEMP_FILE"

echo -e "${G}[+] Done! Unique IPs successfully saved to${NC} ${C}$OUTPUT_FILE${NC}"
