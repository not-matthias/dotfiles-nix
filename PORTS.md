5173 = kaneo
4310 = self-bot (loopback; https://self-bot.pcnm.duckdns.org via Caddy)
8083 = calibre-web
3456 = vikunja
11439 = wordpress
11438 = vaultwarden
11437 = librechat
11436 = postiz
11435 = open-webui
11434 = ollama
11432 = paperless
11431 = twenty
11430 = gitea
11429 = adguard home (disabled)
11428 = scrutiny (desktop and pc; PC: https://scrutiny.pcnm.duckdns.org)
11427 = netdata
11424 = ntopng
11000 = nitter
10999 = redlib
3002 = logto admin
3001 = logto
3020 = taskwarrior-web
9091 = authelia
8123 = home-assistant
24→5006 = actual-budget
18789 = openclaw gateway
7676 = homepage-dashboard (desktop and pc; PC: https://home.pcnm.duckdns.org)

https://jellyfin.org/docs/general/networking/
8096 = jellyfin http
8920 = jellyfin https

docker-compose ports:
9078 = multi-scrobbler
3000 = dawarich
2283 = immich
8001 = archivebox
8002 = solidtime
8003 = ziit
8004 = wakapi
8888 = Hindsight API (PC loopback; https://hindsight.pcnm.duckdns.org via tailnet-only Caddy)
8889 = Hindsight decision model (PC loopback; local ROCm hs-decide-1-flash, CPU under windows-vfio)
9999 = Hindsight Control Plane (PC loopback; https://hindsight-ui.pcnm.duckdns.org via tailnet-only Caddy)

All Caddy virtual hosts use a shared tailnet-only access policy. Requests from outside `100.64.0.0/10` and `fd7a:115c:a1e0::/48`, including direct LAN and loopback requests, receive `403`. Forwarded client-IP headers do not bypass this policy.

2026-11-03: Enabled Scrutiny and Homepage on pc for local drive monitoring and a service dashboard.

2026-11-08: Upgraded Hindsight to 1.2.0 with local CPU reranking and decision inference. Extraction and synthesis remain on ChatGPT; embeddings are unchanged.

2026-11-12: Moved PC decision inference to ROCm, with CPU selection under windows-vfio. Embeddings and reranking are unchanged.
