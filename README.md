# REMOTO ELETTRIKA

Programma di assistenza e controllo remoto. È una versione modificata di [RustDesk](https://github.com/rustdesk/rustdesk) 1.5.5, distribuita con licenza AGPL-3.0 (file `LICENCE`). Non è un prodotto ufficiale RustDesk.

## 1. Prepara il server

Serve un piccolo server (VPS) con Ubuntu e indirizzo IP pubblico fisso: per iniziare bastano 1 processore e 1 GB di memoria.

Il server sta su internet, non a casa tua: nessun tuo computer deve restare acceso. Un'opzione gratuita è **Oracle Cloud Always Free**: crea un'istanza con immagine Ubuntu e forma `VM.Standard.E2.1.Micro` (o `VM.Standard.A1.Flex`), con IP pubblico riservato, poi apri le porte del punto 3 nella *Security List* della rete. Oracle può ritirare le istanze gratuite poco usate, quindi conserva una copia riservata di `/opt/remoto-elettrika`.

1. Se hai un dominio, crea un nome come `remoto.tuodominio.it` che punta all'IP del server. Così potrai cambiare server senza rifare il programma.
2. Copia sul server `server/installa-server.sh` ed esegui `sudo bash installa-server.sh`.
3. Nel pannello del fornitore apri le porte **TCP 21115, 21116, 21117** e **UDP 21116**.
4. Copia la chiave che compare alla fine.

## 2. Scrivi la configurazione

Apri `configurazione.json` e compila:

| Voce | Cosa scrivere |
|---|---|
| `server` | Nome o IP del server, senza `https://` |
| `chiave` | La chiave mostrata dallo script |
| `sito_web` | Il tuo sito, con `https://` (facoltativo) |
| `pagina_privacy` | La tua informativa, con `https://` (facoltativa). Se è vuota, il link porta a quella di RustDesk |

Con `server` e `chiave` vuoti il programma usa i server pubblici di RustDesk: va bene solo per una prova.

## 3. Crea il programma

1. Su [github.com](https://github.com) crea un repository **pubblico** e carica tutto il contenuto di questa cartella, compresa `.github` (su Mac è nascosta: Cmd+Maiusc+punto).
2. Apri **Actions**, scegli **Crea REMOTO ELETTRIKA** e premi **Run workflow**.
3. Alla fine trovi i file in **Releases**, nella pagina principale del repository.

Il repository pubblico serve anche a rispettare la licenza: chi riceve il programma deve poter avere il codice. La chiave in `configurazione.json` è quella pubblica e può stare lì. **Non caricare mai** il file `id_ed25519` del server.

## 4. Installa

- **Windows**: apri `REMOTO-ELETTRIKA-Windows.exe`. All'avvio Windows chiede una volta il consenso: con "Sì" si controllano anche le finestre da amministratore. Funziona subito; per l'accesso senza nessuno davanti premi *Installa*. Senza un certificato di firma, Windows mostra un avviso e l'antivirus può segnalarlo.
- **Mac**: trascina l'app in Applicazioni. Al primo avvio va autorizzata in *Impostazioni > Privacy e sicurezza*, poi servono i permessi *Registrazione schermo* e *Accessibilità*. Una guida apre da sola le pagine giuste e va avanti quando il permesso è attivo; macOS richiede comunque la conferma della persona.
- **Android**: apri l'APK e autorizza l'installazione. Senza una tua chiave di firma, per aggiornare dovrai prima disinstallare la versione precedente.
- **iPhone e iPad**: possono controllare altri dispositivi, ma iOS non permette di essere controllato. Installare la versione con il tuo nome richiede un account Apple Developer a pagamento. In alternativa usa l'app RustDesk dell'App Store e inserisci lo stesso server e la stessa chiave nelle impostazioni di rete.

## Uso sicuro

- **Clienti**: fatti dare ID e password temporanea, e fai accettare il collegamento a chi è presente.
- **Tuoi computer e azienda**: password permanente lunga e diversa per ogni computer, più la verifica in due passaggi. Avvisa le persone che usano quei computer.
- **Impianti e quadri**: usalo per vedere e diagnosticare. Prima di dare comandi, qualcuno sul posto deve confermare che nessuno stia lavorando sull'impianto. Il collegamento può cadere: non sostituisce mai arresto di emergenza, sezionamento o blocchi locali.

## Cambiare il logo

Sostituisci i file in `logo/` mantenendo i nomi, poi ripeti il punto 3:

- `icona.png`: quadrata, 1024×1024, con sfondo pieno
- `simbolo.png`: quadrato, 1024×1024, sfondo trasparente
- `scritta_chiaro.png` e `scritta_scuro.png`: scritta orizzontale per tema chiaro e scuro, sfondo trasparente

## Firma Android (facoltativa)

In *Settings > Secrets and variables > Actions* aggiungi `ANDROID_SIGNING_KEY` (keystore in base64), `ANDROID_ALIAS`, `ANDROID_KEY_STORE_PASSWORD` e `ANDROID_KEY_PASSWORD`.
