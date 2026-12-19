#!/usr/bin/env bash
# Prints one JSON line of system stats every 2s. Uses bash builtins so it barely costs anything.
gb=$(echo /sys/class/drm/card*/device/gpu_busy_percent); gb=${gb%% *}
ct=; gt=
for h in /sys/class/hwmon/hwmon*; do
  read -r n < "$h/name"
  case $n in k10temp|coretemp|zenpower) ct=$h/temp1_input ;; amdgpu) gt=$h/temp1_input ;; esac
done
pt=0; pi=0; tick=0; du=0; ds=1; prx=0; ptx=0
while :; do
  read -r _ u n s i w q sq st _ < /proc/stat
  t=$((u+n+s+i+w+q+sq+st)); id=$((i+w))
  dt=$((t-pt)); cpu=0; ((dt > 0)) && cpu=$(( 100*(dt-(id-pi))/dt )); pt=$t; pi=$id
  while read -r k v _; do case $k in MemTotal:) mt=$v ;; MemAvailable:) ma=$v; break ;; esac; done < /proc/meminfo
  c=0; g=0; gp=0
  [[ -n $ct ]] && read -r c < "$ct"
  [[ -n $gt ]] && read -r g < "$gt"
  [[ -r $gb ]] && read -r gp < "$gb"
  # network: bytes a second, every interface but loopback
  rx=0; tx=0
  while read -r ifc r _ _ _ _ _ _ _ x _; do
    case $ifc in lo:|Inter-*|face*) ;; *) rx=$((rx+r)); tx=$((tx+x)) ;; esac
  done < /proc/net/dev
  ((prx)) && drx=$(( (rx-prx)/2 )) || drx=0; ((ptx)) && dtx=$(( (tx-ptx)/2 )) || dtx=0; prx=$rx; ptx=$tx
  read -r up _ < /proc/uptime
  if (( tick % 30 == 0 )); then { read -r; read -r du ds; } < <(df --output=used,size -k /); fi
  tick=$((tick+1))
  printf '{"cpu":%d,"cpuTemp":%d,"gpu":%d,"gpuTemp":%d,"memUsed":%d,"memTotal":%d,"diskUsed":%d,"diskTotal":%d,"up":%d,"rx":%d,"tx":%d}\n' \
    "$cpu" $((c/1000)) "$gp" $((g/1000)) $((mt-ma)) "$mt" "$du" "$ds" "${up%.*}" "$drx" "$dtx"
  sleep 2
done
