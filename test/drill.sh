#!/usr/bin/env bash
# Diễn tập phát hiện sự cố (THA-12184): máy chủ lỗi giả 127.0.0.1 trả 530 cho /api/health, probe THẬT (mac-probe.sh → probe.sh)
# ghi vào <org>/agents/engineering/work/uptime-mac/drill/YYYY-MM.csv mỗi 5 phút. tools/uptime_watch.py của org đọc thư mục này và
# mở issue «[UPTIME][DIỄN TẬP]» (không báo CEO/BOD). Không đụng production, không ghi vào CSV thật.
# Dùng: test/drill.sh [số_phút_tối_đa=90]; dừng sớm: touch <drill>/.stop. T0 = mẫu lỗi đầu ghi ở <drill>/T0.
set -u
DIR="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${UPTIME_ORG_MAC_DIR:-/Users/thuanho/projects/thanmoi/thanmoi-org/agents/engineering/work/uptime-mac}/drill"
PORT="${DRILL_PORT:-39530}"
MAX="${1:-90}"
mkdir -p "$OUT"; rm -f "$OUT/.stop" "$OUT/.last-deep" "$OUT/T0"
python3 - "$PORT" <<'PY' &
import sys, http.server
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(530); self.send_header("content-type", "text/html"); self.end_headers()
        self.wfile.write(b"<title>Cloudflare Tunnel error</title>Error 1033 (drill)")
    def log_message(self, *a): pass
http.server.HTTPServer(("127.0.0.1", int(sys.argv[1])), H).serve_forever()
PY
srv=$!; trap 'kill $srv 2>/dev/null' EXIT
sleep 1
end=$(( $(date +%s) + MAX * 60 ))
while [ "$(date +%s)" -lt "$end" ] && [ ! -e "$OUT/.stop" ]; do
  UPTIME_OUT="$OUT" PROBE_APP_BASE="http://127.0.0.1:$PORT" "$DIR/mac-probe.sh"
  [ -e "$OUT/T0" ] || date -u +%Y-%m-%dT%H:%M:%SZ > "$OUT/T0"
  sleep 300
done
