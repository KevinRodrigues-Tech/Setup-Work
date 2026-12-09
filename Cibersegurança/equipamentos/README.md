# 🧰 Materiais e Equipamentos Essenciais em Cybersecurity

> Inventário estruturado (`#cyber` • `00-Cybersecurity Geral`) de hardware físico, sistemas operacionais, ferramentas de análise de rede, equipamentos de OPSEC e plataformas de estudo para operações de segurança autorizadas.

* **Categoria:** Cybersecurity / Hardware, Ferramentas & OPSEC
* **Foco:** Pentest Físico/Wireless, RF/RFID, Forense Digital, Segurança Operacional e Formação
* **Arquivo de referência:** `seguranca/materiais-equipamentos-cybersecurity.md`

---

## 🗺️ Visão Geral do Arsenal

```mermaid
flowchart TB
    Arsenal["🧰 Arsenal de Cybersecurity"]

    Arsenal --> HW["🔌 Hardware Físico\n• USB & Armazenamento\n• Rede & Wireless (Hak5 / Alfa)\n• RF, RFID & Microcontroladores"]
    Arsenal --> OS["💻 Sistemas Operacionais\n• Kali Linux & Parrot OS\n• Tails OS (OPSEC)\n• REMnux & SIFT (Malware/Forense)"]
    Arsenal --> NET["📡 Análise & Exploração\n• Wireshark & Nmap\n• Burp Suite & Metasploit\n• Aircrack-ng"]
    Arsenal --> OPSEC["🔐 OPSEC & Proteção Física\n• YubiKey / Titan Key\n• Bitwarden / KeePass\n• VPN & Faraday Bag"]
    Arsenal --> EDU["📚 Estudo & Certificações\n• Security+, CEH, OSCP, CISSP\n• THM, HTB & PortSwigger"]
```

---

## 🔌 1. Hardware Físico

### 💾 Pendrives e Armazenamento

| Equipamento | Categoria | Função Principal |
| :--- | :--- | :--- |
| **USB Rubber Ducky (Hak5)** | HID Attack / Automação | Pendrive que emula um teclado físico para injeção rápida de payloads (DuckyScript). |
| **USBKill** | Teste de Hardware | Dispositivo projetado para testar a resistência e proteção elétrica de portas contra surtos via USB. |
| **Pendrive Bootável (Kali Linux / Parrot OS)** | Live OS / Resposta | Sistema operacional portátil (com persistência opcional) para auditorias em campo e análise forense. |
| **SSD / HD Externo Criptografado** | Armazenamento Seguro | Transporte e backup isolado de evidências, imagens forenses e dados sensíveis (ex.: LUKS / VeraCrypt). |

### 📡 Dispositivos de Rede e Wireless

| Equipamento | Categoria | Função Principal |
| :--- | :--- | :--- |
| **Wi-Fi Pineapple (Hak5)** | Auditoria Wireless | Plataforma dedicada para auditoria de redes sem fio, captura de handshakes e simulação de pontos de acesso (*Rogue AP*). |
| **LAN Turtle (Hak5)** | Implante de Rede | Adaptador USB-Ethernet discreto para acesso remoto persistente, *Man-in-the-Middle* (MitM) e *pivoting* em redes cabeadas. |
| **Packet Squirrel (Hak5)** | Tap / Captura de Tráfego | Implante Ethernet inline para captura de pacotes (`tcpdump`), inspeção de tráfego e túneis VPN transparentes. |
| **Adaptador Wi-Fi com Modo Monitor** *(ex.: Alfa AWUS036ACH)* | Interface Wireless | Placa USB externa com suporte a modo monitor e injeção de pacotes para auditorias Wi-Fi (`2.4 GHz` / `5 GHz`). |

### 📻 RF, RFID/NFC, Microcontroladores e Segurança Física

| Equipamento | Categoria | Função Principal |
| :--- | :--- | :--- |
| **Flipper Zero** | Multi-ferramenta Portátil | Dispositivo compacto para análise e emulação de protocolos Sub-GHz, RFID, NFC, Infravermelho, iButton e BadUSB. |
| **HackRF One / RTL-SDR** | Rádio Definido por Software (SDR) | Recepção (RTL-SDR) e transmissão/recepção (HackRF One) para análise de espectros e sinais de radiofrequência. |
| **Proxmark3** | RFID / NFC | Ferramenta especializada para leitura, análise criptográfica, auditoria e clonagem de credenciais RFID e NFC. |
| **Raspberry Pi** | Computador Embarcado | Usado como implante de rede (*drop box*), *honeypot*, servidor portátil de testes ou sensor de monitoramento. |
| **Arduino / ESP8266 / ESP32** | Microcontroladores | Prototipação de dispositivos customizados de auditoria (HID, *deauthers* de laboratório, sensores IoT e BLE). |
| **Câmera de Inspeção / Endoscópica** | Segurança Física | Inspeção visual de dutos, forros, fechaduras e pontos cegos durante avaliações de segurança física (*Physical Pentest*). |

---

## 💻 2. Software e Sistemas Operacionais

| Sistema Operacional | Foco Principal | Quando Utilizar |
| :--- | :--- | :--- |
| **Kali Linux** | Pentesting & Red Team | Distribuição padrão para testes de intrusão, com centenas de ferramentas ofensivas pré-configuradas. |
| **Parrot OS** | Pentesting & Privacidade | Alternativa mais leve ao Kali Linux, voltada para testes de segurança, desenvolvimento e privacidade. |
| **Tails OS** | Privacidade & Anonimato | Sistema *amnesic* executado via USB que roteia todo o tráfego pela rede Tor e não deixa rastros no disco local. |
| **REMnux** | Análise de Malware | Distribuição Linux especializada em engenharia reversa e análise estática/dinâmica de binários e scripts maliciosos. |
| **SIFT Workstation** | Forense Digital (DFIR) | Conjunto de ferramentas da SANS voltado para resposta a incidentes, análise de sistemas de arquivos e linha do tempo forense. |

---

## 📡 3. Ferramentas de Rede e Análise

| Ferramenta | Categoria | Função Principal |
| :--- | :--- | :--- |
| **Wireshark** | Análise de Pacotes | Inspeção profunda de tráfego de rede em tempo real e análise de capturas `.pcap` / `.pcapng`. |
| **Nmap / Zenmap** | Descoberta e Escaneamento | Mapeamento de hosts, portas abertas, identificação de serviços, versões e detecção de vulnerabilidades via scripts NSE. |
| **Burp Suite** | Segurança Web | Proxy de interceptação, manipulação e automação de requisições HTTP/HTTPS para auditoria de aplicações web e APIs. |
| **Metasploit Framework** | Exploração | Plataforma modular para desenvolvimento, validação e execução de exploits, payloads e pós-exploração. |
| **Aircrack-ng** | Auditoria Wireless | Suíte de ferramentas em linha de comando para monitoramento, captura de pacotes, teste de injeção e quebra de chaves Wi-Fi. |

---

## 🔐 4. Segurança Pessoal e Operacional (OPSEC)

* **Chave de Segurança Física (YubiKey / Titan Key):** Autenticação multifator (MFA / FIDO2 / WebAuthn) resistente a phishing para proteger contas críticas, servidores e repositórios.
* **Gerenciador de Senhas (Bitwarden / KeePass):** Armazenamento criptografado e geração de credenciais únicas e fortes (evitando reutilização de senhas ou salvamento no navegador).
* **VPN Confiável:** Túnel criptografado para proteger o tráfego em redes públicas ou não confiáveis (complementar à rede privada **Tailscale**).
* **Faraday Bag:** Bolsa blindada que bloqueia sinais de radiofrequência (Wi-Fi, Bluetooth, celular, GPS e RFID), impedindo rastreamento ou acesso remoto a dispositivos.
* **Teclado Físico de Privacidade:** Hardware dedicado e confiável para mitigar riscos de *keyloggers* físicos em estações externas ou ambientes compartilhados.

---

## 📚 5. Certificações e Plataformas de Prática

### Certificações Reconhecidas
* **CompTIA Security+** — Fundamentos de segurança defensiva, redes e operações.
* **CEH (Certified Ethical Hacker)** — Conceitos e metodologias de hacking ético.
* **OSCP (OffSec PEN-200)** — Certificação prática intensiva em testes de intrusão.
* **CISSP (ISC2)** — Gestão, arquitetura e governança de segurança da informação.

### Plataformas de Laboratório
* **TryHackMe:** Trilhas guiadas de redes, Linux, defesa e pentest prático.
* **Hack The Box (HTB):** Máquinas reais, desafios de CTF e cenários corporativos.
* **PortSwigger Web Security Academy:** Laboratórios gratuitos e referência mundial em vulnerabilidades web e uso do Burp Suite.

---

> [!CAUTION]
> **Aviso Legal e Ético:** Todos os materiais, equipamentos e softwares listados neste documento devem ser utilizados **exclusivamente em ambientes próprios ou expressamente autorizados por escrito** (escopo contratual/laboratorial) e para fins legítimos de auditoria, pesquisa e defesa. O uso não autorizado contra sistemas ou redes de terceiros configura crime previsto na legislação penal de praticamente todos os países.

<img width="828" height="805" alt="image" src="https://github.com/user-attachments/assets/a54456a6-a21f-457d-adca-b199d7afb135" />
