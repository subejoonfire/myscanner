#!/bin/bash

# Pastikan Anda sudah menginstal dependensi: curl, jq, assetfinder, httpx, dan anew

# Cek apakah domain diberikan sebagai argumen
if [ -z "$1" ]; then
  echo "Usage: $0 <domain1,domain2,domain3,...>"
  exit 1
fi

OUTPUT_FILE="results.txt"
LINKS=""

# Hapus file output jika sudah ada
[ -f "$OUTPUT_FILE" ] && rm "$OUTPUT_FILE"

# Pisahkan domain berdasarkan koma dan proses satu per satu
IFS=',' read -ra DOMAINS <<< "$1"

for DOMAIN in "${DOMAINS[@]}"; do
  echo $'\n'"🚀 Proses scanning untuk domain: $DOMAIN"

  # Ambil sertifikat dari crt.sh dan cari subdomain
  echo "🔍 Mengambil subdomain dari crt.sh dan assetfinder, lalu memeriksa dengan httpx..."

  # Simpan hasil sementara ke file
  TEMP_FILE=$(mktemp)
  curl -s --retry 3 --retry-delay 2 --connect-timeout 10 "https://crt.sh/?q=%25.${DOMAIN}&output=json" |
    jq -r '.[].name_value' | sed 's/\*\.//g' | sort -u |
    assetfinder --subs-only "$DOMAIN" | sort -u |
    sed 's#$#/.git/HEAD#g' | httpx -silent -content-length -status-code -timeout 3 -retries 0 -ports 80,8080,443 -threads 500 -title > "$TEMP_FILE"

  while read -r line; do
    URL=$(echo "$line" | awk '{print $1}' | sed 's#/HEAD##g')
    RAW_STATUS=$(echo "$line" | awk '{print $2}')
    RAW_CONTENT_LENGTH=$(echo "$line" | awk '{print $3}')
    TITLE=$(echo "$line" | awk '{$1=$2=$3=""; print $0}' | xargs)
    
    STATUS=$(echo "$RAW_STATUS" | grep -oE '[0-9]{3}' || echo "0")
    CONTENT_LENGTH=$(echo "$RAW_CONTENT_LENGTH" | grep -oE '[0-9]+')
    
    GREEN='\033[0;32m'
    NC='\033[0m' # No Color
    HASIL=$(echo "$CONTENT_LENGTH" | sed -n '2p')
    
    if [ "$STATUS" -eq 200 ] && [ "$HASIL" -lt 50 ] && [ "$HASIL" -gt 10 ]; then
      echo -e "🟢 URL: $URL | Status: ${RAW_STATUS} | Length: ${RAW_CONTENT_LENGTH} | Title: ${TITLE} | ${GREEN}Vulnerable !${NC}"
      echo "$URL" >> "$OUTPUT_FILE"
      LINKS+="🟢 URL: $URL | Status: ${RAW_STATUS} | Length: ${RAW_CONTENT_LENGTH} | Title: ${TITLE}"$'\n'
    else
      echo "🔴 URL: $URL | Status: ${RAW_STATUS} | Length: ${RAW_CONTENT_LENGTH} | Title: ${TITLE}"
    fi
  done < "$TEMP_FILE"
  
  rm "$TEMP_FILE"

done

# Tampilkan hasil
if [ -s "$OUTPUT_FILE" ]; then
  echo $'\n'"Vulnerable Links:"
  echo -e "$LINKS"
  echo "✅ Proses selesai. Hasil status 200 disimpan di file: $OUTPUT_FILE"
else
  echo ""
  echo "⚠️ Tidak ada URL dengan status 200."
fi
