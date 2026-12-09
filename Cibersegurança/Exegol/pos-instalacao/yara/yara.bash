cat << 'EOF' > ~/.exegol/my-resources/yara/scripts_suspicious.yar
rule Suspicious_PowerShell_Execution
{
    meta:
        description = "Detecta flags de ofuscacao e download em PowerShell"
        category = "DFIR / Triage"
    strings:
        $ps = "powershell" nocase
        $enc1 = "-enc" nocase
        $enc2 = "-encodedcommand" nocase
        $iex1 = "Invoke-Expression" nocase
        $iex2 = "IEX(" nocase
        $dl1 = "DownloadString" nocase
        $dl2 = "Net.WebClient" nocase
        $b64 = "FromBase64String" nocase
    condition:
        $ps and (any of ($enc*) or any of ($iex*) or any of ($dl*) or $b64)
}

rule Suspicious_Linux_Reverse_Shell
{
    meta:
        description = "Detecta comandos tipicos de reverse shell em scripts ou logs"
        category = "DFIR / Triage"
    strings:
        $s1 = "/dev/tcp/"
        $s2 = "bash -i >&"
        $s3 = "nc -e /bin/"
        $s4 = "pty.spawn(\"/bin/"
        $s5 = "mkfifo /tmp/"
    condition:
        any of them
}
EOF
