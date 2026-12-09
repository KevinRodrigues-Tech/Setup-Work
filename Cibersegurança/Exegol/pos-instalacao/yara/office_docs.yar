cat << 'EOF' > ~/.exegol/my-resources/yara/office_docs.yar
rule Suspicious_Office_Macro_Dropper
{
    meta:
        description = "Detecta macros VBA com execucao automatica e chamadas de shell/rede"
        category = "Phishing / Malware Triage"
    strings:
        $auto1 = "AutoOpen" nocase
        $auto2 = "Document_Open" nocase
        $auto3 = "Workbook_Open" nocase
        $exec1 = "WScript.Shell" nocase
        $exec2 = "Shell.Application" nocase
        $exec3 = "cmd.exe" nocase
        $exec4 = "powershell" nocase
        $exec5 = "URLDownloadToFile" nocase
    condition:
        any of ($auto*) and any of ($exec*)
}
EOF
