#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-only
# DStatus adapter for TragicLife/RegionRestrictionCheck, modified 2026-12-12.
set -eu
if [[ $# == 0 ]]; then set -- globe ai; fi
groups=()
checks=()
sites=()
for target in "$@"; do
 case "$target" in
  globe) groups+=(Global); checks+=(Viu.com); sites+=(WeTV=wetv.vip);;
  na) groups+=(NA); checks+=(SonyLiv Viaplay); sites+=(AMC+=www.amcplus.com DirecTV_Stream=stream.directv.com TLC_GO=go.tlc.com);;
  eu) groups+=(EU); checks+=(HBOMax SonyLiv KOCOWA); sites+=(TNT_Sports=www.tntsports.co.uk NLZIET=www.nlziet.nl);;
  jp) groups+=(JP); checks+=(); sites+=(Watcha=watcha.com);;
  kr) groups+=(KR); checks+=(SpotvNow); sites+=(Watcha=watcha.com);;
  tw) groups+=(TW); checks+=(4GTV); sites+=();;
  hk) groups+=(HK); checks+=(SonyLiv); sites+=();;
  sea) groups+=(Asia); checks+=(TrueID); sites+=();;
  ai) groups+=(AI); checks+=(); sites+=(Quora_Poe=poe.com Perplexity_AI=www.perplexity.ai Mistral_AI=chat.mistral.ai ByteDance_Coze=www.coze.com DeepSeek=chat.deepseek.com Moonshot_Kimi=www.kimi.com Dola_AI=www.dola.com);;
  *) echo "Unsupported group" >&2; exit 2;;
 esac
done
export ATLAS_GROUPS="${groups[*]}" ATLAS_CHECKS="${checks[*]}" ATLAS_SITES="${sites[*]}"

umask 077
for x in bash curl jq sha256sum; do command -v "$x" >/dev/null || { echo "missing $x"; exit 1; }; done
d=$(mktemp -d)
trap 'rm -f "$d/check.sh" "$d/core" "$d/bahamut_cookie.txt"; rmdir "$d" 2>/dev/null || true' EXIT
cd "$d"
curl -q --proto "=https" -fsSL --retry 2 --max-time 30 https://raw.githubusercontent.com/TragicLife/RegionRestrictionCheck/f0a9fe25835f368dda3d5b5cbf42376b7af041e7/check.sh -o check.sh
echo '7db994d5a13bb4568a0b503b00bef47117aff93d6bd871c4da5da8b20d1da708  check.sh' | sha256sum -c - >/dev/null
# Normalize failure labels before upstream's per-group output filter.
sed -e '/^function Start()/,$d' \
    -e '/^function MediaUnlockTest_SlingTV()/,/^}/s/Rakuten TV JP:/Sling TV:/g' \
    -e '/^function MediaUnlockTest_EPIX()/,/^}/s/Epix:/MGM+:/g' \
    -e '/^function MediaUnlockTest_YouTube_CDN()/,/^}/s/YouTube Region:/YouTube CDN:/g' check.sh >core
if [[ ${ATLAS_SMALL:-0} == 1 ]]; then
awk '{print} /^[[:space:]]*run_check .*&[[:space:]]*$/ { if (++n%3==0) print "    wait" } /^    \)/ {n=0}' core >limited
mv limited core
fi
TERM=dumb bash -c '
source ./core -E >/dev/null 2>&1
ok=0
for f in 4 6; do
 if [[ $f = 4 ]]; then ip=$local_ipv4; else ip=$local_ipv6; fi
 if [[ -z "$ip" ]]; then
  curl -q "-$f" -sS --connect-timeout 4 --max-time 8 -o /dev/null https://www.google.com/generate_204 2>/dev/null || continue
 fi
 echo "RRCv1 IPv$f"
 for group in $ATLAS_GROUPS; do
   "$group"_UnlockTest "$f" 2>/dev/null | sed -E "s/$(printf "\\033")\\[[0-9;]*m//g" | tr -s "[:blank:]" " " | grep -E "^[[:space:]]*[^*=]+:" | grep -Ev "([0-9]{1,3}\\.){3}[0-9]+|::|([a-fA-F0-9]{1,4}:){3}"
 done

 for check in $ATLAS_CHECKS; do
   run_check "MediaUnlockTest_$check" "$f" 2>/dev/null | sed -E "s/$(printf "\\033")\\[[0-9;]*m//g" | tr -s "[:blank:]" " " | grep -E "^[[:space:]]*[^*=]+:" | grep -Ev "([0-9]{1,3}\\.){3}[0-9]+|::|([a-fA-F0-9]{1,4}:){3}"
 done
 webcheck(){
  local code
  code=$(curl -q "-$f" -sL --proto "=https" --max-redirs 4 --connect-timeout 4 --max-time 9 -A "$UA_Browser" -o /dev/null -w "%{http_code}" "https://${1#*=}/") || code=000
  printf "%s: HTTP %s\\n" "${1%%=*}" "$code"
 }
 n=0
 for site in $ATLAS_SITES; do
   webcheck "$site" &
   ((++n%3)) || wait
 done
 wait
 echo "END IPv$f"
 ok=1
done
exit $((1-ok))
'