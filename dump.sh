#!/bin/bash

URL_FILE="./results.txt"
BASE_DIR="./dumps"

if [ ! -d "$BASE_DIR" ]; then
  mkdir -p "$BASE_DIR"
fi

echo -e "\033[32mProses dumping repositori Git dimulai...\033[0m"

while IFS= read -r URL; do

  DOMAIN=$(echo "$URL" | sed -E 's#https?://([^/]+)/.*#\1#')

  BASE_DOMAIN=$(echo "$DOMAIN" | awk -F. '{print $(NF-2)"."$(NF-1)"."$NF}')

  SUBDOMAIN=$(echo "$DOMAIN" | sed -E "s/\.$BASE_DOMAIN//")

  DOMAIN_DIR="$BASE_DIR/$BASE_DOMAIN"
  SUBDOMAIN_DIR="$DOMAIN_DIR/$SUBDOMAIN"

  echo "Mencoba dump untuk URL: $URL"
  git-dumper "$URL" "$SUBDOMAIN_DIR"

  if [ $? -eq 0 ] && [ -d "$SUBDOMAIN_DIR" ] && [ "$(ls -A $SUBDOMAIN_DIR 2>/dev/null)" ]; then
    echo -e "\033[32mDump berhasil untuk $URL. Hasil disimpan di $SUBDOMAIN_DIR\033[0m"
  else

    [ -d "$SUBDOMAIN_DIR" ] && rm -rf "$SUBDOMAIN_DIR"
    echo -e "\033[31mGagal melakukan dump untuk $URL atau data kosong.\033[0m"
  fi
done <"$URL_FILE"

echo -e "\033[32mProses dumping selesai.\033[0m"
