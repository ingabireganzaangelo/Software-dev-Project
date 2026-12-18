#!/bin/sh
# Usage: sh test-web.sh   (server.py must already be running)

URL="http://localhost:8000"
FAILED=0

# check "<name>" "<path>" "<text that must appear in the reply>"
check() {
  reply=$(curl -s "$URL$2")
  if echo "$reply" | grep -qF -- "$3"; then
    echo "PASS: $1"
  else
    echo "FAIL: $1 -> got '$reply', expected it to contain '$3'"
    FAILED=1
  fi
}

check "home page loads" "/" "RC Charge Calculator"

check "normal calculation" "/calculate?r=1000&c=100&v=9" "Time constant = 0.1 s"
check "max charge" "/calculate?r=1000&c=100&v=9" "Max charge = 0.0009 C"
check "custom times" "/calculate?r=1000&c=100&v=9&times=0.05+0.3" "Capacitor voltage: 3.5412 V"

# Invalid input is rejected with "ok": false
check "text in R is rejected" "/calculate?r=abc&c=100&v=9" "\"ok\": false"
check "zero R is rejected" "/calculate?r=0&c=100&v=9" "must be positive"
check "negative time is rejected" "/calculate?r=1000&c=100&v=9&times=-1" "\"ok\": false"

if [ "$FAILED" -eq 0 ]; then
  echo "All website tests passed"
else
  echo "Some website tests failed"
fi

exit $FAILED
