#!/bin/sh
# Usage: ./test.sh [image]   (default: capacitance:1.0)

IMAGE="${1:-capacitance:1.0}"
FAILED=0

# check "<args>" "<text that must appear in the output>"
check() {
  out=$(docker run --rm "$IMAGE" $1 2>/dev/null)
  if echo "$out" | grep -qF -- "$2"; then
    echo "PASS: $1 -> found '$2'"
  else
    echo "FAIL: $1 -> expected '$2' in output:"
    echo "$out"
    FAILED=1
  fi
}

# check_fails "<args>"   the program must exit with an error
check_fails() {
  if docker run --rm "$IMAGE" $1 >/dev/null 2>&1; then
    echo "FAIL: '$1' should have failed but succeeded"
    FAILED=1
  else
    echo "PASS: '$1' failed as expected"
  fi
}

# R = 1000 ohms, C = 100 uF, V = 9 V, so tau = 0.1 s
check "1000 100 9" "Time constant = 0.1 s"
check "1000 100 9" "Fully charged after about 0.5 s"
check "1000 100 9" "Max charge = 0.0009 C"
check "1000 100 9" "Starting current = 0.009 A"

# Custom times
check "1000 100 9 0.05 0.3" "t = 0.05 s"
check "1000 100 9 0.05 0.3" "Capacitor voltage: 3.5412 V"
check "1000 100 9 0.05 0.3" "Current: 0.005459 A"
check "1000 100 9 0.05 0.3" "Charge: 0.000354122 C"
check "1000 100 9 0.05 0.3" "t = 0.3 s"
check "1000 100 9 0.05 0.3" "Capacitor voltage: 8.5519 V"

# Invalid input must be rejected
check_fails "0 100 9"          # R must be positive
check_fails "1000 -5 9"        # C must be positive
check_fails "abc 100 9"        # not a number, so R becomes 0
check_fails "1000 100"         # too few arguments

if [ "$FAILED" -eq 0 ]; then
  echo "All tests passed"
else
  echo "Some tests failed"
fi

exit $FAILED
