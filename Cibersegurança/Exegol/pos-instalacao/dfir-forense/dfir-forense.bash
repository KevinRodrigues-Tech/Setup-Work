cat << 'EOF' > ~/.exegol/my-resources/setup/arsenal-cheats/dfir-forense/dfir-forense.md
# DFIR & Análise Forense

## Triagem Forense Automatizada - Hashes, VT, YARA, Strings, ExifTool e IoCs
% dfir, forense, triage, auto, report, yara

```bash
triagem-forense <file>
```

## Triagem Estática - Tipo de Arquivo, Hashes e Strings
% dfir, forense, triage, hash, strings

```bash
file <file> && sha256sum <file> && strings -n <min_len|8> <file> | tee /workspace/strings_out.txt
```

## Binwalk - Análise e Extração de Arquivos Embutidos/Firmware
% dfir, forense, binwalk, firmware, carve

```bash
binwalk -e -M <file> -C /workspace/binwalk_extracted
```

## Olevba - Extração e Análise de Macros VBA em Documentos Office
% dfir, forense, olevba, macro, phishing, office

```bash
olevba --decode <file>
```

## Tshark - Extrair Consultas DNS e Requisições HTTP de PCAP
% dfir, forense, tshark, pcap, network, dns, http

```bash
tshark -r <pcap_file> -Y "dns.flags.response == 0 || http.request" -T fields -e frame.time -e ip.src -e ip.dst -e dns.qry.name -e http.host -e http.request.uri
```

## Tshark - Exportar Objetos HTTP de uma Captura PCAP
% dfir, forense, tshark, pcap, extract, http

```bash
tshark -r <pcap_file> --export-objects "http,/workspace/pcap_http_objects"
```

## YARA - Escanear Diretório ou Artefato com Regras Personalizadas
% dfir, forense, yara, malware, hunt

```bash
yara -r -s <yara_rule_file|/opt/my-resources/yara/index.yar> <target_path|/workspace>
```

## Volatility 3 - Listar Processos e Conexões de Rede (Memória Windows)
% dfir, forense, volatility, memory, ram, windows

```bash
vol -f <memory_dump> windows.pslist && vol -f <memory_dump> windows.netscan
```
EOF
