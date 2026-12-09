cat << 'EOF' > ~/.exegol/my-resources/yara/webshells.yar
rule Generic_PHP_Webshell
{
    meta:
        description = "Detecta funcoes de execucao remota associadas a entrada HTTP em PHP"
        category = "Web Forensics"
    strings:
        $php = "<?php" nocase
        $e1 = "eval($_POST" nocase
        $e2 = "eval($_GET" nocase
        $e3 = "eval($_REQUEST" nocase
        $e4 = "system($_" nocase
        $e5 = "passthru($_" nocase
        $e6 = "shell_exec($_" nocase
        $e7 = "assert($_" nocase
        $b64 = "eval(base64_decode(" nocase
    condition:
        $php and any of ($e*, $b64)
}
EOF
