cat << 'EOF' > ~/.exegol/my-resources/bin/triagem-forense
#!/usr/bin/env bash

if [ -z "$1" ] || [ ! -f "$1" ]; then
  echo "Uso: triagem-forense <caminho_do_arquivo>"
  exit 1
fi

TARGET="$1"
BASENAME=$(basename "$TARGET")
SAFE_NAME=$(echo "$BASENAME" | tr -cd '[:alnum:]._-')
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
OUT_DIR="/workspace/triagem_${SAFE_NAME}_${TIMESTAMP}"
REPORT="$OUT_DIR/relatorio_triagem.md"
YARA_RULES="/opt/my-resources/yara/index.yar"

mkdir -p "$OUT_DIR"

echo "[+] Iniciando triagem estática de: $BASENAME"
echo "[+] Salvando resultados em: $OUT_DIR"

# 1. Identificação e Hashes
FILE_TYPE=$(file -b "$TARGET")
FILE_SIZE=$(du -h "$TARGET" | awk '{print $1}')
MD5=$(md5sum "$TARGET" | awk '{print $1}')
SHA1=$(sha1sum "$TARGET" | awk '{print $1}')
SHA256=$(sha256sum "$TARGET" | awk '{print $1}')

# 2. Consulta VirusTotal v3 (apenas pelo SHA256)
VT_OUT="Variável VT_API_KEY não configurada. Consulta ignorada."
if [ -n "$VT_API_KEY" ]; then
  echo "[+] Consultando SHA256 no VirusTotal..."
  VT_RESP=$(curl -s -w "\n%{http_code}" \
    --request GET \
    --url "[https://www.virustotal.com/api/v3/files/$](https://www.virustotal.com/api/v3/files/$){SHA256}" \
    --header "x-apikey: ${VT_API_KEY}")
  VT_CODE=$(echo "$VT_RESP" | tail -n1)
  VT_BODY=$(echo "$VT_RESP" | sed '$d')

  case "$VT_CODE" in
    200)
      echo "$VT_BODY" > "$OUT_DIR/virustotal_raw.json"
      if command -v jq >/dev/null 2>&1; then
        VT_OUT=$(echo "$VT_BODY" | jq -r '
          .data.attributes as $a |
          "Nome conhecido: \($a.meaningful_name // "N/A")\n" +
          "Classificação: \($a.popular_threat_classification.suggested_threat_label // "N/A")\n" +
          "Reputação: \($a.reputation // 0)\n" +
          "Detecções: Malicioso=\($a.last_analysis_stats.malicious // 0) | Suspeito=\($a.last_analysis_stats.suspicious // 0) | Não detectado=\($a.last_analysis_stats.undetected // 0)"
        ')
      else
        VT_OUT="Resultado encontrado (HTTP 200). Instale o jq para formatar ou leia virustotal_raw.json."
      fi
      ;;
    404)
      VT_OUT="Hash não encontrado na base do VirusTotal (amostra inédita ou nunca enviada)."
      ;;
    401|403)
      VT_OUT="Erro de autenticação (HTTP $VT_CODE): verifique sua VT_API_KEY."
      ;;
    429)
      VT_OUT="Limite de requisições da API gratuita atingido (HTTP 429). Aguarde 1 minuto."
      ;;
    *)
      VT_OUT="Falha na consulta ao VirusTotal (HTTP $VT_CODE)."
      ;;
  esac
fi

# 3. Strings (ASCII e UTF-16LE)
strings -n 6 "$TARGET" > "$OUT_DIR/strings_ascii.txt" 2>/dev/null
strings -e l -n 6 "$TARGET" > "$OUT_DIR/strings_utf16le.txt" 2>/dev/null
cat "$OUT_DIR/strings_ascii.txt" "$OUT_DIR/strings_utf16le.txt" > "$OUT_DIR/strings_all.txt"

# 4. Extração rápida de IoCs das strings
URLS=$(grep -Eo 'https?://[^"'\'' <>()]+' "$OUT_DIR/strings_all.txt" | sort -u | head -n 50)
IPS=$(grep -Eo '\b([0-9]{1,3}\.){3}[0-9]{1,3}\b' "$OUT_DIR/strings_all.txt" | sort -u | head -n 50)
EMAILS=$(grep -Eo '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' "$OUT_DIR/strings_all.txt" | sort -u | head -n 50)

# 5. YARA
YARA_OUT="Nenhuma regra YARA acionada."
if command -v yara >/dev/null 2>&1 && [ -f "$YARA_RULES" ]; then
  YARA_RAW=$(yara -s "$YARA_RULES" "$TARGET" 2>&1)
  if [ -n "$YARA_RAW" ]; then
    YARA_OUT="$YARA_RAW"
    echo "$YARA_RAW" > "$OUT_DIR/yara_matches.txt"
  fi
else
  YARA_OUT="YARA ou arquivo $YARA_RULES não encontrado."
fi

# 6. ExifTool
if command -v exiftool >/dev/null 2>&1; then
  exiftool -a -u -g1 "$TARGET" > "$OUT_DIR/exiftool_full.txt" 2>&1
  EXIF_SUMMARY=$(head -n 35 "$OUT_DIR/exiftool_full.txt")
else
  EXIF_SUMMARY="ExifTool não instalado."
fi

# 7. Binwalk (assinaturas embutidas)
if command -v binwalk >/dev/null 2>&1; then
  BINWALK_OUT=$(binwalk "$TARGET" 2>/dev/null | tail -n +4)
  [ -z "$BINWALK_OUT" ] && BINWALK_OUT="Nenhuma assinatura embutida detectada."
else
  BINWALK_OUT="Binwalk não instalado."
fi

# 8. Olevba (caso seja documento Office)
OLEVBA_OUT="Não aplicável ou olevba não instalado."
if command -v olevba >/dev/null 2>&1; then
  case "${BASENAME,,}" in
    *.doc|*.docm|*.xls|*.xlsm|*.ppt|*.pptm|*.rtf|*.bin)
      olevba --decode "$TARGET" > "$OUT_DIR/olevba_analysis.txt" 2>&1
      OLEVBA_OUT="Análise VBA concluída. Detalhes salvos em olevba_analysis.txt."
      ;;
  esac
fi

# Monta o relatório consolidado em Markdown
cat << REPORT_EOF > "$REPORT"
# Relatório de Triagem Forense — $BASENAME

* **Data da Análise:** $(date +"%Y-%m-%d %H:%M:%S %Z")
* **Arquivo Analisado:** \`$TARGET\`
* **Tipo Identificado:** \`$FILE_TYPE\`
* **Tamanho:** \`$FILE_SIZE\`

---

## 1. Hashes Criptográficos (IoCs)

| Algoritmo | Valor |
| :--- | :--- |
| **MD5** | \`$MD5\` |
| **SHA1** | \`$SHA1\` |
| **SHA256** | \`$SHA256\` |

---

## 2. Threat Intelligence (VirusTotal)

\`\`\`text
$VT_OUT
\`\`\`

---

## 3. Detecções YARA

\`\`\`text
$YARA_OUT
\`\`\`

---

## 4. Indicadores Extraídos (Strings)

### URLs Encontradas (Top 50)
\`\`\`text
${URLS:-Nenhuma URL encontrada.}
\`\`\`

### Endereços IPv4 Encontrados (Top 50)
\`\`\`text
${IPS:-Nenhum IPv4 encontrado.}
\`\`\`

### E-mails Encontrados (Top 50)
\`\`\`text
${EMAILS:-Nenhum e-mail encontrado.}
\`\`\`

---

## 5. Assinaturas Embutidas (Binwalk) e Macros (Olevba)

**Binwalk:**
\`\`\`text
$BINWALK_OUT
\`\`\`

**Olevba:** $OLEVBA_OUT

---

## 6. Resumo de Metadados (ExifTool)

\`\`\`text
$EXIF_SUMMARY
\`\`\`

---

## Arquivos Gerados nesta Triagem
* \`relatorio_triagem.md\` (este resumo)
* \`strings_ascii.txt\` e \`strings_utf16le.txt\`
* \`exiftool_full.txt\`
* \`virustotal_raw.json\` (quando encontrado no VT)
REPORT_EOF

echo "[✓] Triagem concluída!"
echo "[✓] Relatório principal: $REPORT"
EOF

chmod +x ~/.exegol/my-resources/bin/triagem-forense
```

### Validação Rápida (Assinatura EICAR)
Dentro do container (`exegol start geral`), valide o pipeline completo utilizando a string padrão de teste inofensiva EICAR:

```bash
printf '%s' 'X5O!P%@AP[4\PZX54(P^)7CC)7}$EICAR-STANDARD-ANTIVIRUS-TEST-FILE!$H+H*' > /tmp/eicar.com
triagem-forense /tmp/eicar.com
rm -f /tmp/eicar.com
cat /workspace/triagem_eicar.com_*/relatorio_triagem.md
```
