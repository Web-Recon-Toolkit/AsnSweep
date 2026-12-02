# AsnSweep — ASN Discovery & Scope Correlation Toolkit

This repository currently contains two main scripts:
1. **Org IP Fetcher** (`asn_to_ips.sh`)
2. **Scope Hunter Pro** (`Scope_checker.sh`)

---

## 1. Org IP Fetcher (`asn_to_ips.sh`)

This script automates the process of gathering Autonomous System Numbers (ASNs) and CIDRs for a specific target organization. It queries sources using Amass and Metabigor, parses the subnets, and extracts a clean, deduplicated list of live IP addresses using Mapcidr.
Just By giving Org name It auto finds its Asn --> Fetches Ip+Cidr  --> Dissolve into ips --> Deduplication --> Output ips in clean Format 

**Usage:**
```bash
chmod +x asn_to_ips.sh
./asn_to_ips.sh -o "Organization Name" [-f custom_output.txt]
```

---

## 2. Scope Hunter  (`Scope_checker.sh`) 🎯
**Scope Hunter** is an advanced, bulletproof IP and subdomain filtering script. When you collect a massive list of raw IPs during recon, it's critical to verify which IPs *actually* belong to your target to avoid out-of-scope testing. 

**What it does & How it works:**
*   **TLS/SSL Certificate Extraction (`tlsx`):** It actively probes the provided IP addresses to extract Subject Alternative Names (SANs) and Common Names (CNs) from their SSL/TLS certificates.
*   **Reverse DNS Lookup (`dnsx`):** It performs PTR record lookups to find domains associated with the IP addresses.
*   **Strict Regex Filtering:** It dynamically builds strict regular expressions to match your target domain(s) and filters the output so you only get IPs mathematically proven to be in-scope.
*   **Hidden Subdomain Discovery:** As a powerful byproduct, it extracts any hidden, internal, or staging subdomains found within the SSL certificates or DNS records that match your target scope!

**Usage:**
```bash
chmod +x Scope_checker.sh

# Scenario A: Filtering IPs against a single target domain
./Scope_checker.sh -i raw_ips.txt -d target.com

# Scenario B: Filtering IPs against a list of in-scope domains
./Scope_checker.sh -i raw_ips.txt -f domains_list.txt
```

---

## ⚙️ Dependencies & Installation

### Prerequisites
Make sure you have Go installed on your Linux system:
```bash
sudo apt update
sudo apt install golang -y
```

### Install Required Tools
Run the following commands to install all the required tools for both scripts.

**Tools for Script 1 (Org IP Fetcher):**
```bash
# Amass
go install -v github.com/owasp-amass/amass/v4/...@master

# Metabigor
go install github.com/j3ssie/metabigor@latest

# Mapcidr
go install -v github.com/projectdiscovery/mapcidr/cmd/mapcidr@latest
```

**Tools for Script 2 (Scope Hunter Pro):**
```bash
# Tlsx
go install -v github.com/projectdiscovery/tlsx/cmd/tlsx@latest

# Dnsx
go install -v github.com/projectdiscovery/dnsx/cmd/dnsx@latest
```
## Output Files

### Org IP Fetcher
- `all_ips.txt` — Default output file.
- Custom output can be specified using `-f`.

### Scope Checker
- `clean_inscope_ips.txt` — Matching IP addresses.
- `hidden_subdomains.txt` — Additional matching hostnames.

Note: Scope Checker writes these files in the current
working directory. Existing files with the same names
may be overwritten.


The toolkit uses ASN/CIDR discovery, TLS certificate data,
and reverse DNS records to identify candidate assets
associated with a supplied organization or domain.

Note: Results are candidates for further scope verification.
Always validate assets against the official authorized
scope before conducting security testing.


---
*Happy Hunting! 🐛*
