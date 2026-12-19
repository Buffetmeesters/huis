# Huis-dashboard: overdracht voor een volgende sessie

Joshua (partner Lorenzo; hond Jolo; vogels Coco en Mango; kamerbewoner Dennis betaalt contant) bouwt een eigen smart-home dashboard.
Communiceert in het Nederlands, wil korte commando's en nette indelingen. Hij voert zelf de opdrachten op de server uit.
Verhuizing naar Frans Staelstraat 29, 5281 CW Boxtel op 1 december 2026: alle IP-adressen veranderen.

## Opbouw
- Dashboard: `server/server.js` (Node, node:sqlite, kv-tabel) en een bestand per pagina in `server/public/`: `index.html` (client), `admin.html`, `login.html`, `privacy.html` (/privacy, het dashboard) en `privacy2.html` (/privacy2, de app SmartHome CPVH met Firebase). Docker compose in de root; data in `data/` (niet in git).
- Draait op de Ubuntu-VM `docker` (Hyper-V op een Windows Server 2022; VM 500 GB schijf, 8 GB geheugen, 2 processors). Home Assistant draait in een tweede VM.
- Internet: Cloudflare-tunnel "Huis" (container `cloudflared`, token in `data/cf-token`). `huis.huizecpvh.nl` wijst naar het dashboard. `foto.` en `cloud.` wijzen naar `http://immich-web:2283` en `http://nextcloud-web:80` (containernamen op het netwerk `huis_default`, dus onafhankelijk van IP-adressen).
- Cloud: map `cloud/` met Immich (foto's) en Nextcloud (bestanden, thema "Huis CPvH", tweestapsverificatie aan), `start.sh`, `backup.sh` (elke nacht 03:30 naar de Windows-schijf P: via /mnt/backup), `update.sh` (zondag 04:30, alleen na geslaagde back-up), `verhuis.sh`, `herstelproef.sh` (test of de back-up echt terug te zetten is, verandert niets aan de echte gegevens). Nextcloud mailt sinds 25 november als noreply@huizecpvh.nl via de mailserver op de VPS (vps1.jolofix.nl:587; mailbox alleen voor versturen in Hestia-gebruiker jolofix, wachtwoord in `/root/huis-mail/noreply.ww` op de VPS; SPF/DKIM/DMARC voor huizecpvh.nl in Cloudflare, geen MX). Immich heeft geen tweestapsverificatie; daar zijn lange unieke wachtwoorden de bescherming.
- Dashboard bijwerken: `git pull` en `docker compose up -d --build`. Dit gaat handmatig (niet automatiseren).

## Beveiliging, niet versoepelen
- Nooit sleutels of wachtwoorden in de chat laten typen. De Anthropic-sleutel gaat alleen in Admin, AI-assistent.
- Alleen Joshua logt in als Admin. Gasten kunnen op "alleen thuis" staan (Dennis niet).
- De AI-assistent "Fixie" mag het Huishoudboekje alleen voor Joshua en Lorenzo lezen (niet het Admin-account, niet gasten). Geheugen weigert gevoelige woorden.
- Camera's (keuze Joshua 3 december): op de verdiepingspagina's (`floorCams()` in index.html) alleen voor **de tablets** (kiosk, cookie `kiosk=1`) en Joshua en Lorenzo. Server: eigenaren altijd; een gastaccount alleen als tablet én vanaf het thuisnetwerk (`thuisNet()`: IP staat bij Admin, Alleen thuis, "Dit netwerk is thuis"). Gasten en Dennis op hun eigen telefoon zien geen camera's. **Tablet-account** (Familie & Gasten, knop "Tablet-account toevoegen" of chip "Tablet in huis", veld `tablet` bij de gast): alle lampen + sfeer, geen modules, geen einddatum, sessie een jaar (`startSession`), camera's alleen op het thuisnetwerk. Na een nieuw thuis-IP (verhuizing, Delta) daar opnieuw "Dit netwerk is thuis" drukken.
- Back-ups bevatten wachtwoorden en sleutels. Bonnetjes staan in `data/huis.db`, niet in Nextcloud.

## Belangrijke onderdelen in server.js
- Helpers: session(), isAdmin(), OWNERS, kvGet/kvPut, haCfg()/haCall(). Nieuwe routes vóór het blok `/api/state/`.
- AI-assistent: kv `ai` (sleutel, model, naam, alias, context, web), kv `aimem` (geheugen), tools server-side via de eigen API met de cookie van de gebruiker, bevestigingsknop alleen bij schrijfacties (boodschappen); lampen en omroepen direct.
- Deurbel: `bellTick` kijkt elke 3 s naar de Hue-deurbelentiteit (automatisch gevonden, Admin, Deurbel), banner op open schermen en omroep via tts.
- Bovenste kaart (`skyHTML` in index.html): canvas-effecten via `fxList`/`fxLoop` voor weer (regen, onweer, sneeuw, mist), seizoen (bladeren, bloesem, sterren 's nachts) en feestdagen (Kerst, Oud en nieuw, Halloween, Sinterklaas, Koningsdag/Carnaval, Pasen). Uit bij "minder beweging"; in Admin per groep (weer, seizoen, feest) aan/uit te zetten (kv `fx`, route `/api/admin/fx`, `ME.fx`). Het weer ververst elke 15 minuten.
- Back-upbewaking: `backup.sh`/`update.sh` schrijven `data/status/`; route `/api/admin/status`, kaart in Admin, melding via HA (`kv bkn`).
- Gasten: per gast modules (afval, taken, shop, ai) plus `shopadd` (boodschappen aanvullen), `note` (notities maken, alleen eigen notities wissen) en `recept` (recepten lezen, toevoegen en aanpassen incl. foto, niet wissen en geen categorieën beheren; Fixie mag dan ook recepten lezen; sinds 19 december 2026, eerst voor Dennis); schrijven gaat via `/api/guest/act` (k: shopadd, noteadd, notedel, recadd, recsave), nooit via PUT op `/api/state/`. `recsave` controleert index + oude naam (409 als het recept intussen gewijzigd is). `syncData` haalt ook `recipes` op, zodat een eigenaar die opslaat recepten van gasten niet overschrijft.
- Huishoudboekje: kv `boek` met leningen en categorieën, bankkoppeling via Enable Banking (Admin, `/api/bank/...`).

## Na de verhuizing (1 december)
**Let op (24 november):** Delta wordt pas 2 à 3 weken later aangesloten; tot die tijd tijdelijk het oude internet. IP-adressen en router dus pas definitief na de Delta-aansluiting.
1. Server, Home Assistant en Windows-computer aansluiten. Vaste IP's reserveren in de router.
2. `sudo ~/huis/cloud/verhuis.sh <IP-van-Windows-computer>` (past back-upmap en Nextcloud aan).
3. Dashboard, Admin, "Adres zoeken (na de verhuizing)": zoekt Home Assistant op het nieuwe netwerk, kies het adres, opslaan en testen.
4. Controleren of Hue, Sync Box en speakers weer verbonden zijn; zo niet opnieuw toevoegen in Home Assistant.
   Airco's: een ruimte onthoudt zijn airco (`room.ce`, entiteit in Home Assistant) en blijft zonder temperatuur staan als die verdwijnt. Zet oude ruimtes op "Niet gekoppeld" (Ruimtes, Airco in Home Assistant), verwijder de oude apparaten in Home Assistant, en koppel de nieuwe airco's in dezelfde keuzelijst (`HAC`); niet-gekoppelde staan ook in het klimaatoverzicht. Ander merk betekent andere entiteitnamen, dus alles opnieuw koppelen.
5. `huis.`, `foto.` en `cloud.huizecpvh.nl` werken zonder wijziging (tunnel). Controleer de volgende ochtend de back-up: `tail -n 3 /var/log/huis-backup.log`.

## Stand zaterdag 14 november 2026 (Joshua neemt een paar dagen rust)
Klaar en op de server (alles gepusht, laatste commit e6a6e00; Joshua voert `git pull` en `docker compose up -d --build` zelf uit, controleer of hij de laatste versie heeft):
- Back-upbewaking: Admin, Server, kaart "Back-up en updates" (laatste back-up, schijfruimte, update); melding in Home Assistant en op zijn telefoon (`notify.mobile_app_sm_s931b`, getest). De back-up van 12 november en de herstelproef zijn geslaagd.
- Bewegende achtergrond op de bovenste kaart (weer, seizoen, feestdagen), per groep aan/uit in Admin; weer ververst elke 15 minuten.
- Gasten: "Alleen thuis" getest en werkt (het vinkje "Alleen thuis aan" moest aan; Dennis en gasten met "Altijd toegang" zijn uitgezonderd). Nieuw: per gast "Boodschappen aanvullen" en "Notities maken" (Familie & Gasten); Joshua moet die bij Dennis nog aanzetten en testen.
- Deurbel: oude tijdstippen na herstel tellen niet meer als aanbellen; logboek in Admin, Deurbel. Aanleiding: in de nacht van 13 op 14 november rond 04:00 gingen lampen aan en kwam een omroep "iemand aan de voordeur", terwijl de Hue Bridge even offline was. Oorzaak niet bewezen (bridge-herstart, update of Hue-routine).
- `/privacy` (dashboard) en `/privacy2` (app SmartHome CPVH, Firebase) staan online.
- Discord-bot Lowlands RP (apart project, Windows Server, geplande taak "Lowlands bot", poort 3030) draait weer. Niet aanraken zonder opdracht.

Eerst doen bij hervatten:
1. Vragen of Joshua `git pull` en bouwen heeft gedaan, en of Dennis' nieuwe modules werken.
2. Vragen naar het Home Assistant-logboek rond 04:00 op 14 november (wat zette de lampen aan?) en of de Hue Bridge een vast IP in de router heeft (nog niet bevestigd; hoort bij de IP-reserveringen, ook de Sync Box 192.168.178.89).
3. Controleren: `tail -n 3 /var/log/huis-backup.log` en de Admin-kaart Back-up en updates; zondag 04:30 draait de eerste automatische update (`/var/log/huis-update.log`).

Gepland, in deze volgorde (Joshua wilde dit weekend beginnen):
- Tuya en Tado koppelen: Tuya via Home Assistant (Instellingen, Apparaten en diensten, Tuya, gebruikerscode uit de Smart Life- of Tuya Smart-app, QR scannen; of het ook met de LSC Smart Connect-app werkt is niet bevestigd). Tado: pas zichtbaar zodra er een Tado-apparaat is (cv-ketel/slimme radiatorknoppen komen in het nieuwe huis; merk en type ketel nodig). Gebruikerscodes en wachtwoorden nooit in de chat.
- Energie-overzicht: kaart met verbruik per dag, totaal van de maand en verwachte kosten van de maand, plus besparingstips en Fixie-vragen ("wat kostte gisteren?"), alleen Joshua en Lorenzo. Eerst nodig: waar komt het verbruik vandaan (slimme meter met P1-lezer, bijvoorbeeld HomeWizard, of stekkers met meting), de tarieven (kWh, gas, vaste kosten, terugleveren; die vult Joshua in Admin in) en welke Tuya-apparaten er zijn.
- Android-app in de Play Store (zie hieronder) en daarvoor eerst het installatiegedeelte (assetlinks.json, installatieknop, offline-scherm, snelkoppelingen, melding "nieuwe versie").
- Overige ideeën uit het plan: Fixie-timers en herinneringen, goedemorgen-overzicht op de tablet, agenda-afspraken maken met bevestigingsknop, Huishoudboekje jaaroverzicht per categorie met export en budgetmelding, aanbellijst met "wie belde aan" door Fixie.

Praktische dingen: Joshua zit op zijn weeklimiet van Claude (te zien op claude.ai/settings/usage); houd grote taken klein. Tablets openen `https://huis.huizecpvh.nl/?verdieping=0` (1 = 1e verdieping, 2 = zolder).

## Nieuw idee (15 november): eigen domeinen zelf hosten
Joshua wil al zijn eigen domeinen uit de hostingpakketten halen en zelf hosten (geen reseller, geen klanten). Advies gegeven: aparte Ubuntu-VM in Hyper-V (los van de VM met dashboard, Nextcloud, Immich en back-ups), gratis paneel HestiaCP of Docker met Caddy, bereikbaar via de bestaande Cloudflare-tunnel (domeinen naar Cloudflare-DNS), dezelfde nachtelijke back-up naar P:, e-mail niet zelf hosten. DirectAdmin is betaald (Personal Plus 5 dollar per maand, 2 accounts); niet nodig. Nog nodig van Joshua: aantal domeinen, wat erop staat (WordPress/statisch), huidige hosting, e-mail op die domeinen, registrar. Liever na 1 december of eerst met één testdomein; niets op de huisserver zetten zonder opdracht.

## Nog open (zie ook het Claude Doc "Huis-platform: wat staat er nog open")
- Camera's (24 november): elke `camera.*` uit Home Assistant (eerste: Tuya-camera) staat op het dashboard bij "Alleen voor jullie" (alleen eigenaren, nooit gasten): beeld elke 10 s, tikken = live (MJPEG via `/api/camera/live`, valt terug op een beeld per seconde; stopt na 10 minuten). Routes `/api/camera` (met `lijkt`: entiteiten die op een camera lijken als er geen `camera.*` is), `/api/camera/beeld?e=`, `/api/camera/live?e=`. Eigen pagina **Camera's** in het menu (view `cameras`, alleen eigenaren): alle camera's live naast elkaar en blijft aan. Sinds 24 november via **HLS** (zoals Home Assistant zelf): `/api/camera/hls?e=` vraagt HA via de websocket (`camera/stream`) om een stream, `/api/camera/hlsp/<token>/…` geeft playlist en stukjes door, `public/hls.min.js` (hls.js 1.7.4 light) speelt af; **WebRTC eerst** (zoals de HA-frontend, via go2rtc in HA): `/api/camera/webrtc/config?e=` (ICE-servers), `POST /api/camera/webrtc` {e, offer} → server opent de HA-websocket (`camera/webrtc/offer`) en houdt hem open zolang de browser elke 5 s `POST /api/camera/webrtc/ping` stuurt (kandidaten heen en terug; na 60 s zonder ping dicht), `…/stop` bij weggaan; beeld gaat rechtstreeks HA → browser. Lukt WebRTC niet binnen 20 s, dan HLS, dan MJPEG. Getest met aiortc als nagebootste camera; 24 november bij Joshua bevestigd: "Video (WebRTC)" werkt met de LSC-camera. Volgorde (na zwart beeld met alleen HLS): eerst MJPEG tonen (`/api/camera/live`, elke minuut vers verbonden tegen hangen; bij fout beeld per seconde), op de achtergrond HLS proberen en pas overschakelen als de video echt speelt; start hij niet binnen 60 s (Tuya via de cloud start traag) of bij een fout, dan blijft MJPEG staan en volgt later een nieuwe poging. Waakhond: video 20 s stil = terug naar MJPEG. Reden/codec staat als tooltip op het woord "Live". Aanleiding: MJPEG bleef hangen. Tip: in HA bij de camera "Camerastream vooraf laden" aan, knop "Scherm aan houden" (wake lock), tikken = volledig scherm; bewakingsmuur zoals een recorder (tegels tegen elkaar, naam linksboven), knop "Alle camera's schermvullend" (rijen vullen het hele scherm; tik = alleen die camera, nog eens = terug), indeling naar aantal (1 → volle breedte, 2–4 → 2 per rij, 5–9 → 3, meer → 4; telefoon 1 kolom). 24 november: LSC Smart Solar Outdoor PTZ Camera (Action, Tuya-categorie dghsxj, op netstroom) werkt live op de pagina Camera's (na herladen van de Tuya-integratie verscheen de camera-entiteit). Nog: Tapo-camera's (controleer eerst RTSP/ONVIF), live beeld van de Hue-deurbel, camerabeeld in de aanbelmelding.
- Airco's door Fixie laten bedienen na installatie; cv-ketel Tado/slim thermostaat (merk en type nodig).
- Fixie en Immich: eventueel foto's laten zoeken (alleen Joshua en Lorenzo, aparte sleutel).
- Afvalkalender 2027, maandbudget in april, bankkoppeling met de bewindvoerder bespreken, Android-app (PWA), jolofix.nl.
- Overzichtsdocument: Claude Docs, project Gho4Mx2PdCiSQLTL25q5yu, blok 90e3d975-1a49.

## Android-app in de Play Store (nog te bouwen)
- Plan: de PWA als Trusted Web Activity verpakken (PWABuilder), als gesloten test of privé-app, niet openbaar. De app opent `huis.huizecpvh.nl`; dashboardwijzigingen komen zonder nieuwe Play Store-versie door (na `git pull` en `docker compose up -d --build`).
- Server: route `/.well-known/assetlinks.json` toevoegen (anders adresbalk), installatieknop, offline-scherm, snelkoppelingen, melding "Nieuwe versie, tik om te verversen". Sleutel van de app nooit in de chat; Joshua bewaart hem zelf.
- Jaarlijks: de app opnieuw laten bouwen in PWABuilder met dezelfde sleutel en uploaden, omdat Google een recent target API level eist (meestal deadline rond augustus; controleer de datum in de Play Console). Ontwikkelaarsaccount Google is eenmalig; het jaarbedrag dat Joshua kent is waarschijnlijk Apple.
- Jaarlijkse herinnering: juli 2027 (daarna elke juli).

## Kerstverlichting (13 december 2026)
- Tuya-stekkers met kerstverlichting als één groep: Admin, Kerstverlichting (kv `kerst`, alleen `switch.*`, de Hue-stekker van de tuin hoort er niet bij), routes `/api/admin/kerst` en `/api/kerst` (GET/POST {e?, on}). Kaart Kerst op de pagina Huis en op de tablets (`kerstHTML()` in index.html); eigenaren en gasten met lamprechten (ook tablets). Fixie: `zet_kerst` (direct). Tegel aan/uit in Admin, Kerstverlichting (kv `kerst.aan`; uit = geen tegel, Fixie geweigerd, stekkers blijven bewaard voor volgend jaar). Getest met nagebootste HA; Joshua moet nog `git pull` + bouwen en in Admin de stekkers kiezen.
- Stand 13 december: alle ruimtes klaar; alleen nog 2 camera's ophangen. Huis-project ligt stil tot eind december (keuze Joshua).

## Afspraken bij wijzigingen
- Commit-bericht in het Nederlands; eindig met de twee attributieregels (Co-Authored-By en Claude-Session).
- Test eerst lokaal met een tijdelijke server (`PORT=8099 DATA_DIR=/tmp/xx node --experimental-sqlite server.js`) en een nagebootste Home Assistant, Anthropic en Open-Meteo.

## Jolofix-beheer (21 november)
- Pagina `/jolofix` (`server/public/jolofix.html`) alleen voor Joshua en Lorenzo (eigenaren, niet Admin-account, niet gasten): knoppen naar alle beheerpagina's van Jolo Fix en live status (route `/api/jolofix/status`, lijst `JF_CHECK` in server.js, cache 60 s). Knop "Jolo Fix" in de kop van het dashboard.

## Verhuizing (26 november)
- Pagina `/verhuizing` (`server/public/verhuizing.html`) alleen voor Joshua en Lorenzo (eigenaren, niet Admin-account, niet gasten), knop "Verhuizing" in de kop naast "Jolo Fix". Takenlijst per kamer/groep (startlijst `VERHUIS_START` in server.js, daarna alles in kv `verhuis`): afvinken (met wie en wanneer), wie doet het (Joshua/Lorenzo/Samen), taken en groepen toevoegen, verwijderen, filters Nog te doen/Alles/Mijn taken/Klaar, voortgangsbalk; ververst elke 20 s. Routes `/api/verhuis` (GET) en `/api/verhuis/klaar|wie|dag|tekst|weg|nieuw` (POST). **Planning per dag** (vr 27 nov t/m wo 2 dec + 'na', `VERHUIS_DAGEN`): weergave Per dag (standaard, vandaag gemarkeerd) of Per kamer, dag per taak te wijzigen. Oud adres Stapelen 76, 5281 EJ Boxtel; nieuw Frans Staelstraat 29, 5281 CW. **Verhuisdag dinsdag 1 december**: sleutels nieuw huis 10:30, oude sleutels inleveren 15:00. Aanhanger Masta Verhuur Sint-Oedenrode: ophalen ma 30 nov vanaf 08:00, terug wo 2 dec voor 22:00. Koelkast wisselen vóór 1 december (ma 30 nov). Plan: zondag 29 nov alles ingepakt, maandag 30 nov zo veel mogelijk in de aanhanger (blijft 's nachts geladen staan), dinsdag na 10:30 lossen + laatste rit. Helpers: Joshua, Lorenzo en Dennis de hele tijd; vader ma 30 nov vanaf 18:00 (blijft slapen); di 1 dec Judite, Alex, Sabine, Robin, Richard en Samantha (Anja en Arnold afgemeld 29 november); Coco en Mango komen pas za 5 december (blok bovenaan de pagina; Wie: Joshua/Lorenzo/Dennis/Samen/Iedereen). Bedden gaan ma 30 nov al uit elkaar (laatste nacht op matrassen); **maandagavond moet alles af zijn** (ingepakt en in de aanhanger, servers en router uit), dinsdag alleen de laatste spullen in de auto's van de helpers en de eigen kleine aanhanger. Oude kv wordt bij het laden bijgewerkt (`dagen` 1 → 8). Na de verhuizing mag de knop weg.

