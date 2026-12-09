cat << 'EOF' > ~/.exegol/my-resources/yara/binaries_triage.yar
rule PE_Process_Injection_APIs
{
    meta:
        description = "Detecta combinacao de APIs do Windows usadas em process injection"
        category = "Malware Triage"
    strings:
        $mz = { 4D 5A }
        $a1 = "VirtualAlloc"
        $a2 = "VirtualAllocEx"
        $a3 = "WriteProcessMemory"
        $a4 = "CreateRemoteThread"
        $a5 = "NtUnmapViewOfSection"
        $a6 = "QueueUserAPC"
    condition:
        $mz at 0 and 3 of ($a*)
}

rule Packed_UPX_Binary
{
    meta:
        description = "Detecta secoes padrao de binarios empacotados com UPX"
        category = "Malware Triage"
    strings:
        $upx1 = "UPX0"
        $upx2 = "UPX1"
        $upx3 = "UPX!"
    condition:
        2 of them
}
EOF
