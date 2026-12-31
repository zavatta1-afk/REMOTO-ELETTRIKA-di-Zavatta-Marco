#!/usr/bin/env python3
"""Trasforma il codice ufficiale di RustDesk in REMOTO ELETTRIKA.

Uso:  python3 personalizza.py CARTELLA_RUSTDESK
Viene eseguito in automatico da GitHub Actions. Se un punto del codice non e'
quello previsto lo script si ferma, invece di produrre un programma a meta'.
"""
import base64
import json
import os
import re
import sys
from pathlib import Path

from PIL import Image

NOME = "REMOTO ELETTRIKA"      # nome che si legge
NOME_TECNICO = "REMOTO-ELETTRIKA"  # file, servizio, cartelle: RustDesk non accetta spazi
SCHEMA = "remoto-elettrika"    # collegamenti remoto-elettrika://
ID_APP = "it.elettrika.remoto"  # identificativo Android, iPhone e Mac

QUI = Path(__file__).resolve().parent
SRC = Path(sys.argv[1] if len(sys.argv) > 1 else ".").resolve()


def ferma(msg):
    sys.exit(f"ERRORE: {msg}")


def cambia(file, *coppie):
    """Sostituisce testo; ogni coppia e' (vecchio, nuovo, quante volte deve comparire)."""
    p = SRC / file
    # newline="" conserva gli a capo originali anche su Windows
    with open(p, encoding="utf-8", newline="") as f:
        t = f.read()
    for vecchio, nuovo, volte in coppie:
        n = t.count(vecchio)
        if n != volte:
            ferma(f"{file}: '{vecchio}' compare {n} volte invece di {volte}")
        t = t.replace(vecchio, nuovo)
    with open(p, "w", encoding="utf-8", newline="") as f:
        f.write(t)


def leggi_configurazione():
    c = json.loads((QUI / "configurazione.json").read_text(encoding="utf-8-sig"))
    c = {k: str(v).strip() for k, v in c.items()}
    server, chiave = c.get("server", ""), c.get("chiave", "")
    if bool(server) != bool(chiave):
        ferma("in configurazione.json compila sia 'server' sia 'chiave', oppure nessuno dei due")
    if server and not re.fullmatch(r"[A-Za-z0-9.-]+", server):
        ferma("'server' deve essere solo un nome o un indirizzo, es. remoto.miodominio.it")
    if chiave:
        try:
            ok = len(base64.b64decode(chiave, validate=True)) == 32
        except ValueError:
            ok = False
        if not ok:
            ferma("'chiave' non valida: copia il contenuto di id_ed25519.pub (44 caratteri, finisce con =)")
    for k in ("sito_web", "pagina_privacy"):
        if c.get(k) and not re.fullmatch(r"https://[A-Za-z0-9./_~%?=&#:-]+", c[k]):
            ferma(f"'{k}' deve iniziare con https://")
    return c


def codice(c):
    cfg = "libs/hbb_common/src/config.rs"
    cambia(cfg, ('RwLock::new("RustDesk".to_owned())', f'RwLock::new("{NOME_TECNICO}".to_owned())', 1))
    if c["server"]:
        # Stesso meccanismo dei client personalizzati ufficiali: valori predefiniti
        cambia(cfg,
               ("pub static ref DEFAULT_SETTINGS: RwLock<HashMap<String, String>> = Default::default();",
                "pub static ref DEFAULT_SETTINGS: RwLock<HashMap<String, String>> = RwLock::new(HashMap::from([\n"
                f'        ("custom-rendezvous-server".to_owned(), "{c["server"]}".to_owned()),\n'
                f'        ("key".to_owned(), "{c["chiave"]}".to_owned()),\n'
                "    ]));", 1),
               ('&["rs-ny.rustdesk.com"]', f'&["{c["server"]}"]', 1),
               ("OeVuKk5nlHiXp+APNn0Y3pC1Iwpwn44JGqrQCsWqmBw=", c["chiave"], 1))
    # Nei testi si legge il nome con lo spazio
    cambia("src/lang.rs", ("let app_name = crate::get_app_name();", f'let app_name = "{NOME}".to_owned();', 1))
    cambia("flutter/lib/desktop/widgets/tabbar_widget.dart", ('"RustDesk",', f'"{NOME}",', 1))

    # Pagina Informazioni: resta il copyright di RustDesk e si aggiunge il link al codice (AGPL)
    repo = os.environ.get("GITHUB_REPOSITORY")
    sorgente = f"https://github.com/{repo}" if repo else "https://github.com/rustdesk/rustdesk"
    pagina = "flutter/lib/desktop/pages/desktop_setting_page.dart"
    privacy = c.get("pagina_privacy") or "https://rustdesk.com/privacy.html"
    sito = c.get("sito_web") or sorgente
    cambia(pagina,
           ("launchUrlString('https://rustdesk.com');", f"launchUrlString('{sito}');", 1),
           ("launchUrlString('https://rustdesk.com/privacy.html');", f"launchUrlString('{privacy}');", 1),
           ("'Copyright © ${DateTime.now()",
            f"'{NOME} - versione modificata di RustDesk\\nCodice: {sorgente}\\n'\n"
            "                            'Copyright © ${DateTime.now()", 1))
    cambia("flutter/lib/desktop/pages/install_page.dart", ("https://rustdesk.com/privacy.html", privacy, 2))
    cambia("flutter/lib/mobile/pages/settings_page.dart",
           ("launchUrlString('https://rustdesk.com/privacy.html')", f"launchUrlString('{privacy}')", 1),
           ("        Text('Version: $version'),",
            "        Text('Version: $version'),\n"
            f"        SelectableText('Versione modificata di RustDesk (AGPL-3.0)\\n{sorgente}'),", 1))


def windows():
    cambia("flutter/windows/runner/Runner.rc",
           ('"RustDesk Remote Desktop"', f'"{NOME}"', 1),
           ('"ProductName", "RustDesk"', f'"ProductName", "{NOME}"', 1),
           ('"rustdesk.exe"', f'"{NOME_TECNICO}.exe"', 1))
    cambia("flutter/windows/runner/main.cpp", ('L"RustDesk"', f'L"{NOME_TECNICO}"', 1))
    cambia("libs/portable/Cargo.toml",
           ('ProductName = "RustDesk"', f'ProductName = "{NOME}"', 1),
           ('OriginalFilename = "rustdesk.exe"', f'OriginalFilename = "{NOME_TECNICO}.exe"', 1),
           ('FileDescription = "RustDesk Remote Desktop"', f'FileDescription = "{NOME}"', 1))

    # Un solo "Si'" all'avvio e si controllano anche le finestre da amministratore.
    # "highestAvailable": chi non e' amministratore apre comunque il programma.
    cambia("res/manifest.xml",
           ('  <compatibility xmlns="urn:schemas-microsoft-com:compatibility.v1">',
            '  <trustInfo xmlns="urn:schemas-microsoft-com:asm.v3"><security><requestedPrivileges>'
            '<requestedExecutionLevel level="highestAvailable" uiAccess="false"/>'
            '</requestedPrivileges></security></trustInfo>\n'
            '  <compatibility xmlns="urn:schemas-microsoft-com:compatibility.v1">', 1))


def android():
    base = "flutter/android/app/"
    cambia(base + "build.gradle", ('applicationId "com.carriez.flutter_hbb"', f'applicationId "{ID_APP}"', 1))
    cambia(base + "src/main/AndroidManifest.xml",
           ('android:label="RustDesk"', f'android:label="{NOME}"', 1),
           ('android:label="RustDesk Input"', f'android:label="{NOME} Input"', 1),
           ('android:scheme="rustdesk"', f'android:scheme="{SCHEMA}"', 1))
    cambia(base + "src/main/res/values/strings.xml", ("RustDesk", NOME, 3))
    k = base + "src/main/kotlin/com/carriez/flutter_hbb/"
    cambia(k + "BootReceiver.kt", ('"RustDesk is Open"', f'"{NOME} attivo"', 1))
    cambia(k + "MainService.kt",
           ('DEFAULT_NOTIFY_TITLE = "RustDesk"', f'DEFAULT_NOTIFY_TITLE = "{NOME}"', 1),
           ('"RustDesk Service"', f'"{NOME}"', 1),
           ('"RustDesk Service Channel"', f'"Servizio {NOME}"', 1))


def apple():
    cambia("flutter/ios/Runner/Info.plist",
           ("<string>RustDesk</string>", f"<string>{NOME}</string>", 2),
           ("com.carriez.rustdesk", ID_APP, 1),
           ("<string>rustdesk</string>", f"<string>{SCHEMA}</string>", 1))
    cambia("flutter/ios/Runner.xcodeproj/project.pbxproj", ("com.carriez.flutterHbb", ID_APP, 3))
    cambia("flutter/macos/Runner/Info.plist",
           ("com.carriez.rustdesk", ID_APP, 1),
           ("<string>rustdesk</string>", f"<string>{SCHEMA}</string>", 1))
    cambia("flutter/macos/Runner/Configs/AppInfo.xcconfig",
           ("PRODUCT_NAME = RustDesk", f"PRODUCT_NAME = {NOME_TECNICO}", 1),
           ("com.carriez.flutterHbb", ID_APP, 1))
    p = "flutter/macos/Runner.xcodeproj/project.pbxproj"
    cambia(p,
           ("com.carriez.rustdesk", ID_APP, 3),
           ("path = RustDesk.app;", f'path = "{NOME_TECNICO}.app";', 1))
    cambia("flutter/macos/Runner.xcodeproj/xcshareddata/xcschemes/Runner.xcscheme",
           ("RustDesk.app", f"{NOME_TECNICO}.app", 4))
    cambia("build.py",
           ("./build/macos/Build/Products/Release/RustDesk.app/Contents/MacOS/",
            f"./build/macos/Build/Products/Release/{NOME_TECNICO}.app/Contents/MacOS/", 1))


def guida_permessi():
    """Mac: guida che apre da sola le pagine dei permessi."""
    dest = SRC / "flutter/lib/desktop/widgets"
    for f in ("assistente_permessi.dart", "mostra_assistente.dart"):
        t = (QUI / "codice" / f).read_text(encoding="utf-8").replace("@ID_APP@", ID_APP)
        (dest / f).write_text(t, encoding="utf-8")
    cambia("flutter/lib/desktop/pages/desktop_home_page.dart",
           ("import '../widgets/button.dart';",
            "import '../widgets/button.dart';\nimport '../widgets/mostra_assistente.dart';", 1),
           ("    _updateTimer = periodic_immediate(const Duration(seconds: 1), () async {",
            "    WidgetsBinding.instance\n"
            "        .addPostFrameCallback((_) => mostraAssistentePermessi(context));\n"
            "    _updateTimer = periodic_immediate(const Duration(seconds: 1), () async {", 1),
           ("          bind.mainIsCanScreenRecording(prompt: true);",
            "          watchIsCanScreenRecording = true;\n"
            "          return mostraAssistentePermessi(context, forza: true);", 1),
           ("          bind.mainIsProcessTrusted(prompt: true);",
            "          watchIsProcessTrust = true;\n"
            "          return mostraAssistentePermessi(context, forza: true);", 1),
           # Serve solo a chi controlla altri computer: al cliente non va chiesto
           ("} else if (!bind.mainIsCanInputMonitoring(prompt: false)) {",
            "} else if (gFFI.userModel.isLogin &&\n"
            "          !bind.mainIsCanInputMonitoring(prompt: false)) {", 1))


# ---------------------------------------------------------------- icone
def apri(nome):
    return Image.open(QUI / "logo" / nome).convert("RGBA")


def quadrata(img, lato):
    return img.resize((lato, lato), Image.LANCZOS)


def arrotonda(img, raggio):
    from PIL import ImageDraw
    g = 1024
    m = Image.new("L", (g, g), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, g - 1, g - 1), int(g * raggio), fill=255)
    r = quadrata(img, g)
    r.putalpha(m)
    return r


def con_margine(img, lato, parte):
    tela = Image.new("RGBA", (lato, lato), (0, 0, 0, 0))
    d = round(lato * parte)
    q = quadrata(img, d)
    tela.paste(q, ((lato - d) // 2, (lato - d) // 2), q)
    return tela


def tinta(img, colore):
    t = Image.new("RGBA", img.size, colore + (0,))
    t.putalpha(img.getchannel("A"))
    return t


def icone():
    icona, simbolo = apri("icona.png"), apri("simbolo.png")
    if icona.width != icona.height or simbolo.width != simbolo.height:
        ferma("logo/icona.png e logo/simbolo.png devono essere quadrate")
    fondo = icona.getpixel((8, 8))[:3]
    tonda, cerchio = arrotonda(icona, .22), arrotonda(icona, .5)
    mac = con_margine(tonda, 1024, .82)

    def salva(img, file, **kw):
        p = SRC / file
        p.parent.mkdir(parents=True, exist_ok=True)
        img.save(p, **kw)

    for f, n in (("32x32", 32), ("64x64", 64), ("128x128", 128), ("128x128@2x", 256), ("icon", 1024)):
        salva(quadrata(tonda, n), f"res/{f}.png")
    lati = [(n, n) for n in (16, 20, 24, 32, 40, 48, 64, 96, 128, 256)]
    ico = quadrata(tonda, 256)
    for f in ("res/icon.ico", "flutter/windows/runner/resources/app_icon.ico", "flutter/assets/icon.ico"):
        salva(ico, f, sizes=lati)
    # BMP e un solo formato, come il file originale
    salva(quadrata(tonda, 32), "res/tray-icon.ico", sizes=[(32, 32)], bitmap_format="bmp")
    salva(mac, "res/mac-icon.png")
    salva(mac, "flutter/macos/Runner/AppIcon.icns")
    salva(quadrata(tinta(simbolo, (0, 0, 0)), 60), "res/mac-tray-dark-x2.png")
    salva(quadrata(tinta(simbolo, (255, 255, 255)), 48), "res/mac-tray-light-x2.png")

    salva(quadrata(tonda, 256), "flutter/assets/icon.png")
    for sorg, dest in (("scritta_chiaro.png", "logo_light.png"), ("scritta_scuro.png", "logo_dark.png")):
        s = apri(sorg)
        s.thumbnail((900, 180), Image.LANCZOS)
        salva(s, f"flutter/assets/{dest}")

    res = "flutter/android/app/src/main/res/"
    for d, k in (("mdpi", 1), ("hdpi", 1.5), ("xhdpi", 2), ("xxhdpi", 3), ("xxxhdpi", 4)):
        c = f"{res}mipmap-{d}/"
        salva(quadrata(tonda, int(48 * k)), c + "ic_launcher.png")
        salva(quadrata(cerchio, int(48 * k)), c + "ic_launcher_round.png")
        salva(con_margine(simbolo, int(108 * k), .56), c + "ic_launcher_foreground.png")
        salva(quadrata(tinta(simbolo, (255, 255, 255)), int(24 * k)), c + "ic_stat_logo.png")
    cambia(res + "values/ic_launcher_background.xml", ("#ffffff", "#%02x%02x%02x" % fondo, 1))

    cart = "flutter/ios/Runner/Assets.xcassets/AppIcon.appiconset/"
    for v in json.loads((SRC / cart / "Contents.json").read_text())["images"]:
        n = round(float(v["size"].split("x")[0]) * int(v["scale"][0]))
        salva(quadrata(icona, n).convert("RGB"), cart + v["filename"])  # iOS non accetta trasparenze


if __name__ == "__main__":
    if not (SRC / "libs/hbb_common/src/config.rs").exists():
        ferma(f"{SRC} non contiene il codice di RustDesk (con i sottomoduli)")
    conf = leggi_configurazione()
    codice(conf)
    windows()
    android()
    apple()
    guida_permessi()
    icone()
    print(f"{NOME}: personalizzazione completata")
    print("Server:", conf["server"] or "nessuno indicato, si usa quello pubblico di RustDesk")
