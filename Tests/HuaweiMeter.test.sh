#!/bin/bash
# Offline fixtures. Run with bash Tests/HuaweiMeter.test.sh from the repository.
set -e
cd "$(dirname "$0")/.."
out=$(mktemp)
trap 'rm -f "$out"' EXIT

# Intercept all HTTP calls, including the first sample when sourcing the plugin.
curl() {
    case "${!#}" in
        */monitoring/traffic-statistics) echo "$live_xml" ;;
        */monitoring/month_statistics)   echo "$month_xml" ;;
        */monitoring/start_date)         echo "$plan_xml" ;;
        */webserver/SesTokInfo)          echo '<error><code>1</code></error>' ;;
        *) return 1 ;;
    esac
}
route() { return 1; }
date() { echo "$clock"; }
check() {
    if ! grep -Fq -- "$1" "$out"; then
        echo "Missing $1" >&2
        cat "$out" >&2
        exit 1
    fi
}
reject() {
    if grep -Fq -- "$1" "$out"; then
        echo "Unexpected $1" >&2
        cat "$out" >&2
        exit 1
    fi
}
refresh_month() {
    clock=$((clock+30))
    sample > "$out"
}

clock=1000
live_xml='<response><CurrentDownload>1048576</CurrentDownload><CurrentUpload>0</CurrentUpload>
<CurrentDownloadRate>125000</CurrentDownloadRate><CurrentUploadRate>0</CurrentUploadRate>
<CurrentConnectTime>3723</CurrentConnectTime><TotalDownload>1073741824</TotalDownload>
<TotalUpload>1073741824</TotalUpload><TotalConnectTime>90000</TotalConnectTime></response>'
month_xml='<response><CurrentMonthDownload>83886080</CurrentMonthDownload>
<CurrentMonthUpload>10485760</CurrentMonthUpload><CurrentDayUsed>0</CurrentDayUsed>
<CurrentDayDuration>0</CurrentDayDuration><MonthDuration>3661</MonthDuration>
<MonthLastClearTime>2025-02-05</MonthLastClearTime></response>'
plan_xml='<response><StartDay>5</StartDay><DataLimit>100MB</DataLimit>
<SetMonthData>1</SetMonthData><MonthThreshold>90</MonthThreshold></response>'

. ./HuaweiMeter.sh --once > "$out"
check '↓1.0  ↑0 Mbps  ·  1.00 MB'
check 'This connection  ·  1.00 MB  ·  01:02:03'
check 'Today  ·  0 B  ·  00:00:00'
check 'Modem month  ·  90.00 MB  ·  01:01:01'
check 'Received 80.00 MB   /   Sent 10.00 MB'
check '90.0% of 100 MB'
check '10.00 MB left  ·  90% warning reached'
check 'Last reset 2025-02-05  ·  Start day 5'
check 'Modem total  ·  2.00 GB  ·  1d 01:00:00'
check 'href=http://192.168.8.1/html/content.html#statistic'
check 'href=http://192.168.8.1/ sfimage=safari'

plan_xml=${plan_xml/100MB/90MB}
clock=1029
sample > "$out"
check '90.0% of 100 MB'
clock=1030
sample > "$out"
check 'Limit reached  ·  0 B left'
plan_xml=${plan_xml/90MB/80MB}
refresh_month
check '112.5% of 80 MB'
check '10.00 MB over limit'
reject ' MB left'
plan_xml=${plan_xml/80MB/1GB}
refresh_month
check '934.00 MB left  ·  Warning at 90%'
plan_xml=${plan_xml/1GB/1TB}
refresh_month
check 'of 1 TB'
plan_xml=${plan_xml/1TB/0GB}
refresh_month
reject '% of'
plan_xml='<response><SetMonthData>0</SetMonthData><DataLimit>10GB</DataLimit></response>'
refresh_month
reject '% of'
check 'Modem month'

# Ignore menu syntax and unsupported values, retaining valid counters.
plan_xml='<response><DataLimit>50GB | bash=bad</DataLimit><StartDay>32</StartDay></response>'
month_xml=${month_xml/2025-02-05/2025-02-05 | bash=bad}
refresh_month
reject 'bash='
reject 'Start day'
reject 'Last reset'
reject '% of'
check 'Modem month'
month_xml='<response><CurrentDayUsed>1024</CurrentDayUsed></response>'
refresh_month
check 'Today  ·  1.00 KB'
reject 'Modem month'
month_xml='<error><code>100002</code></error>'
refresh_month
reject 'Today'
reject 'Modem month'
check 'Modem total'

# Missing rates, counter resets, protected stats and recovery.
live_xml='<response><CurrentDownload>0</CurrentDownload><CurrentUpload>0</CurrentUpload></response>'
refresh_month
check '↓…  ↑… Mbps'
reject 'Modem total'
live_xml='<response><CurrentDownload>250000</CurrentDownload><CurrentUpload>0</CurrentUpload></response>'
clock=$((clock+2))
sample > "$out"
check '↓1.0  ↑0 Mbps'
live_xml='<error><code>100003</code></error>'
sample > "$out"
check 'HiLink error 100003'
check 'Open Statistics'
mac_counters() { echo '10000 20000 - - en7'; }
sample > "$out"
check 'Mac interface  ·  en7'
check 'Since fallback started  ·  0 B'
reject 'Modem month'
live_xml='<response><CurrentDownload>0</CurrentDownload><CurrentUpload>0</CurrentUpload>
<TotalDownload>0</TotalDownload><TotalUpload>0</TotalUpload></response>'
month_xml='<response><CurrentMonthDownload>1024</CurrentMonthDownload><CurrentMonthUpload>0</CurrentMonthUpload></response>'
plan_xml='<error><code>100002</code></error>'
sample > "$out"
check 'Modem month  ·  1.00 KB'
check 'Modem total  ·  1.00 KB'
reject '% of'
reject 'Mac interface'
echo 'Huawei Meter tests passed.'
