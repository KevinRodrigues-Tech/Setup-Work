cat << 'EOF' > ~/.exegol/my-resources/setup/arsenal-cheats/vulnerabilidades/vuln-scan.md
# Análise de Vulnerabilidades & CVEs

## Nuclei - Varredura por Severidade (Critical, High, Medium)
% vuln, nuclei, cve, web, scan

```bash
nuclei -u <url> -s critical,high,medium -rl <rate_limit|50> -o /workspace/nuclei_scan.txt
```

## Nuclei - Buscar Apenas CVEs Conhecidos no Alvo
% vuln, nuclei, cve, exploit

```bash
nuclei -u <url> -tags cve -s critical,high -o /workspace/nuclei_cves.txt
```

## Nmap NSE - Varredura de Vulnerabilidades em Portas Específicas
% vuln, nmap, nse, scan, ports

```bash
nmap -sV --script vuln -p <ports|21,22,80,443,445,3389> <ip> -oN /workspace/nmap_vuln_<ip>.txt
```

## testssl.sh - Auditoria Completa de SSL/TLS e Cifras Fracas
% vuln, tls, ssl, testssl, crypto

```bash
testssl.sh --warnings batch <domain> | tee /workspace/testssl_<domain>.txt
```

## SearchSploit - Buscar Exploits Locais por Serviço/Versão
% vuln, searchsploit, exploitdb, cve

```bash
searchsploit <service_query>
```
EOF
