#!/bin/bash
# <swiftbar.type>streamable</swiftbar.type>
# <xbar.title>Huawei Meter</xbar.title>
# <xbar.version>1.1.0</xbar.version>
# <xbar.desc>Live speeds, connection times, data usage and monthly allowance from Huawei HiLink.</xbar.desc>
# <swiftbar.hideRunInTerminal>true</swiftbar.hideRunInTerminal>
# <swiftbar.hideLastUpdated>true</swiftbar.hideLastUpdated>

# Put this file in the SwiftBar plugins folder. Set this to the IPv4 address
# in the browser's address bar when viewing the modem, without http:// or a path.
MODEM_IP="192.168.8.1"
INTERVAL=2
# Set to 0 to show only the modem's own counters.
MAC_FALLBACK=1

# Works with the Bash and command line tools shipped with macOS.
export PATH=/usr/bin:/bin:/usr/sbin:/sbin LC_ALL=C
if ! awk -v ip="$MODEM_IP" 'BEGIN {
    if (split(ip, a, /[.]/) != 4) exit 1
    for (i=1; i<=4; ++i)
        if (a[i] !~ /^(0|[1-9][0-9]?[0-9]?)$/ || a[i]+0>255) exit 1
    exit !(a[1]==10 || (a[1]==192 && a[2]==168) ||
           (a[1]==172 && a[2]>=16 && a[2]<=31))
}'; then
    printf 'Huawei · IP\n---\nSet MODEM_IP to your modem’s private IPv4 address.\n'
    exit 0
fi
base="http://$MODEM_IP"
cookie="" token="" next_session=0 next_month=0 monthly=""
previous="" since="" last_source="" last_time=0

# Use only local GET requests. No redirects, saved credentials, cookie files
# or shell evaluation of device data. Keep guest session values out of argv.
hilink_get() {
    {
        if [ -n "$cookie" ]; then printf 'Cookie: %s\n' "$cookie"; fi
        if [ -n "$token" ]; then printf '__RequestVerificationToken: %s\n' "$token"; fi
    } | curl -q -s --noproxy '*' --connect-timeout 1 --max-time 2 \
        --max-filesize 65536 -H @- "$base/api/$1"
}

guest_session() {
    cookie="" token=""
    local guest
    guest=$(hilink_get webserver/SesTokInfo) || return
    # Only the guest session created for this plugin is used.
    read -r cookie token < <(printf '%s\n' "$guest" | awk -v RS='<' -F'>' '
        $1=="SesInfo" && $2 ~ /^SessionID=[a-zA-Z0-9+\/_.=-]+$/ { c=$2 }
        $1=="TokInfo" && $2 ~ /^[a-zA-Z0-9+\/_.=-]+$/ { t=$2 }
        END { if (c!="") print c,t }')
}

# Return the four live readings first, followed by named optional fields.
# Only known keys and validated numbers, dates and limits may reach SwiftBar.
counters() {
    printf '%s\n' "$1" | awk -v kind="$2" -v RS='<' -F'>' '
        function get(k) { return (k in v) ? v[k] : "-" }
        $1=="response" { ok=1 }
        $1=="error" { bad=1 }
        {
            gsub(/^[[:space:]]+|[[:space:]]+$/, "", $2)
            if ($1=="MonthLastClearTime") {
                if ($2 ~ /^[1-9][0-9][0-9][0-9]-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$/) v[$1]=$2
            } else if ($1=="DataLimit") {
                if ($2 ~ /^[0-9]+([.][0-9]+)?(MB|GB|TB)$/ && length($2)<=12) v[$1]=$2
            } else if ($2 ~ /^[0-9]+$/ && length($2)<=18) v[$1]=$2
        }
        END {
            if (bad) { if (kind=="live") print "error",get("code"); exit }
            if (!ok) exit
            if (kind=="live") {
                if (!("CurrentDownload" in v && "CurrentUpload" in v)) exit
                printf "%s %s %s %s", v["CurrentDownload"],v["CurrentUpload"],get("CurrentDownloadRate"),get("CurrentUploadRate")
                fields="CurrentConnectTime TotalDownload TotalUpload TotalConnectTime"
            } else if (kind=="month") {
                fields="CurrentMonthDownload CurrentMonthUpload MonthDuration MonthLastClearTime CurrentDayUsed CurrentDayDuration"
            } else if (kind=="plan") {
                fields="SetMonthData DataLimit MonthThreshold StartDay"
            }
            n=split(fields,keys," ")
            for (i=1; i<=n; i++) {
                k=keys[i]
                if (k in v) printf " %s=%s", k,v[k]
            }
        }'
}

# If the modem protects its counters, use only the Mac interface whose DHCP
# router is the configured modem. Do not silently count the default interface.
mac_counters() {
    local dev
    dev=$(route -n get "$MODEM_IP" 2>/dev/null | awk '$1=="interface:" {print $2; exit}')
    [[ "$dev" =~ ^en[0-9]+$ ]] || return 1
    [ "$(ipconfig getoption "$dev" router 2>/dev/null)" = "$MODEM_IP" ] || return 1
    netstat -ibn -I "$dev" 2>/dev/null | awk -v dev="$dev" '
        $1=="Name" { for (i=1; i<=NF; i++) { if ($i=="Ibytes") rx=i; if ($i=="Obytes") tx=i } }
        $1==dev && $3 ~ /^<Link#/ && rx && tx && $rx ~ /^[0-9]+$/ && $tx ~ /^[0-9]+$/ {
            print $rx,$tx,"-","-",dev; exit
        }'
}

show_counters() {
    local stats="$1" source="$2" month="$3" down up rd ru rest pd pu bd bu
    read -r down up rd ru rest <<< "$stats"
    read -r pd pu <<< "$previous"
    if [ "$last_source" != "$source" ] || [ -z "$pd" ] ||
       (( 10#$down < 10#$pd || 10#$up < 10#$pu || now <= last_time )); then
        pd=$down pu=$up since="$down $up" last_time=$now
    fi
    read -r bd bu <<< "$since"
    menu=$(awk -v d="$down" -v u="$up" -v rd="$rd" -v ru="$ru" -v src="$source" \
        -v dt="$((now-last_time))" -v pd="$pd" -v pu="$pu" -v bd="$bd" -v bu="$bu" \
        -v details="$rest $month" 'BEGIN {
            mac=(src!="HiLink")
            n=split(details,items," ")
            for (i=1; i<=n; ++i)
                if (split(items[i],pair,"=")==2) v[pair[1]]=pair[2]
            if (dt>0 && dt<=15) {
                if (rd=="-") rd=(d-pd)/dt
                if (ru=="-") ru=(u-pu)/dt
            }
            if (mac) { d-=bd; u-=bu }
            # HiLink rates are bytes per second. The title shows decimal Mbps.
            scope=mac ? "Mac interface since fallback started" : "Modem session"
            printf "%s↓%s  ↑%s Mbps  ·  %s | dropdown=false tooltip=\"%s · Download / upload · Combined usage\"\n", (mac ? "Mac  " : ""), speed(rd),speed(ru),size(d+u),scope
            print "---"
            print (mac ? "Mac interface  ·  " src : "Huawei  ·  HiLink"),"| size=13"
            print "Download    " speed(rd) " Mbps | sfimage=arrow.down"
            print "Upload         " speed(ru) " Mbps | sfimage=arrow.up"
            print "---"
            print (mac ? "Since fallback started" : "This connection") "  ·  " size(d+u) duration("CurrentConnectTime")
            breakdown(d,u)
            if (mac) {
                print "The modem did not return traffic counters. | size=12"
                print "This total includes local network traffic. | size=12"
                exit
            }
            if ("CurrentDayUsed" in v)
                print "Today  ·  " size(v["CurrentDayUsed"]) duration("CurrentDayDuration")
            if ("CurrentMonthDownload" in v && "CurrentMonthUpload" in v) {
                monthUsed=v["CurrentMonthDownload"]+v["CurrentMonthUpload"]
                print "---"
                print "Modem month  ·  " size(monthUsed) duration("MonthDuration")
                breakdown(v["CurrentMonthDownload"],v["CurrentMonthUpload"])
                allowance(monthUsed)
                reset=("MonthLastClearTime" in v) ? "Last reset " v["MonthLastClearTime"] : ""
                if (v["StartDay"]>=1 && v["StartDay"]<=31)
                    reset=reset (reset!="" ? "  ·  " : "") "Start day " (v["StartDay"]+0)
                if (reset!="") print reset " | size=12"
            }
            if ("TotalDownload" in v && "TotalUpload" in v) {
                total=v["TotalDownload"]+v["TotalUpload"]
                # The Huawei dashboard floors the historical total at monthly usage.
                print "---"
                print "Modem total  ·  " size(total<monthUsed ? monthUsed : total) duration("TotalConnectTime")
                if (total>=monthUsed) breakdown(v["TotalDownload"],v["TotalUpload"])
            }
        }
        function breakdown(rx,tx) {
            print "Received " size(rx) "   /   Sent " size(tx) " | size=12"
        }
        function duration(key,   s,days) {
            if (!(key in v)) return ""
            s=v[key]+0
            days=int(s/86400)
            return "  ·  " (days ? days "d " : "") sprintf("%02d:%02d:%02d",int(s/3600)%24,int(s/60)%60,s%60)
        }
        function allowance(used,   raw,unit,limit,pct,threshold,bar,j,status,style) {
            if ("SetMonthData" in v && v["SetMonthData"]!=1) return
            raw=v["DataLimit"]
            if (raw=="") return
            unit=substr(raw,length(raw)-1)
            limit=(raw+0)*1024^(unit=="TB" ? 4 : (unit=="GB" ? 3 : 2))
            if (limit<=0) return
            pct=100*used/limit
            for (j=1; j<=10; ++j) bar=bar (pct>=10*j ? "█" : "░")
            printf "%s  %.1f%% of %s %s | font=Menlo size=12\n",bar,pct,raw+0,unit
            threshold=v["MonthThreshold"]+0
            if (used>limit) status=size(used-limit) " over limit"
            else if (used==limit) status="Limit reached  ·  0 B left"
            else {
                status=size(limit-used) " left"
                if (threshold>0 && threshold<=100)
                    status=status "  ·  " (pct>=threshold ? threshold "% warning reached" : "Warning at " threshold "%")
            }
            if (used>=limit) style=" sfimage=exclamationmark.triangle.fill color=#B42318,#FF928A"
            else if (threshold>0 && pct>=threshold) style=" sfimage=exclamationmark.triangle color=#995000,#FFCA72"
            print status " | size=13" style
        }
        function speed(b,   n) {
            if (b=="-") return "…"
            n=b*8/1000000
            return n==0 ? "0" : (n<0.1 ? "<0.1" : sprintf(n<100 ? "%.1f" : "%.0f",n))
        }
        # Match the 1024-byte units used by the HiLink Statistics page.
        function size(b) {
            if (b<1024) return sprintf("%.0f B",b)
            if (b<1024^2) return sprintf("%.2f KB",b/1024)
            if (b<1024^3) return sprintf("%.2f MB",b/1024^2)
            if (b<1024^4) return sprintf("%.2f GB",b/1024^3)
            return sprintf("%.2f TB",b/1024^4)
        }')
    previous="$down $up" last_source=$source last_time=$now
}

sample() {
    local now xml stats extra fallback message
    now=$(date +%s)
    xml=$(hilink_get monitoring/traffic-statistics) || xml=""
    stats=$(counters "$xml" live)
    if [[ "$stats" == error* && "$now" -ge "$next_session" ]]; then
        next_session=$((now+60))
        if guest_session && [ -n "$cookie" ]; then
            xml=$(hilink_get monitoring/traffic-statistics) || xml=""
            stats=$(counters "$xml" live)
        fi
    fi
    if [[ "$stats" == [0-9]* ]]; then
        if (( now >= next_month )) || [ "$last_source" != HiLink ]; then
            extra=$(hilink_get monitoring/month_statistics) || extra=""
            monthly=$(counters "$extra" month)
            if [[ "$monthly" == *" CurrentMonthDownload="* && "$monthly" == *" CurrentMonthUpload="* ]]; then
                extra=$(hilink_get monitoring/start_date) || extra=""
                monthly+=$(counters "$extra" plan)
            fi
            next_month=$((now+30))
        fi
        show_counters "$stats" HiLink "$monthly"
    else
        message="Check the USB connection and modem address."
        if [ -n "$xml" ]; then
            message="No traffic counters. Check the address and login requirements."
            if [[ "$stats" == error\ [0-9]* ]]; then
                message="HiLink $stats. Statistics may require a login."
            fi
            if [ "$MAC_FALLBACK" = 1 ]; then fallback=$(mac_counters) || fallback=""; fi
        else
            cookie="" token="" next_session=0
        fi
        if [ -n "$fallback" ]; then
            show_counters "$fallback" "${fallback##* }" ""
        else
            last_source=""
            printf -v menu 'Huawei · —\n---\n%s' "$message"
        fi
    fi
    printf '%s%s\n---\n%s\n%s\n' "$separator" "$menu" \
        "Open Statistics | href=$base/html/content.html#statistic sfimage=chart.bar" \
        "Open modem  ·  $MODEM_IP | href=$base/ sfimage=safari"
}

# SwiftBar uses a leading separator for each new menu. A manual Terminal
# invocation prints just one reading for easy troubleshooting.
separator=""
if [ "${SWIFTBAR:-}" != 1 ] || [ "${1:-}" = --once ]; then
    sample
else
    while :; do
        sample || break
        separator=$'~~~\n'
        sleep "$INTERVAL"
    done
fi
