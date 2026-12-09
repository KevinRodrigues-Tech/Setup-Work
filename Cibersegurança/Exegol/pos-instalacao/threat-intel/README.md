cat << 'EOF' > ~/.exegol/my-resources/setup/arsenal-cheats/threat-intel/threat-intel.md
# Threat Intelligence & Enriquecimento de IoCs

## Shodan InternetDB - Portas, CPEs e CVEs de um IP (Sem API Key)
% threat-intel, shodan, ip, cve, ioc

```bash
curl -s "https://internetdb.shodan.io/<ip>" | jq
```

## RIPEstat - Prefixo BGP e ASN de um IP Suspeito (Sem API Key)
% threat-intel, asn, bgp, ip, network

```bash
curl -s "https://stat.ripe.net/data/prefix-overview/data.json?resource=<ip>" | jq '.data | {asns, block, is_less_specific}'
```

## IPinfo - Geolocalização e Organização de IP
% threat-intel, ipinfo, geoip, ioc

```bash
curl -s "https://ipinfo.io/<ip>/json" | jq
```

## VirusTotal v3 - Consultar Reputação de Hash (SHA256/MD5)
% threat-intel, virustotal, hash, malware, ioc

```bash
curl -s --request GET --url "https://www.virustotal.com/api/v3/files/<hash>" --header "x-apikey: <vt_api_key>" | jq '.data.attributes | {meaningful_name, type_description, last_analysis_stats, popular_threat_classification}'
```

## VirusTotal v3 - Consultar Reputação de IP
% threat-intel, virustotal, ip, ioc

```bash
curl -s --request GET --url "https://www.virustotal.com/api/v3/ip_addresses/<ip>" --header "x-apikey: <vt_api_key>" | jq '.data.attributes | {as_owner, country, last_analysis_stats}'
```
EOF
