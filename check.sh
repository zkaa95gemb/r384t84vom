#!/usr/bin/env bash
# Exit 1 (=> GitHub emails the owner) if any site is down, keyword missing, or SSL < 14 days. Slow = warning only.
SITES="vistars.ai vistarsagency.com test-down.invalid"
KEYWORD="vistars"
fail=0
for host in $SITES; do
  ok=0; reason=""
  for try in 1 2; do
    out=$(curl -sS -L --max-time 20 -o body.html -w "%{http_code} %{time_total}" "https://$host" 2>&1); rc=$?
    code=${out%% *}; sec=${out##* }
    if [ $rc -ne 0 ]; then reason="curl error: $out"
    elif [[ ! $code =~ ^2 ]]; then reason="HTTP $code"
    elif ! grep -qi "$KEYWORD" body.html; then reason="keyword missing"
    else ok=1; break; fi
    [ $try -eq 1 ] && sleep 60
  done
  if [ $ok -eq 0 ]; then echo "::error::$host DOWN: $reason"; fail=1; continue; fi
  end=$(echo | openssl s_client -servername "$host" -connect "$host:443" 2>/dev/null | openssl x509 -noout -enddate | cut -d= -f2)
  days=$(( ( $(date -d "$end" +%s) - $(date +%s) ) / 86400 ))
  echo "$host OK HTTP $code ${sec}s, SSL expires in $days days"
  [ "$days" -lt 14 ] && { echo "::error::$host SSL expires in $days days"; fail=1; }
  awk "BEGIN{exit !($sec>8)}" && echo "::warning::$host slow: ${sec}s"
done
exit $fail

