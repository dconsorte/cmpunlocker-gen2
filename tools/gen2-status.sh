#!/bin/bash
# Read-only: PCIe link speed, memory, link errors and the driver's Gen2 log for each CMP 170HX.
set -u

if [[ -e /sys/module/nvidia/parameters/cmp_gen2_window ]]; then
    echo "Window retrain driver loaded (cmp_gen2_window=$(cat /sys/module/nvidia/parameters/cmp_gen2_window))"
else
    echo "Window retrain driver NOT loaded"
fi

smi="$(nvidia-smi --query-gpu=pci.bus_id,memory.total --format=csv,noheader 2>/dev/null)"
found=0; gen2=0; listed=0
for d in /sys/bus/pci/devices/*; do
    [[ "$(cat "$d/vendor")" == 0x10de ]] || continue
    case "$(cat "$d/device")" in 0x20c2|0x2082) ;; *) continue ;; esac
    found=$((found + 1)); bdf="${d##*/}"
    speed="$(cat "$d/current_link_speed" 2>/dev/null)"
    width="$(cat "$d/current_link_width" 2>/dev/null)"
    case "$speed" in 5.0*|8.0*|16.0*) gen2=$((gen2 + 1)) ;; esac
    mem="$(grep -i "${bdf}" <<<"$smi" | cut -d, -f2)"
    [[ -n "$mem" ]] && listed=$((listed + 1))
    cor="$(awk '/TOTAL_ERR_COR/{print $2}' "$d/aer_dev_correctable" 2>/dev/null)"
    unc="$(cat "$d/aer_dev_fatal" "$d/aer_dev_nonfatal" 2>/dev/null | awk '/TOTAL_ERR_/{s+=$2} END{print s+0}')"
    echo "$bdf: $speed x$width, memory:${mem:- missing from nvidia-smi}, link errors: ${cor:-?} corrected / ${unc:-?} uncorrected"
done

echo; echo "Driver Gen2 log this boot:"
{ journalctl -k -b 0 --no-pager -o short-monotonic 2>/dev/null || dmesg 2>/dev/null; } | grep "CMP Gen2:" | sed 's/^\(\[[^]]*\]\) [^ ]* kernel: /\1 /'
echo
echo "RESULT: $listed of $found CMP cards usable, $gen2 of $found at Gen2 or faster."
