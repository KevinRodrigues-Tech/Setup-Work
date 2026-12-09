cat << 'EOF' > ~/.exegol/my-resources/yara/index.yar
include "scripts_suspicious.yar"
include "webshells.yar"
include "office_docs.yar"
include "binaries_triage.yar"
EOF
