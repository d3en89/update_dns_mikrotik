# ===========================================================
# META ROUTES GENERATOR
# RouterOS 7.20+
# ===========================================================

# ---------- НАСТРОЙКИ ----------
:local TargetList "META_IPS"
:local RouteGateway "192.168.254.3"
:local RouteComment "Meta"
:local SearchDNS true       # true - собирать IP из DNS-кеша, false - не собирать
:local AddRoutes true       # true - создавать маршруты, false - не создавать

# ---------- СПИСОК ДОМЕНОВ ----------
:local domains {
    "meta.com";
    "meta.com.sh";
    "workplace.com";
    "facebook.com";
    "facebook.net";
    "fb.com";
    "fb.me";
    "instagram.com";
    "threads.net";
    "whatsapp.com";
    "whatsapp.net";
    "wa.me";
    "oculus.com";
    "oculusvr.com";
    "quest.com";
    "fbcdn.net";
    "fbcdn.com";
    "fbsbx.com";
    "cdninstagram.com";
    "atdmt.com";
    "facebookmail.com"
}

# ===========================================================
# ЭТАП 1. DNS -> Address List (только если SearchDNS = true)
# ===========================================================
:if ($SearchDNS = true) do={
    :log info "META: начат сбор IP из DNS-кеша"
    :local addedCount 0
    
    :foreach domain in=$domains do={
        :foreach id in=[/ip dns cache find where name~$domain] do={
            :if ([/ip dns cache get $id type] = "A") do={
                :local ip [/ip dns cache get $id data]
                
                # Проверяем, что IP уже есть в списке
                :if ([:len [/ip firewall address-list find list=$TargetList address=$ip]] = 0) do={
                    /ip firewall address-list add list=$TargetList address=$ip timeout=7d comment=("DNS: " . $domain)
                    :set addedCount ($addedCount + 1)
                }
            }
        }
    }
    :log info ("META: добавлено/обновлено IP в address-list = " . $addedCount)
}

# ===========================================================
# ЭТАП 2. Address List -> Routes (только если AddRoutes = true)
# ===========================================================
:if ($AddRoutes = true) do={
    :log info "META: начато создание маршрутов"
    :local addedRoutes 0
    :local skippedRoutes 0
    
    :foreach id in=[/ip firewall address-list find where list=$TargetList] do={
        :local ip [/ip firewall address-list get $id address]
        :local dst ($ip . "/32")
        
        # Проверяем, существует ли уже маршрут к этому IP
        :local existingRoutes [/ip route find where dst-address=$dst]
        
        :if ([:len $existingRoutes] = 0) do={
            # Если маршрута нет — создаём
            /ip route add dst-address=$dst gateway=$RouteGateway routing-table=main comment=$RouteComment
            :set addedRoutes ($addedRoutes + 1)
        } else={
            :set skippedRoutes ($skippedRoutes + 1)
        }
    }
    :log info ("META: добавлено маршрутов = " . $addedRoutes . ", пропущено (уже существуют) = " . $skippedRoutes)
}

:log info "META: скрипт завершён"