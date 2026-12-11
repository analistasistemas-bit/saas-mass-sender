# Vigia do wa-bridge

Reinicia o `mass-sender-wa-bridge-1` quando o WhatsApp fica sem conexão por 3 checagens seguidas (a cada 2 min).
Limite de 3 reinícios em 24h, 20 min entre eles. Com QR pendente ou container parado, não faz nada.

Já instalado no servidor. O deploy **não** instala estes arquivos.

| Arquivo | Destino |
| --- | --- |
| `wa-bridge-watchdog.sh` | `/usr/local/sbin/` (modo 755) |
| `wa-bridge-watchdog.service` | `/etc/systemd/system/` |
| `wa-bridge-watchdog.timer` | `/etc/systemd/system/` |

Ativar: `systemctl daemon-reload && systemctl enable --now wa-bridge-watchdog.timer`

Log: `/var/log/wa-bridge-watchdog.log`
