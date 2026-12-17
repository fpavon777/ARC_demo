# ARC_demo

A small Genero BDL program (`main_portada.4gl`) with two front ends built from the same sources:

- **GAS / GBC**: the classic Genero Browser Client UI, served by the Genero Application Server.
- **ARC**: a React UI that drives the running program through the Arc gateway, using a typed contract generated from the `.4gl` and `.per` files.

The 4GL does not know which front end renders it.

## The program

`app_demo.4gl` (started by `main_portada.4gl`) opens a ring menu (form `portada`) with two options. Everything the user sees comes from the PostgreSQL database `arc_demo` (see "Database"): 1000 albaranes and 36 customers, created with random values.

| Option | Module | List window | Record window |
|---|---|---|---|
| Albaranes | `mant_albaranes.4gl` | `w2`, `albaranes.per` (`DISPLAY ARRAY`) | `w6`, `albaran.per` (`INPUT BY NAME`) |
| Clientes | `mant_clientes.4gl` | `w5`, `clientes.per` (`DISPLAY ARRAY`) | `w4`, `cliente.per` (`INPUT BY NAME`) |

Both lists offer the same actions: **New**, **Modify** (also double click), **Delete** (after a confirmation) and **Remarks**. Remarks open the modal window `w3` (`desc.per`, a text edit; style `dialog4`, drawn as an overlay over the list by React), which edits the `observaciones` column of the selected albarán or customer; `lib_ui.4gl` holds that dialog and `confirmar()` (a `MENU ... STYLE="dialog"` that asks the yes/no questions).

- The code of a customer and the number of an albarán are `SERIAL` columns: they are never typed, the database gives them when the record is saved (the program reads them back from `sqlca.sqlerrd[2]`) and the forms show them read-only.
- An albarán has one of four states: Alta, Bloqueado, Facturado, Anulado. **Modify** is offered only in Alta or Bloqueado and **Delete** only in Alta; the list switches the actions on and off as the cursor moves (`ui.Dialog.setActionActive`) and the SQL repeats the check (`WHERE estado ...`), so a row changed by someone else cannot be modified or deleted by mistake. A new albarán is always created in state Alta (the state is not asked). An invoiced or cancelled albarán cannot be edited but can be consulted (**Consult**, or double click, which modifies or consults depending on the state); the record then shows the invoicing date or the cancellation date, which the program stamps when the albarán gets that state, and only if it has one. The customer is a `BUTTONEDIT`: its button (`zoom` action) opens a modal list with the code and name of the customers (`w7`, `selcliente.per`, `mant_clientes.seleccionar()`), and the code can also be typed; the program looks the name up when the field is left and refuses codes that do not exist.
- Both lists show a mark in the *Obs.* column (a checkbox in GBC, a pencil in React) for the rows that have observations.
- A customer has the usual contact data plus its geolocation: `latitud` and `longitud` (WGS84 decimal degrees, validated, both or none). The 36 demo customers are spread over Spain, one per city from Almería to A Coruña, and from Las Palmas and Santa Cruz de Tenerife to Palma, each with the coordinates of its city moved a few kilometres at random. The customer list has a column with the number of albaranes of each customer; a customer that has albaranes cannot be deleted (Delete is switched off for it and the SQL checks it again).
- The customer form has translatable `LABEL` items and a country combobox that is filled by the library function `lib_paises.cargar_paises` with a cursor over the table `paises` (`NOT NULL`, default `ES`).
- Both lists reload the array from the database after every change and put the cursor on the row that was saved.

## Requirements

- Genero BDL (`fglcomp`, `fglform`, `fglrun`) in `/opt/fourjs/fgl`
- Genero Application Server in `/opt/fourjs/gas`, with `httpdispatch` on port 6394
- Node.js 20+ and npm
- The three Arc client packages in `vendor/` (see "Files not included" below)
- The Arc gateway running on `http://127.0.0.1:9000`, pointed at the GAS:
  `arc-gateway --port 9000 --upstream http://localhost:6394`
- PostgreSQL reachable on `localhost:5432` (for example the `postgres` Docker image; tested with 19), the client tools `psql` and `createdb`, and a role named like your OS user with its password in `~/.pgpass`; the Genero PostgreSQL driver `dbmpgs` (see "Database")
- `fglmkstr` (part of Genero BDL; compiles the translatable strings)
- `nc` (used by the Makefile to detect a running `httpdispatch`)

Different install locations or ports can be passed to `make`, for example `make FGLDIR=/opt/fourjs/fgl-6.00.02`.

## Files not included in the repository

`vendor/` and `arc_docs/` come from the Four Js Arc example project (`ARC-example-project`). They are Four Js material under an evaluation license and cannot be redistributed, so both directories are listed in `.gitignore`.

### `vendor/` (required)

The three Arc client packages that `package.json` installs, plus their license. Copy them from `ARC-example-project/web/vendor/` (or ask Four Js) **before** `npm install`:

```
vendor/4js-ai-arc-client-0.1.1.tgz
vendor/4js-ai-arc-protocol-0.1.1.tgz
vendor/4js-ai-arc-react-0.1.1.tgz
vendor/LICENSE.txt
```

### `arc_docs/` (optional)

Arc reference documentation: `README.md`, `how-it-works.md`, `typed-contract.md` and `build-your-own.md`. Nothing in the build uses it. Copy it from `ARC-example-project/docs/` and `ARC-example-project/web/README.md` if you want it next to the code.

## Quick start

```bash
npm install            # once: React, Vite and the Arc client packages from vendor/
make deploy            # compile, deploy the GAS connector, build and publish the React UI
```

Then open:

| Version | URL |
|---|---|
| GAS / GBC | http://localhost:6394/ua/r/arc_demo (browser language) or `/ua/r/arc_demo_es`, `/ua/r/arc_demo_en` |
| ARC (React) | http://localhost:6394/arc_demo/index.html |

For React development with hot reload, run `make web-dev` and open http://localhost:5173.

## Makefile targets

| Target | What it does |
|---|---|
| `make` / `make compile` | Compile only the BDL modules (`*.4gl`) and the forms (`*.per`) into `bin/` |
| `make build` | `make compile`, plus copy runtime resources (`demo.4st`), compile the translations, regenerate the Arc contract and the React dictionary |
| `make db` | Create the PostgreSQL database `arc_demo`, its tables (`paises`, `clientes`, `albaranes`) and their data (idempotent; `deploy-gas` and `run` call it) |
| `make db-reset` | Drop the database and build it again, with fresh demo data |
| `make db-reset` | Drop the database and build it again |
| `make strings-extract` | List the translatable keys found in the `.per` and `.4gl` sources |
| `make i18n` | Regenerate `src/generated/i18n.ts` (dictionary of the React UI) from the `.str` files |
| `make contract` | Regenerate the Arc contracts (`src/generated/<app>.ts`) with arc-codegen only |
| `make run` | Run `bin/main_portada.42m` through the Genero Desktop Client (uses `fglprofile.universal`; set `FGLSERVER` if GDC is not on `localhost:0`) |
| `make deploy-gas` | Build, write `arc_demo.xcf` and one `arc_demo_<lang>.xcf` per language into GAS `appdata/app`, start `httpdispatch` if it is not running |
| `make deploy-arc` | Build, run `npm run build`, copy `dist/` into the GAS `web/arc_demo/` folder |
| `make deploy` | `deploy-gas` + `deploy-arc` |
| `make deploy-apache` | `deploy-gas`, build the React UI for Apache into `dist-apache/` (gateway at `APACHE_URL`, default `http://localhost:8088`) and start the Apache container if needed (see "Running behind Apache") |
| `make web-install` | `npm install` |
| `make web-dev` | Vite dev server on port 5173 |
| `make check-gateway` | Check that the Arc gateway answers on `/health` |
| `make gateway-install` | Install and start the Arc gateway as a systemd **user** service (see below) |
| `make gateway-start`, `gateway-stop`, `gateway-status`, `gateway-logs`, `gateway-uninstall` | Manage that service |
| `make gateway-ensure` | Start the gateway if it is not answering (service if installed, otherwise directly). `deploy-arc` runs it |
| `make clean` | Remove `bin/`, `dist/`, `dist-apache/` and `src/generated/` |

Variables you can override: `APACHE_URL` (public URL of the Apache site, default `http://localhost:8088`), `GATEWAY_NODE` (`lts` or `path`), `NVM_DIR`, `ARC_GATEWAY_DIR` (checkout of the Arc monorepo, default `../ARC-apps`), `GATEWAY_PORT`, `GATEWAY_UNIT`, `NODE`, `LANGS` (languages to build, default `es en`), `APPMOD` (module with the program body, default `app_demo`), `FGLDIR`, `FGLASDIR`, `APP` (application id, default `arc_demo`), `MAIN` (main module, default `main_portada`), `GBC` (GBC customization name, default empty), `GAS_PORT`, `GATEWAY`.

> The application id is `arc_demo`, not `demo`: GAS already ships a sample application called `demo`, which would shadow this one.

## Database

Everything lives in the PostgreSQL database `arc_demo` (`db/schema.sql`):

| Table | Content |
|---|---|
| `paises` | Countries of the combobox: `codigo`, `idioma`, `nombre` (one row per country and language, so a new language needs rows and not columns) |
| `clientes` | Customers: `codigo` (SERIAL), name, tax id, address, city, province, country, phone, email, type, `latitud`, `longitud`, `observaciones` |
| `albaranes` | Albaranes: `numero` (SERIAL), state (A/B/F/N), customer (foreign key), date, amount, invoicing date, cancellation date, `observaciones` |

`make db` creates the database and the tables and loads the data: `db/seed.sql` (countries; re-running it refreshes the names) and `db/seed_demo.sql` (customers and albaranes). The demo data is generated in SQL with a fixed random seed, so `make db-reset` always produces the same 36 customers and 1000 albaranes, and it is loaded **only into empty tables**: running `make db` again never touches what you have changed in the application. To start again from the demo data run `make db-reset` (it closes any open connection to the database). To change the countries, edit `db/seed.sql` and run `make deploy`.

- The program connects with `CONNECT TO "arc_demo"` when it starts (`app_demo.4gl`) and disconnects when it ends. The connection is configured in `fglprofile` (GAS) and `fglprofile.universal` (GDC): driver `dbmpgs`, source `arc_demo@localhost:5432`, with no user or password: the PostgreSQL client library uses the OS user that runs the program and reads its password from `~/.pgpass` (line `localhost:5432:*:<user>:<password>`, file mode 600). GAS runs as your user, so it reads the same file. For another server, change `dbi.database.arc_demo.source` in both files and run `make` with `PGHOST=... PGPORT=...` (used by `make db` and the country lists).
- `lib_paises.cargar_paises` is the combobox `INITIALIZER`: a cursor reads the countries in the language of the session, ordered by name, falls back to Spanish if the language has no rows, and adds them without a NULL item (the form is `NOT NULL`). If the database cannot be read, the program shows an error message and the list stays empty. The SQL and its `TRY/CATCH` must be in the same function: `TRY` does not catch errors raised inside the functions it calls.
- The Arc protocol does not carry combobox items, so the React form uses `src/generated/paises.ts`, generated by `scripts/generate-paises.mjs` from the same table. `make` regenerates it when `db/schema.sql` or `db/seed.sql` change (this needs the database running).
- The logical name `arc_demo` is fixed in `fglprofile` and `app_demo.4gl`; `make db DBNAME=...` only changes which database the script creates.

## Arc gateway as a service

The gateway lives in the Arc monorepo (`ARC_GATEWAY_DIR`, default `../ARC-apps`, already built). To stop starting it by hand:

```bash
make gateway-install      # writes ~/.config/systemd/user/arc-gateway.service and starts it
make gateway-status       # service state + /health
make gateway-logs         # last 50 lines of the journal
```

The service starts with your session and is restarted if it crashes (a clean stop with `make gateway-stop` is respected). It runs the **newest LTS Node installed in nvm** (`nvm use --lts`, looked up at every start, so a newer LTS is picked up on the next restart; the monorepo requires Node 24 or later). If the newest LTS that nvm knows about is not installed yet (nvm refreshes its LTS aliases whenever it queries the remote list), it falls back to the newest installed Node 24.x. To pin the `node` found in your `PATH` instead, install with `make gateway-install GATEWAY_NODE=path`. `make gateway-install` can be re-run at any time: it rewrites the unit and restarts the service. To start it at boot without logging in, run once `loginctl enable-linger $USER`. The gateway connects to GAS per session, so it does not need `httpdispatch` to be up first.

Without the service, `make deploy` still starts the gateway if nothing answers on `GATEWAY_PORT` (log in `/tmp/arc-gateway.log`; it does not survive a reboot). If a gateway is already running by hand on the port, `gateway-install` would fail to bind: stop the manual one first.

## Running behind Apache

GAS only serves the React UI as static files; the UI then talks to the gateway on its own port. Apache can take both jobs as one origin: it serves the build and proxies `/sessions` (HTTP and WebSocket) to the gateway, which keeps running against GAS. There is no CORS, the gateway port stays local, and Apache can add HTTPS. Apache does not replace the gateway (it translates between the UI and the Genero AUI protocol) nor GAS (it runs the programs).

`apache/arc_demo.conf` is the site: `DocumentRoot` plus the proxy rules. Include it in your Apache (2.4.47 or later, modules `proxy`, `proxy_http`, `proxy_wstunnel`, `dir`, `mime`) and adjust the paths. Two rules come from the gateway:

- it builds the WebSocket URL from `X-Forwarded-Host` (Apache sends it) as `/sessions/<id>/stream`, ignoring any path prefix, so publish it at `/sessions` at the root of the site;
- over HTTPS, uncomment `RequestHeader set X-Forwarded-Proto "https"`, otherwise it returns `ws://` and the browser blocks it.

Build the UI against the public URL of the site, in its own directory (`dist/` is the GAS build that `make deploy-arc` copies), and copy it to the `DocumentRoot`:

```bash
VITE_ARC_GATEWAY=https://server.example.com npx vite build --outDir dist-apache
```

To run it locally with the official `httpd:2.4` image, `apache/docker-compose.yml` keeps a container (`arc-demo-apache`) running and restarted with Docker. It uses `apache/httpd-docker.conf`, a minimal server that includes the site, on port 8088, with the host network so it reaches the gateway on `127.0.0.1:9000`, and serves `dist-apache/`. Deploy with:

```bash
make deploy-apache                                 # http://localhost:8088/
make deploy-apache APACHE_URL=https://server.example.com   # another public URL
```

It runs `deploy-gas` (GAS still runs the programs through its connectors), builds `dist-apache/` with `VITE_ARC_GATEWAY` set to `APACHE_URL` (only when the contract, the React sources or the URL change; `dist/` and the GAS copy are not touched), makes sure the gateway answers and starts the container if it is not running. The directory is mounted, so a new build is served at once; after editing the `.conf` files run `docker restart arc-demo-apache`. `docker logs arc-demo-apache` shows the requests (`101` for each WebSocket). To update the image run `docker compose -f apache/docker-compose.yml pull` and `up -d` again; `down` removes the container. It runs as UID/GID 1000 (`ARC_APACHE_UID`/`ARC_APACHE_GID` change it): the mounted files must be readable by that user.

## Languages

The program supports several languages at once (Spanish and English), chosen **per session** with the native Genero mechanism: `base.Application.reloadResources()`.

- `strings/<lang>/arc_demo.str` holds the translatable texts (UTF-8). `make` compiles every language in `LANGS` into `bin/<lang>/arc_demo.42s`.
- `default.4ad` (one file, not one per language) redefines the texts of the default actions (OK, Cancel, Append, ...). Each `<ActionDefault>` has a nested `<LStr text="action.accept" />` whose key is resolved from the same `.str` file, so the actions follow the language of the session.
- `main_portada.4gl` is only the entry point: it asks `lib_idioma.idioma_usuario()` for the language, calls `reloadResources("bin/<lang>")` and then runs `app_demo.4gl`, which contains the program. The split matters: the runtime only translates modules and forms loaded **after** `reloadResources()`, so the `main*.4gl` modules must not contain `%"key"` strings.
- The texts are `%"key"` literals in `.per` and `.4gl` files. Menu options use `ON ACTION name ATTRIBUTES(TEXT=%"...")` and not `COMMAND "text"`, so the action names do not depend on the language.

How the language is chosen:

| Front end | Source of the language |
|---|---|
| GBC (`/ua/r/arc_demo`) | The browser language, asked with the `standard.feInfo` front call |
| GDC (`make run`) | The operating system language, same front call |
| Arc (React) | The connector it opens: `arc_demo_<lang>` (`arc_demo_es`, `arc_demo_en`), whose program argument is the language |
| Fixed language in GBC | Open `/ua/r/arc_demo_<lang>` |

`make deploy-gas` writes one connector per language. If nothing says otherwise, the default language is the first of `LANGS`.

The React UI has a language selector. It remembers the choice in the browser (and starts with the browser language the first time); changing it opens a new session, because the program fixes its language when it starts. The texts of the React-only parts (labels, combobox items, window titles) come from `src/generated/i18n.ts`, generated from the same `.str` files, so 4GL and React share keys and translations. The texts the program sends itself (menus, messages, prompts, action labels) arrive already translated.

To add a language: copy `strings/es/` to `strings/<code>/`, translate it, add the code to `LANGS` in the `Makefile` and to `C_IDIOMAS` in `lib_idioma.4gl`, and run `make deploy`. `make strings-extract` lists the keys the sources use. A key missing from a `.str` file is shown as the raw key.

> **Arc limitation:** the Arc gateway does not deliver front calls made before the first dialog of the program, and the program would wait forever. For that reason `lib_idioma` does not ask the front end when it runs under Arc, and the language must come from the connector. Opening the plain `arc_demo` id from Arc gives the default language.

## Everyday workflow

1. Edit `app_demo.4gl` (or another `.4gl`) or any `.per` file.
2. Run `make deploy`.

`make` recompiles only what changed. Because the Arc contract and the React build depend on the `.4gl` and `.per` files, **a change to an entry point or its main form (and to `arc-codegen.config.json`) regenerates the contracts and rebuilds the UI**. You never have to regenerate the contract by hand.

If you only changed the 4GL logic and not the screens, `make deploy-gas` is enough. Run `make deploy-arc` as well when you changed a form, an action name or a field.

## How the ARC version works

```
React (src/)  <-- WebSocket -->  Arc gateway (:9000)  <-- AUI -->  GAS (:6394)  -->  fglrun main_portada.42m
```

- `useGeneroSession(ArcDemo)` opens a session; the gateway starts the program under the GAS application id `arc_demo`.
- `useGeneroSession` opens the connector of the chosen language (`arc_demo_<lang>`).
- The top window of the stack decides the screen (`w2` albaranes, `w3` remarks, `w4` customer, `w5` customers, `w6` albarán). Field values come from the window snapshot and are written with `session.fields.<name>.set()`.
- Buttons fire program actions (`alta`, `modificar`, `baja`, `observaciones`, `accept`, `cancel`, ...). They are enabled only while the program offers that action.
- Prompts from the program (`confirmar()`, errors) appear as a modal.

### The generated contract

`make contract` runs `arc-codegen` (from the Arc monorepo, `ARC_GATEWAY_DIR` / `ARC_CODEGEN`) over the **entry points** of the program. arc-codegen works per application: a `main_<app>.4gl` plus its main form `<app>.per`. Here:

| Application | Entry point | Main form | Contract |
|---|---|---|---|
| portada | `main_portada.4gl` | `portada.per` | `src/generated/portada.ts` |
| albaranes | `main_albaranes.4gl` | `albaranes.per` | `src/generated/albaranes.ts` |
| clientes | `main_clientes.4gl` | `clientes.per` | `src/generated/clientes.ts` |

Each contract has `Fields` (the fields of the main form), the application id (`__app`) and the metadata (labels, types, options, primary key), which `arc-codegen.config.json` completes (labels and types are not in the `.per`). `src/generated/index.ts`, `types.ts` and `arc-manifest.json` come with them. Do not edit the generated files by hand.

`main_portada.4gl` is the ring menu, shared by GBC (connector `arc_demo_<lang>`) and Arc. The React UI opens the portada session first and draws its menu; the Delivery notes and Customers options open the session of that application (its own GAS connector `main_<app>_<lang>`, written by `make deploy-gas`) instead of running inside the menu session, and closing its list returns to the menu. The record windows that arc-codegen does not see (`albaran.per`, `cliente.per`, `desc.per`) are typed by hand in `src/components/Forms.tsx`.

`scripts/run-codegen.sh` feeds arc-codegen a sanitized copy of the two main forms, because its form parser does not know the responsive tags of `TABLE ( FLIPPED@MEDIUM )`, `%"key"` strings or an `INSTRUCTIONS` section without `END`; the forms of the program are not touched, and it reads keywords in upper case. Types: arc-codegen types the fields from the `TYPE` clause of the form, which these forms do not have, so `Fields` are strings.

The widths of the inputs of the record forms follow the length of the database columns, in the `.per` files and in the React inputs (`width()` in `Forms.tsx`). In GBC a one-cell item that needs more room (a `RADIOGROUP` tag such as `[t]`) makes its whole grid column wide and inflates every field that shares it, so give those items a tag as wide as the widget needs.

## Project layout

```
main_portada.4gl       entry point with the ring menu (GBC and the Home tab): sets the language, then runs app_demo
main_albaranes.4gl     entry point of the albaranes application (arc-codegen unit)
main_clientes.4gl      entry point of the customers application (arc-codegen unit)
app_demo.4gl           program body: start window, database connection and ring menu
mant_albaranes.4gl     albaranes list and record (SQL on the table albaranes)
mant_clientes.4gl      customers list and record (SQL on the table clientes)
lib_ui.4gl             library: yes/no dialog and editor of the remarks
lib_idioma.4gl         library: language of the session
*.per                  forms (UTF-8)
lib_paises.4gl         library module: combobox initializer, cursor over the table paises
db/                    PostgreSQL schema, data (seed.sql, seed_demo.sql) and creation script
strings/<lang>/        translations (arc_demo.str)
demo.4st               runtime resource, copied to bin/
fglprofile             runtime profile for GAS (loads arc_demo.42s)
default.4ad            default action texts, translated through <LStr> keys
fglprofile.universal   GDC settings used by `make run`
genv.sh                environment for running without make
gas/app.xcf.in         GAS connector template
apache/                Apache in front of the gateway: site (arc_demo.conf), Docker server and compose file
arc-codegen.config.json  metadata overlay for arc-codegen (labels, types, options)
scripts/               arc-codegen runner and GAS connector writer
src/                   React UI (App.tsx, components/); src/generated/ is built by make (not versioned)
vendor/                Arc client packages (not versioned, see above)
arc_docs/              Arc reference documentation (not versioned, optional)
bin/, dist/, dist-apache/  build output (not versioned)
```

## Configuration

Copy `.env.example` to `.env.local` to point the React UI at another gateway:

```
VITE_ARC_GATEWAY=http://127.0.0.1:9000
VITE_ARC_TOKEN=dev
```

The values are baked into the build, so run `make deploy-arc` again after changing them. The gateway must allow the origin of the page (CORS) and accept WebSocket connections.

## Troubleshooting

- **A different program opens** (the "Sample1 demo"): the application id collides with an existing GAS app. Keep `APP=arc_demo` or choose an unused id.
- **`Arc gateway not reachable`**: start the gateway and check it with `make check-gateway`.
- **Connecting… never ends in the browser**: the gateway cannot reach GAS, or `arc_demo.xcf` is missing. Run `make deploy-gas` and open the GBC URL to confirm the program starts.
- **`Could not connect to the database` (-6372, -1803...)**: run `make db`, check `pg_isready -h localhost`, and that your OS user is a PostgreSQL role with its password in `~/.pgpass` (`psql -w -h localhost -d arc_demo -c 'select 1'`). The country list stays empty until then.
- **A language does not change in GBC**: GBC uses the browser language; open `/ua/r/arc_demo_<lang>` to force one.
- **Raw keys such as `menu.sal` on screen**: the key is missing from `strings/<lang>/arc_demo.str`, or the `.42s` was not rebuilt (`make`).
- **Accents look wrong**: all sources are UTF-8, so run the program under a UTF-8 locale (`LANG=es_ES.UTF-8` or similar) for `fglrun` and `httpdispatch`.
- **Changes not visible in the React UI**: run `make deploy-arc` and hard-refresh the page.

## License

The Arc client packages in `vendor/` and the documentation in `arc_docs/` (neither included) are Four Js software under the evaluation license in `vendor/LICENSE.txt`.
